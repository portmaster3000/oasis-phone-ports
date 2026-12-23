// OASiS Kingdom Hearts for Android: the phone's side of the PC port's window (2026-12-22).
//
// The port's own start-up code (host/main.cpp, compiled unchanged) talks to its window through three functions declared in
// host/window.hpp: open_window, run_window, poll_input. On the PC they are host/window.cpp (SDL2). On the phone they are this file:
// the picture goes to the ANativeWindow of the app's SurfaceView through the runtime's WebGPU renderer (WindowTarget::Android),
// the sound to AAudio, and the pad state comes from the Kotlin side (Java_..._pad below). No SDL on the phone.
//
// What run_window must do was read from host/window.cpp run_window (lines 2364-2440 on 2026-12-22): init_graphics, attach_window,
// on_vblank = post_present + pacing, start_render_thread, start_vu_thread + run_vu_thread, the game on a BigStackThread.
// FIRST VERSION: clock-paced at the game's own rate (60 or 50 a second, ps2::g_options.pal as window.cpp's pace() uses);
// the PC's sound-steered pacing and time-stretching (ps2sound::SoundPipe) are NOT brought over yet.
#include "window.hpp"
#include "big_stack_thread.hpp"
#include "ps2/system.hpp"
#include "ps2/memory.hpp"
#include "ps2/video.hpp"
#include "../../ratchet-sources/ps2-native-recomp/runtime/src/gs/gpu/overlay.hpp"
#include "../../ratchet-sources/ps2-native-recomp/runtime/src/gs/gpu/ui_swap.hpp"
#include <vector>

#include <aaudio/AAudio.h>
#include <android/log.h>
#include <android/native_window.h>
#include <android/native_window_jni.h>
#include <jni.h>

#include <csignal>
#include <cstdlib>
#include <dirent.h>
#include <dlfcn.h>
#include <pthread.h>
#include <sys/types.h>
#include <unistd.h>
#include <unwind.h>

#include <algorithm>
#include <atomic>
#include <chrono>
#include <cerrno>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <ctime>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, "OASiSDL", __VA_ARGS__)

int ps2_main(int argc, char **argv);  // host/main.cpp's main, renamed by the build (-Dmain=ps2_main)

namespace {

ANativeWindow *g_window = nullptr;
std::atomic<std::uint32_t> g_width{0}, g_height{0};
std::atomic<bool> g_resized{false}, g_mute{false};
std::atomic<int> g_autosave_s{0};  // pre-launcher's AUTO-SAVE: seconds between the port's own quick saves (0 = off)
std::atomic<bool> g_playing{false};  // false while the app is in the background: no auto-save then
std::atomic<int> g_look{-1};  // pre-launcher's Picture + Edges (ps2::set_video_options 0..5: look * 2 + edges, ffxmenu.cpp's own values); -1 = leave the port's

// Pad state as the Kotlin side last sent it; handed to the runtime once per emulated frame (poll_input / on_vblank).
std::atomic<std::uint32_t> g_buttons{0};
std::atomic<std::uint32_t> g_axes{0x80808080u};  // rx, ry, lx, ly, one byte each, 0x80 = centre

// SCENE SKIP, the game's own (his words 2026-12-22: "i want the cutscene skip to work like kh2 or 3 lol in the game it self", "not speed up").
// PROVEN ON THE PC WITH HIS DISC (runs skipC..skipI, pictures shots\kh-native\skip*): 0x00373BF8 is the game's scene status: bit 1 (value 2)
// = a scene is playing (2 from the opening film's start to the first free play), bit 0 (value 1) = skip it. 0x00386588 bit 0 = this scene
// can be paused (0x400 in the film, 0x401 in the first in-engine scene): there START freezes the scene, the plain game does that itself.
// With bit 0 of the status set and the pause released the game ends the scene its own way at once ("Now Loading", then control); the bit
// must be cleared once the scene bit is gone or the loading screen never ends (run skipG stuck, run skipI with the bit cleared arrives).
// Where the two addresses are named: the public KHSkip patch's source (github fniq5/kh-skip-ps2, na.inc), used only to learn them.
// HERE: in a scene that can be paused, START pauses or continues as the game does; while paused, TRIANGLE skips (sets the bit and
// presses START for the game). Films cannot be paused by the game and are NOT skipped yet. No prompt is drawn yet. Off unless OASIS_KH_SKIP.
static void kh_scene_skip(std::uint16_t &buttons) {
    static const bool on = std::getenv("OASIS_KH_SKIP") != nullptr;
    if (!on) return;
    constexpr std::uint16_t kStart = 1u << 3, kTriangle = 1u << 12;   // system.cpp parse_press: the pad word's bit order
    static bool paused = false, was_start = false, was_triangle = false, said = false;
    static int press_start = 0;
    const std::uint32_t status = ps2::ld32(0x00373BF8u);
    const bool start = buttons & kStart, triangle = buttons & kTriangle;
    if (!(status & 2u)) {
        if (status & 1u) { ps2::st32(0x00373BF8u, status & ~1u); LOGI("scene skip: scene over, skip bit cleared at frame %llu", static_cast<unsigned long long>(ps2::frames_run())); }
        paused = false; said = false;
    } else if (ps2::ld32(0x00386588u) & 1u) {
        if (!said) { said = true; LOGI("scene skip: a scene that can be paused began at frame %llu", static_cast<unsigned long long>(ps2::frames_run())); }
        if (start && !was_start && press_start == 0) { paused = !paused; LOGI("scene skip: %s at frame %llu", paused ? "paused" : "continued", static_cast<unsigned long long>(ps2::frames_run())); }
        if (paused && triangle && !was_triangle) {
            ps2::st32(0x00373BF8u, status | 1u);
            press_start = 6; paused = false;
            LOGI("scene skip: SKIP asked at frame %llu", static_cast<unsigned long long>(ps2::frames_run()));
        }
    }
    was_start = start; was_triangle = triangle;
    if (press_start > 0) { --press_start; buttons |= kStart; }
}

// CHEATS, off unless switched on in the launcher's CUSTOMIZE page (OASIS_KH_INF_HP / OASIS_KH_INF_MP). WHERE THE ADDRESSES COME FROM: the public
// CodeBreaker codes for the US disc ("(Character 1) Infinite HP 2A2772DD 000003E7", "Max HP 2A2372DD", "Infinite MP 2A2F72DD", "Max MP 2A2B72DD";
// Sora's own block "Infinite HP 0AB64929", "Max HP 0AB54929", "Infinite MP 0AB44929", "Max MP 0ACB4929"; almarsguides' Kingdom Hearts pages, read
// to learn the addresses only), decoded as CodeBreaker v1, and CHECKED in the game's own memory in five of our PC states of his disc
// (logs\kh-*.state, 2026-12-23): words 0x524094.. held 18, 18, 3, 3 (HP, most HP, MP, most MP of the first fighter) and bytes 0x3F1C94.. held
// 1, 18, 18, 3, 3, 3, 4, 3 (level, HP, most HP, MP, most MP, AP, strength, defence): Sora's real starting numbers.
// GUARDS: a number is only topped up when both it and its limit are sane (limit 1..999 words, 1..255 bytes; value 1..limit), so nothing is
// written before a game is loaded, and a fighter at 0 HP stays fallen (the game's own knock-out is never undone).
static void kh_cheats() {
    static const bool hp = std::getenv("OASIS_KH_INF_HP") != nullptr, mp = std::getenv("OASIS_KH_INF_MP") != nullptr;
    if (!hp && !mp) return;
    const auto word = [](std::uint32_t a) { std::int32_t v; std::memcpy(&v, &ps2::g_ram[a], 4); return v; };
    const auto top_word = [&](std::uint32_t now, std::uint32_t most) { const std::int32_t m = word(most), v = word(now); if (m >= 1 && m <= 999 && v >= 1 && v < m) std::memcpy(&ps2::g_ram[now], &m, 4); };
    const auto top_byte = [](std::uint32_t now, std::uint32_t most) { const std::uint8_t m = ps2::g_ram[most], v = ps2::g_ram[now]; if (m >= 1 && v >= 1 && v < m) ps2::g_ram[now] = m; };
    if (hp) { top_word(0x524094, 0x524098); top_byte(0x3F1C95, 0x3F1C96); }
    if (mp) { top_word(0x52409C, 0x5240A0); top_byte(0x3F1C97, 0x3F1C98); }
}

void feed_pad() {
    std::uint16_t pad_buttons = static_cast<std::uint16_t>(g_buttons.load());
    kh_scene_skip(pad_buttons);
    kh_cheats();
    ps2::set_pad_buttons(pad_buttons, 0);
    const std::uint32_t a = g_axes.load();
    ps2::set_pad_axis(0, static_cast<std::uint8_t>(a), 0);        // right stick x
    ps2::set_pad_axis(1, static_cast<std::uint8_t>(a >> 8), 0);   // right stick y
    ps2::set_pad_axis(2, static_cast<std::uint8_t>(a >> 16), 0);  // left stick x
    ps2::set_pad_axis(3, static_cast<std::uint8_t>(a >> 24), 0);  // left stick y
    if (g_resized.exchange(false)) ps2::resize_window(g_width.load(), g_height.load());
}

// ---- sound: the game's 48000 Hz stereo blocks into a ring, AAudio pulls from it on its own thread. An empty ring plays silence.
constexpr std::size_t kRingFrames = 48000 / 4;  // a quarter of a second at most waits; older sound is dropped, never the game held
std::int16_t g_ring[kRingFrames * 2];
std::size_t g_head = 0, g_count = 0;
std::mutex g_ring_lock;
AAudioStream *g_stream = nullptr;

void push_audio(const std::int16_t *samples, std::size_t frames) {
    // TEST ONLY (OASIS_AUDIO_REC=<file>, boot-rec.sh): what the phone would play, written raw (48000 Hz stereo, 16 bit) even in a muted
    // test, and the clock time of the first block in the log. boot-make.py lines it up with a screen recording of the same run to make the
    // launcher's animated boot (his word 2026-12-23: the boot screens were stills and their sound ran ahead of them).
    {
        static std::FILE *rec = nullptr; static bool asked = false; static long long first_ms = 0, written = 0;
        if (!asked) {
            asked = true;
            if (const char *path = std::getenv("OASIS_AUDIO_REC"); path && *path) rec = std::fopen(path, "wb");
            if (rec) { timespec ts{}; clock_gettime(CLOCK_REALTIME, &ts); first_ms = static_cast<long long>(ts.tv_sec) * 1000 + ts.tv_nsec / 1000000; LOGI("audio rec: first block at %lld ms", first_ms); }
        }
        if (rec && !ps2::fast_forward()) {
            // kept on the wall clock: while the port fast-forwards a loading stretch nothing is played, so the file gets that silence too
            // (the first recording, 2026-12-23, was 46.4 s of sound for 56.6 s of run and would have run ahead of its picture).
            // 100 ms: OUR tolerance, wider than one block's jitter (a block is 1/60 s).
            timespec ts{}; clock_gettime(CLOCK_REALTIME, &ts);
            const long long due = (static_cast<long long>(ts.tv_sec) * 1000 + ts.tv_nsec / 1000000 - first_ms) * 48;
            if (due - written > 4800) { static const std::int16_t zero[2 * 480] = {}; for (long long left = due - written; left > 0; left -= 480) { const long long k = left < 480 ? left : 480; std::fwrite(zero, 4, static_cast<std::size_t>(k), rec); written += k; } }
            std::fwrite(samples, 4, frames, rec); written += static_cast<long long>(frames); std::fflush(rec);
        }
    }
    if (g_mute.load() || ps2::fast_forward()) return;
    std::lock_guard<std::mutex> lock(g_ring_lock);
    for (std::size_t i = 0; i < frames; ++i) {
        if (g_count == kRingFrames) { g_head = (g_head + 1) % kRingFrames; --g_count; }
        const std::size_t at = (g_head + g_count) % kRingFrames;
        g_ring[at * 2] = samples[i * 2];
        g_ring[at * 2 + 1] = samples[i * 2 + 1];
        ++g_count;
    }
}

aaudio_data_callback_result_t pull_audio(AAudioStream *, void *, void *out, int32_t frames) {
    auto *dst = static_cast<std::int16_t *>(out);
    std::lock_guard<std::mutex> lock(g_ring_lock);
    for (int32_t i = 0; i < frames; ++i) {
        if (g_count) {
            dst[i * 2] = g_ring[g_head * 2];
            dst[i * 2 + 1] = g_ring[g_head * 2 + 1];
            g_head = (g_head + 1) % kRingFrames;
            --g_count;
        } else {
            dst[i * 2] = dst[i * 2 + 1] = 0;
        }
    }
    return AAUDIO_CALLBACK_RESULT_CONTINUE;
}

void open_audio() {
    AAudioStreamBuilder *builder = nullptr;
    if (AAudio_createStreamBuilder(&builder) != AAUDIO_OK) return;
    AAudioStreamBuilder_setSampleRate(builder, 48000);
    AAudioStreamBuilder_setChannelCount(builder, 2);
    AAudioStreamBuilder_setFormat(builder, AAUDIO_FORMAT_PCM_I16);
    AAudioStreamBuilder_setPerformanceMode(builder, AAUDIO_PERFORMANCE_MODE_LOW_LATENCY);
    AAudioStreamBuilder_setDataCallback(builder, pull_audio, nullptr);
    if (AAudioStreamBuilder_openStream(builder, &g_stream) == AAUDIO_OK && AAudioStream_requestStart(g_stream) == AAUDIO_OK) {
        ps2::set_audio_sink(push_audio);
        LOGI("sound: AAudio 48000 Hz stereo");
    } else {
        LOGI("sound: no device, the game runs silent");
    }
    AAudioStreamBuilder_delete(builder);
}

#define PACE_GATE_DEFAULT true
// EVEN PICTURES ("frame smoothing", step 1; his word 2026-12-23). MEASURED on his phone before this (walk hp3b, Azkaban's train corridor at
// its own 30): the screen's gaps between pictures were 24..42 ms around the even 33 (33ms=56, 29ms=50, 42ms=39, 24/25ms=19 of 182).
// WHAT WAS TRIED AND MEASURED (so it is not tried again): holding the hand-over to an even time did nothing (hp3f/hp3g: still 29/29/42),
// because the screen shows a picture when the CHIP finishes it, not when it is handed over; a blocking wait for the chip halved the rate
// (hp3h: 16). WHAT WORKS: the runtime keeps each finished picture until the chip is done without blocking the next one's work (gpu.cpp
// "DEFERRED PRESENT"), Android is told the game's rate (GameActivity: Surface.setFrameRate 60; without it hp3j fell to 26), and the picture
// is then shown at its frame's scheduled end (pace_due) plus a hold. Results the same day: Azkaban's corridor 155 of 181 pictures on the
// even 33 ms (was 56 of 182), still 30 a second; Kingdom Hearts in play 294 of 303 (was about half), its menus 489 of 489 on 16 ms.
// WHERE IT MUST NOT RUN: Deadlocked's level, where the chip is already the limit: 27.5 pictures a second with it, 45.2 without (dl paceB /
// paceA, back to back). So the gate watches the game's own beat and only keeps pictures while that beat is steady (rule below).
// THE HOLD is not a picked number: it follows the phone, settling where about 19 pictures in 20 are ready in time (up 0.95 ms when a
// picture is later than the hold, down 0.05 ms when it is in time, which balances at 1 in 20), never more than the picture period less 3 ms.
// OASIS_PACE_GATE=0 switches all of it off (as before), =1 on; OASIS_PACE_LOG=1 logs the spread, the hold and the mode.
extern "C" long long (*ps2_present_gate)(int phase, long long time);
std::atomic<std::int64_t> g_due_ns[64];   // scheduled end time of each emulated frame, by frame number & 63 (about one second of them)
std::int64_t now_ns() { return std::chrono::duration_cast<std::chrono::nanoseconds>(std::chrono::steady_clock::now().time_since_epoch()).count(); }
bool pace_gate_on() { static const bool v = [] { const char *e = std::getenv("OASIS_PACE_GATE"); return e ? std::atoi(e) != 0 : PACE_GATE_DEFAULT; }(); return v; }
// phase 0 (drawing thread): the scheduled end of the frame whose picture is being presented; 0 = do not hold (a scene skip, no entry).
// phase 2 (submit thread, per picture): keep this picture until the chip is done? phase 1 (submit thread: at once when not kept, else
// when the chip has finished it): how many nanoseconds longer to hold it. All state below belongs to the submit thread.
long long present_gate(int phase, long long due) {
    if (phase == 0) return ps2::fast_forward() ? 0 : g_due_ns[ps2::picture_frame() & 63].load();
    // THE STEADY-BEAT RULE (ours; the counts are our own choices, not the game's): pictures are kept only after 120 in a row came the same
    // number of frames apart (2 to 4 seconds of a game making every picture on time). While keeping, 4 pictures off that beat within 64, or
    // any picture further apart than the beat it was switched on at, means keeping costs something: back to showing at once, and the next
    // try needs twice as long a steady run (up to 4 times), so a game the chip cannot keep up with is left alone.
    static bool keep = false;
    static int beat = 0, run = 0, need = 120, off_beat = 0, window = 0, kept_ok = 0;
    if (phase == 2) return keep;
    if (!due) return 0;
    static std::int64_t last_due = 0, hold = 0;   // ns
    const std::int64_t now = now_ns(), late = now - due, period = due - last_due;
    last_due = due;
    // 100 ms: further apart than six frames is a load or a pause, not a beat: show it at once, and a new steady run starts
    if (period <= 0 || period > 100000000 || late > 100000000 || late < -100000000) { run = 0; return 0; }
    const int frames = static_cast<int>((period + 8333333) / 16666667);   // frames between this picture and the one before
    static const bool log = std::getenv("OASIS_PACE_LOG") != nullptr;
    if (!keep) {
        run = frames == beat ? run + 1 : 0;
        beat = frames;
        if (run >= need) { keep = true; off_beat = window = kept_ok = 0; hold = 0; if (log) LOGI("pace: steady at %d frames a picture for %d pictures: keeping pictures for an even beat", beat, run); }
        return 0;
    }
    if (frames != beat) ++off_beat;
    if (++window == 64) { window = 0; off_beat = 0; }
    if (off_beat >= 4 || frames > beat) {
        keep = false; run = 0; need = std::min(need * 2, 120 * 4);   // 4 times at most: with 32 (first try) a boot's logo and film changes pushed the wait to 960 pictures and a whole test of play ran unsmoothed (walk heat1)
        if (log) LOGI("pace: the beat broke (%d frames, was %d): showing pictures at once again; next try after %d steady pictures", frames, beat, need);
        return 0;
    }
    if (++kept_ok == 3600) need = 120;   // two minutes at 30 a second of it working: a later break starts from the short wait again
    hold += late > hold ? 950000 : -50000;
    hold = std::max<std::int64_t>(0, std::min<std::int64_t>(hold, period - 3000000));
    if (log) {   // test only: how long after its frame's scheduled end each kept picture was ready to show
        static const int edge[] = {0, 8, 16, 24, 32, 40, 48, 56, 64, 80};
        static int n[11] = {}, all = 0, in_time = 0;
        int b = 0; while (b < 10 && late >= edge[b] * 1000000LL) ++b;
        ++n[b]; in_time += late <= hold;
        if (++all % 256 == 0) {
            LOGI("pace: ready after frame end, ms: <0:%d 0:%d 8:%d 16:%d 24:%d 32:%d 40:%d 48:%d 56:%d 64:%d 80+:%d; hold now %.1f ms, period %.1f ms, in time %d of 256", n[0], n[1], n[2], n[3], n[4], n[5], n[6], n[7], n[8], n[9], n[10], hold / 1e6, period / 1e6, in_time);
            for (int &v : n) v = 0;
            in_time = 0;
        }
    }
    return late < hold ? hold - late : 0;   // how much longer the runtime holds this picture
}

std::chrono::steady_clock::time_point pace_due() {
    using clock = std::chrono::steady_clock;
    static clock::time_point next{};
    const auto period = std::chrono::nanoseconds(ps2::g_options.pal ? 20000000 : 16666667);
    const auto now = clock::now();
    // more than two frames behind (a load): count again from now rather than rush to catch up, as window.cpp's pace() does
    if (next.time_since_epoch().count() == 0 || now > next + 2 * period) next = now;
    next += period;
    g_due_ns[ps2::frame_count() & 63].store(std::chrono::duration_cast<std::chrono::nanoseconds>(next.time_since_epoch()).count());
    return next;
}

// ---- stall reporter (first boot, 2026-12-22: the game thread sat at 0 processor time on a black screen, and Android only lets
// root take another process's stacks). When the frame count has not moved for 8 s, every thread whose name starts with "ps2" is
// sent SIGUSR2 and writes its own call stack to logcat as library+offset (symbolized on the PC: llvm-addr2line on the unstripped
// liboasiskh.so). His rule: a stall is a crash, read where it stands before changing anything.
struct Walk { int n; };
_Unwind_Reason_Code walk_frame(struct _Unwind_Context *context, void *arg) {
    auto *w = static_cast<Walk *>(arg);
    const std::uintptr_t pc = _Unwind_GetIP(context);
    if (!pc) return _URC_END_OF_STACK;
    Dl_info info{};
    if (dladdr(reinterpret_cast<void *>(pc), &info) && info.dli_fname) {
        const char *slash = std::strrchr(info.dli_fname, '/');
        LOGI("  #%02d %s+0x%zx %s", w->n, slash ? slash + 1 : info.dli_fname,
             static_cast<std::size_t>(pc - reinterpret_cast<std::uintptr_t>(info.dli_fbase)), info.dli_sname ? info.dli_sname : "");
    } else {
        LOGI("  #%02d 0x%zx", w->n, static_cast<std::size_t>(pc));
    }
    return ++w->n < 28 ? _URC_NO_REASON : _URC_END_OF_STACK;
}
void on_stack_request(int) {
    char name[32] = "?";
    pthread_getname_np(pthread_self(), name, sizeof name);
    LOGI("STALL stack of thread \"%s\" (tid %d):", name, gettid());
    Walk w{0};
    _Unwind_Backtrace(walk_frame, &w);
}
void stall_reporter() {
    std::signal(SIGUSR2, on_stack_request);
    std::uint64_t seen = ps2::frames_run();
    int still = 0;
    bool reported = false;
    for (;;) {
        std::this_thread::sleep_for(std::chrono::seconds(1));
        const std::uint64_t now = ps2::frames_run();
        if (now != seen) { seen = now; still = 0; reported = false; continue; }
        if (++still < 8 || reported) continue;
        reported = true;
        LOGI("STALL: no new frame for 8 s at frame %llu", static_cast<unsigned long long>(now));
        if (DIR *dir = opendir("/proc/self/task")) {
            while (dirent *e = readdir(dir)) {
                const int tid = std::atoi(e->d_name);
                if (tid <= 0 || tid == gettid()) continue;
                char path[64], comm[32] = "";
                std::snprintf(path, sizeof path, "/proc/self/task/%d/comm", tid);
                if (std::FILE *f = std::fopen(path, "r")) { if (!std::fgets(comm, sizeof comm, f)) comm[0] = 0; std::fclose(f); }
                if (std::strncmp(comm, "ps2", 3) == 0 || std::strncmp(comm, "dl-port", 8) == 0) {
                    tgkill(getpid(), tid, SIGUSR2);
                    std::this_thread::sleep_for(std::chrono::milliseconds(150));  // one stack at a time in the log
                }
            }
            closedir(dir);
        }
    }
}

}  // namespace
extern "C" int oasis_kh_wide;
static void kh_wide_data();   // FULL SCREEN, below

bool open_window(bool) {
    if (!g_window) { LOGI("open_window: no surface yet"); return false; }
    open_audio();
    return true;
}

void poll_input() { feed_pad(); }

// OUR OMEGA EDITION PAGES AND HUD ON THE PHONE: the PC's own step (host\\window.cpp page_overlay, called once a frame from its window
// thread), here on this drawing thread. Without it the pack in game\\glowup-ui HID the game's HUD pieces and texts while our page was
// never handed to the present pass (his phone 2026-12-22: empty prompt box, no bolt counter, "some ui box have no txt"). With no pack
// (UI style ORIGINAL) page_gen says "no page" and this returns at its first test.
// THE GAME'S OWN OPTIONS ROWS ON THE PHONE (his word 2026-12-22: "the new video game settings dfont work"). The rows (reignited_menu.cpp)
// only ASK; on the PC the window answers once a frame (host\\window.cpp show_speed 1745-1770 and game_menu_requests 1195) and the phone's
// window never did, so TEXT FILTER, FULLSCREEN, CHANGE KEYS and QUIT did nothing and RESOLUTION / PICTURE were forgotten at the next start.
// Here: the same answers. What was chosen is written to the file the launcher names (OASIS_MENU_VIDEO), which Settings.kt adopts before
// the next start, so the launcher's Video page and the game's rows stay ONE setting.
static void menu_requests() {
    static int scale = -1, look = -1, sharp = -1;
    if (scale < 0) {
        scale = static_cast<int>(ps2::video_scale());
        look = static_cast<int>(ps2::video_options() & 7u);
        const char *s = std::getenv("PS2_SHARP_2D");
        sharp = s && *s >= '0' && *s <= '2' ? *s - '0' : 0;
    }
    bool changed = false;
    if (const int v = static_cast<int>(ps2::video_scale()); v != scale) { scale = v; changed = true; }
    if (const int v = static_cast<int>(ps2::video_options() & 7u); v != look) { look = v; changed = true; }
    (void)ps2::take_fullscreen_request();   // the phone's picture is always the whole screen
    ps2::note_fullscreen(true);
    if (const int v = ps2::take_sharp_2d_request(); v >= 0 && v <= 2 && v != sharp) { sharp = v; changed = true; }
    ps2::note_sharp_2d_next(sharp);
    const bool keys = ps2::take_key_capture_request() != -2;
    if (ps2::take_key_defaults_request() || keys) {
        ps2::note_key_rows({}, "On the phone the buttons are your controller's own.");
        ps2::note_key_capturing(false);
    }
    if (ps2::take_quit_request()) {
        LOGI("quit from the game's menu: the memory card is written, the game ends");
        ps2::flush_memory_card();
        ps2::halt("quit from the game's menu");
    }
    if (!changed) return;
    if (const char *path = std::getenv("OASIS_MENU_VIDEO"); path && *path) {
        const std::string tmp = std::string(path) + ".new";
        if (FILE *f = std::fopen(tmp.c_str(), "w")) {
            std::fprintf(f, "scale=%d\nlook=%d\ntext=%d\n", scale, look, sharp);
            std::fclose(f);
            std::rename(tmp.c_str(), path);
        }
    }
    LOGI("video rows from the game's menu: drawing size %dx, look %d, text %d", scale, look, sharp);
}

static void page_overlay() {
    static bool prepared = false;
    if (!prepared && ps2::gs::gpu::ui_swap::glow_up()) { prepared = true; ps2::gs::gpu::prepare_page_layer(); }
    static std::uint64_t shown_gen = ~0ull; static bool shown = false; static int sw = 0, sh = 0;
    bool up = false;
    const std::uint64_t gen = ps2::gs::gpu::ui_swap::page_gen(up);
    const int w = g_width.load(), h = g_height.load();
    if (!up || w <= 0 || h <= 0) {
        if (shown) { ps2::gs::gpu::set_page_backdrop(0.0f); ps2::gs::gpu::set_overlay(nullptr, 0, 0, 0, 0); shown = false; shown_gen = ~0ull; }
        return;
    }
    if (shown && gen == shown_gen && w == sw && h == sh) return;
    // OUR PAGES ON A SCREEN WIDER THAN 16:9 (his phone 2340x1080; his word 2026-12-22: "the new ui dont fit the screen ... we need to
    // rezlie it a bit"): the pages are designed 16:9, and composed straight at the screen's size they sat in a 16:9 box with empty
    // sides. Here the page is composed 16:9 and then WIDENED WITHOUT STRETCHING ANYTHING: the extra width is put in where the page has
    // nothing but horizontal structure (columns equal to their neighbour over the whole height: the gap between two panels, the empty
    // space between HUD groups), so the left parts sit at the left edge and the right parts at the right edge. No such column = as before.
    static std::vector<std::uint32_t> px, px16;
    std::uint64_t got = 0;
    const int w16 = h * 16 / 9;
    const bool widen = w - w16 >= 16;
    if (!ps2::gs::gpu::ui_swap::page_layer(widen ? px16 : px, static_cast<std::uint32_t>(widen ? w16 : w), static_cast<std::uint32_t>(h), got)) {
        if (got == ~0ull && shown) { ps2::gs::gpu::set_page_backdrop(0.0f); ps2::gs::gpu::set_overlay(nullptr, 0, 0, 0, 0); shown = false; shown_gen = ~0ull; }
        return;
    }
    if (shown && got == shown_gen && w == sw && h == sh) return;
    if (widen) {
        // runs of columns equal to the next one, outside the outer 5 %
        struct Run { int at, len; };
        std::vector<Run> runs;
        const int x0 = w16 / 20, x1 = w16 - w16 / 20;
        for (int x = x0, start = -1; x <= x1; ++x) {
            // a column where the layer draws NOTHING (alpha, the top byte, 0 from top to bottom). The first version took any column equal
            // to its neighbour, and put the right-hand seam inside the health bar: one of its segments came out three times as long
            // (picture fill2-level.png, build 12).
            bool same = x < x1;
            for (int y = 0; same && y < h; ++y) same = (px16[static_cast<std::size_t>(y) * w16 + x] >> 24) == 0;
            if (same && start < 0) start = x;
            if (!same && start >= 0) { if (x - start >= 8) runs.push_back({start, x - start}); start = -1; }
        }
        // one seam in the left part and one in the right part when both exist (a HUD: left, middle and right groups), else the longest one
        const auto best = [&](int lo, int hi) { int k = -1; for (int i = 0; i < static_cast<int>(runs.size()); ++i) { const int mid = runs[i].at + runs[i].len / 2; if (mid >= lo && mid < hi && (k < 0 || runs[i].len > runs[k].len)) k = i; } return k; };
        const int left = best(w16 / 5, w16 / 2), right = best(w16 / 2, w16 - w16 / 5), any = best(0, w16);
        int seam[2] = {-1, -1}, add[2] = {0, 0};
        const int extra = w - w16;
        if (left >= 0 && right >= 0) { seam[0] = runs[left].at + runs[left].len / 2; seam[1] = runs[right].at + runs[right].len / 2; add[0] = extra / 2; add[1] = extra - extra / 2; }
        else if (any >= 0) { seam[0] = runs[any].at + runs[any].len / 2; add[0] = extra; }
        px.assign(static_cast<std::size_t>(w) * h, 0u);
        for (int y = 0; y < h; ++y) {
            const std::uint32_t *src = &px16[static_cast<std::size_t>(y) * w16];
            std::uint32_t *dst = &px[static_cast<std::size_t>(y) * w];
            if (seam[0] < 0) {
                // A full page (no empty column): it stays whole in the middle and its own two edge columns run on to the screen's edges, so
                // the page's ground, header line and footer reach the sides instead of ending in a hard edge (fill2-pause.png, build 12).
                const int l = extra / 2;
                std::fill(dst, dst + l, src[0]);
                std::copy(src, src + w16, dst + l);
                std::fill(dst + l + w16, dst + w, src[w16 - 1]);
                continue;
            }
            int o = 0;
            for (int x = 0; x < w16; ++x) {
                dst[o++] = src[x];
                for (int k = 0; k < 2; ++k) if (x == seam[k]) for (int i = 0; i < add[k]; ++i) dst[o++] = src[x];
            }
        }
    }
    ps2::gs::gpu::set_page_backdrop(ps2::gs::gpu::ui_swap::page_blur());
    ps2::gs::gpu::set_overlay(px.data(), static_cast<std::uint32_t>(w), static_cast<std::uint32_t>(h), 0, 0);
    shown = true; shown_gen = got; sw = w; sh = h;
}

int run_window(const std::function<int()> &emulate) {
    // HIS IN-GAME "MODS" PAGE in FFX's own main menu (above Sphere Grid) with the cutscene skip and the scene selector, and the gore
    // it lists: the PC starts both in main.cpp only under PS2_RINGGATE (with its Windows-only Minecraft link); here they start alone.
    // Their hook points are already in the game code (generated\ffx: hook_entry at 0x2471A0 ...).
    ps2::init_graphics();
    ps2::WindowTarget target;
    target.kind = ps2::WindowTarget::Android;
    target.surface = g_window;
    target.width = g_width.load();
    target.height = g_height.load();
    const bool attached = ps2::attach_window(target);
    if (g_look.load() >= 0) ps2::set_video_options((ps2::video_options() & ~7u) | static_cast<std::uint32_t>(g_look.load()));
    LOGI("window: %ux%u, %s", target.width, target.height, attached ? "presenting through WebGPU" : "NO PICTURE: the surface was refused");
    if (!attached) return 1;
    oasis_kh_wide = std::getenv("OASIS_KH_WIDE") != nullptr;
    ps2::g_options.on_vblank = [] {
        kh_wide_data();
        // SCENE SKIP (his word 2026-12-22; Port.skip): while it is on the port fast-forwards as the PC's FFX skip does (window.cpp 1565:
        // one picture in 30, no clock wait, the skipped sound dropped), so a scene or film passes quickly and the game's state stays
        // exactly as if it had been watched.
        const bool ff = ps2::fast_forward();
        const auto due = pace_due();   // before the post: the drawing thread reads this frame's time
        if (!ff || ps2::frames_run() % 30 == 0) ps2::post_present();
        if (!ff) std::this_thread::sleep_until(due);
        feed_pad();
    };
    if (pace_gate_on()) ps2_present_gate = present_gate;
    ps2::start_render_thread();
    if (!std::getenv("PS2_NO_VU_THREAD")) {   // the PC's own switch (host\\window.cpp 2410, main.cpp 676): tests can run the vector unit on the game thread
        ps2::start_vu_thread();
        std::thread(ps2::run_vu_thread).detach();
    }
    std::thread(stall_reporter).detach();
    std::atomic<bool> done{false};
    int result = 0;
    ps2::host::BigStackThread emulation([&] {
        result = emulate();
        done.store(true);
        ps2::wake_render_thread();
    });
    // This thread IS the drawing thread, as the PC's window thread is (window.cpp 2446-2452): it draws what the emulation posted
    // and waits when there is nothing. First version slept here instead, and the game thread waited for it for ever inside
    // ps2::boot (stall stacks of 2026-12-22: "ps2 emulation" in ps2::gs::state, this thread in sleep_for).
    // AUTO-SAVE (his word 2026-12-22: "save every so often ... even in battle, like a save state, so I can continue where I left"):
    // the port's own quick save (ps2::quick_request, the PC's F5: the whole machine, taken by the emulation at a frame boundary),
    // asked for every g_autosave_s seconds of play. CONTINUE in the pre-launcher starts with --load-state newest.
    std::thread([&done] {
        int played = 0;
        while (!done.load()) {
            std::this_thread::sleep_for(std::chrono::seconds(1));
            if (!g_playing.load()) continue;
            const int every = g_autosave_s.load();
            if (every > 0 && ++played >= every) { played = 0; ps2::quick_request(ps2::QuickKey::save); LOGI("auto-save asked"); }
        }
    }).detach();
    const std::function<void(const std::uint32_t *, std::uint32_t, std::uint32_t)> none;
    while (!done.load()) {
        page_overlay();
        menu_requests();
        if (ps2::render_pending(true, none, [] {}, 8.0) == ps2::Rendered::idle) ps2::wait_render_work(4);
    }
    emulation.join();
    ps2::flush_memory_card();
    return result;
}

// ---- the Kotlin side (com.oasis.kh.Port)
// FULL SCREEN 19.5:9 (his word 2026-12-22: "make each game draw the wider picture so it fills the screen"). Kingdom Hearts' picture values are
// constants in its main program, compiled into this app: generated\kh units 0004, 0041, 0058 carry both values under #if __ANDROID__ and read
// this switch (the places are the PCSX2 collection's 16:9 group for SLUS-20370; the game's own values were read from his disc's program; ours
// take the same change to 19.5:9). The text-box width is DATA (0x0048E550, 1.0 on the disc, 1.3333 in the 16:9 group, 1.625 here): written
// only while the word holds one of the two values, and put back when the setting is off (quick saves carry it).
// NOT handled: the films (the group's two "FMV fix" words are not understood yet), so a film is stretched in full screen.
extern "C" int oasis_kh_wide = 0;
static void kh_wide_data() {
    const std::uint32_t now = ps2::ld32(0x0048E550u), want = oasis_kh_wide ? 0x3FD00000u : 0x3F800000u;
    if (now != want && (now == 0x3FD00000u || now == 0x3F800000u)) ps2::st32(0x0048E550u, want);
}

extern "C" {

JNIEXPORT void JNICALL Java_com_oasis_kh_Port_surface(JNIEnv *env, jclass, jobject surface, jint width, jint height) {
    if (surface && !g_window) g_window = ANativeWindow_fromSurface(env, surface);
    g_width.store(static_cast<std::uint32_t>(width));
    g_height.store(static_cast<std::uint32_t>(height));
    g_resized.store(true);
}

JNIEXPORT void JNICALL Java_com_oasis_kh_Port_skip(JNIEnv *, jclass, jboolean on) { ps2::set_fast_forward(on); LOGI("scene skip %s at frame %llu", on ? "ON" : "off", static_cast<unsigned long long>(ps2::frames_run())); }

JNIEXPORT void JNICALL Java_com_oasis_kh_Port_pad(JNIEnv *, jclass, jint buttons, jint axes) {
    g_buttons.store(static_cast<std::uint32_t>(buttons));
    g_axes.store(static_cast<std::uint32_t>(axes));
}

// A start setting the runtime reads from the environment (PS2_SCALE, PS2_SHARP_2D, PS2_NIS ...: gs/gpu/gpu.cpp 5323-5328, system.cpp 743).
JNIEXPORT void JNICALL Java_com_oasis_kh_Port_env(JNIEnv *env, jclass, jstring name, jstring value) {
    const char *n = env->GetStringUTFChars(name, nullptr), *v = env->GetStringUTFChars(value, nullptr);
    setenv(n, v, 1);
    env->ReleaseStringUTFChars(name, n);
    env->ReleaseStringUTFChars(value, v);
}

JNIEXPORT void JNICALL Java_com_oasis_kh_Port_quickSave(JNIEnv *, jclass) { ps2::quick_request(ps2::QuickKey::save); LOGI("quick save asked (View + right stick)"); }

JNIEXPORT void JNICALL Java_com_oasis_kh_Port_autosave(JNIEnv *, jclass, jint seconds) { g_autosave_s.store(seconds); }
// The game screen came to the front (true) or left it (false). Leaving takes a quick save first: Android may end a background app.
JNIEXPORT void JNICALL Java_com_oasis_kh_Port_playing(JNIEnv *, jclass, jboolean on) {
    if (!on && g_playing.load()) ps2::quick_request(ps2::QuickKey::save);
    g_playing.store(on);
}

JNIEXPORT void JNICALL Java_com_oasis_kh_Port_look(JNIEnv *, jclass, jint options) { g_look.store(options); }

JNIEXPORT void JNICALL Java_com_oasis_kh_Port_mute(JNIEnv *, jclass, jboolean on) { g_mute.store(on); }

// Runs the port: the arguments are main.cpp's own (disc image, --window, --game-dir, --memcard ...). Returns when the game ends.
JNIEXPORT jint JNICALL Java_com_oasis_kh_Port_run(JNIEnv *env, jclass, jobjectArray args) {
    std::vector<std::string> owned{"ps2run"};
    const jsize n = env->GetArrayLength(args);
    for (jsize i = 0; i < n; ++i) {
        auto s = static_cast<jstring>(env->GetObjectArrayElement(args, i));
        const char *c = env->GetStringUTFChars(s, nullptr);
        owned.emplace_back(c);
        env->ReleaseStringUTFChars(s, c);
    }
    // (first boot, 2026-12-22) the port said "cannot open disc image" without a reason: say here whether the file opens and why not
    for (std::size_t i = 1; i + 1 < owned.size(); ++i)
        if (owned[i] == "--disc") {
            std::FILE *f = std::fopen(owned[i + 1].c_str(), "rb");
            LOGI("disc image %s: %s (errno %d: %s)", owned[i + 1].c_str(), f ? "opens" : "does NOT open", f ? 0 : errno, f ? "" : std::strerror(errno));
            if (f) std::fclose(f);
        }
    std::vector<char *> argv;
    for (auto &s : owned) argv.push_back(s.data());
    argv.push_back(nullptr);
    return ps2_main(static_cast<int>(owned.size()), argv.data());
}

}
