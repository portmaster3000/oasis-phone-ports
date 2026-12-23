// OASiS FFX for Android: the phone's side of the PC port's window (2026-12-22).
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
#include <utility>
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

extern "C" int ps2_drop_bars;
extern "C" float ps2_film_fill;
extern "C" float ps2_picture_zoom;   // the runtime's fill zoom (gpu.cpp), set once in run_window
// PERFORMANCE HINTS (ADPF), TEST SWITCH ONLY: env OASIS_PERF_HINT=1 (his "dont let the app thermal throttle my phone", 2026-12-23).
// Android's throttle cannot be bypassed and is not touched; this only TELLS Android how long one emulated frame may take (16.67 ms, one
// PS2 vblank, the step pace_due() schedules) and how long the last one really took, so its scheduler can run our threads no faster than
// that needs. Functions are the NDK's <android/performance_hint.h> (API 33), looked up by name so the app still loads on API 29.
// The session holds every thread of ours named "ps2 ..." (the profile of 2026-12-23: vu1, emulation, gpu, submit, tiles).
// MEASURED 2026-12-23, Azkaban's corridor, off/on/off/on (heatab.sh; logcat confirmed "session made, 10 threads" in the on runs):
//   processor time of "ps2 vu1" in 10 s: off 8040, 8040 ms; on 8300, 7800 ms. Cores 0-5 ran at 2.5-3.6 GHz in all four runs,
//   pictures 30.2-30.3 a second in all four. NO MEASURABLE CHANGE: the threads are simply busy (vu1 80 % of a core). So the switch
//   stays a test switch and nothing sets it. Battery temperature was not captured (the script's reading failed twice).
static std::chrono::steady_clock::time_point g_hint_end = std::chrono::steady_clock::now();
static void perf_hint_frame() {
    static const bool on = std::getenv("OASIS_PERF_HINT") != nullptr;
    if (!on) return;
    using clock = std::chrono::steady_clock;
    static void *session = nullptr;
    static int (*report)(void *, std::int64_t) = nullptr;
    static bool tried = false;
    const auto begin = clock::now();
    if (!tried && ps2::frames_run() > 600) {   // 600 frames in: every thread of the port exists by then (measured: threads listed at 10 s)
        tried = true;
        auto get = reinterpret_cast<void *(*)()>(dlsym(RTLD_DEFAULT, "APerformanceHint_getManager"));
        auto create = reinterpret_cast<void *(*)(void *, const std::int32_t *, std::size_t, std::int64_t)>(dlsym(RTLD_DEFAULT, "APerformanceHint_createSession"));
        report = reinterpret_cast<int (*)(void *, std::int64_t)>(dlsym(RTLD_DEFAULT, "APerformanceHint_reportActualWorkDuration"));
        std::vector<std::int32_t> ids;
        if (DIR *d = opendir("/proc/self/task")) {
            while (dirent *e = readdir(d)) {
                if (e->d_name[0] < '0' || e->d_name[0] > '9') continue;
                char path[64], name[32] = {};
                std::snprintf(path, sizeof path, "/proc/self/task/%s/comm", e->d_name);
                if (std::FILE *f = std::fopen(path, "r")) { if (std::fgets(name, sizeof name, f) && std::strncmp(name, "ps2 ", 4) == 0) ids.push_back(std::atoi(e->d_name)); std::fclose(f); }
            }
            closedir(d);
        }
        void *manager = get ? get() : nullptr;
        if (manager && create && report && !ids.empty()) session = create(manager, ids.data(), ids.size(), 16666667);
        LOGI("perf hint: %s, %zu threads", session ? "session made" : "NOT available", ids.size());
    }
    if (session) {
        const auto took = std::chrono::duration_cast<std::chrono::nanoseconds>(begin - g_hint_end).count();
        if (took > 0 && took < 1000000000) report(session, took);
    }
}
// Where this frame's wait ended: the next frame's work is counted from here (so the sleep to pace_due is not counted as work).
static void perf_hint_end() { g_hint_end = std::chrono::steady_clock::now(); }

// HIDDEN BOOT (his word 2026-12-25: the launcher already plays the boot logos, so the game must not show them a second time).
// OASIS_BOOT_HIDE="<frame>,<f>:<hex mask>,<f>:<hex mask>..." (set by Settings.kt per game, every number MEASURED on a PC run of his disc
// and cited there). Until game frame <frame> the game really boots (every step, the memory card check too: nothing is jumped over), but
// fast-forwarded, with no picture and no sound, and the listed pad presses (6 frames each) skip its films. At <frame> (its title) the
// picture, the sound and the normal pace come on. A press of his own in that time still reaches the game.
static std::uint64_t boot_hide_frame() {
    static const std::uint64_t f = [] { const char *e = std::getenv("OASIS_BOOT_HIDE"); return e ? std::strtoull(e, nullptr, 10) : 0ull; }();
    return f;
}
static bool boot_hidden() { return ps2::frames_run() < boot_hide_frame(); }
static std::uint32_t boot_press() {
    static const std::vector<std::pair<std::uint64_t, std::uint32_t>> list = [] {
        std::vector<std::pair<std::uint64_t, std::uint32_t>> v;
        const char *e = std::getenv("OASIS_BOOT_HIDE");
        for (const char *p = e ? std::strchr(e, ',') : nullptr; p; p = std::strchr(p + 1, ',')) {
            char *end = nullptr; const std::uint64_t f = std::strtoull(p + 1, &end, 10);
            if (end && *end == ':') v.emplace_back(f, static_cast<std::uint32_t>(std::strtoul(end + 1, nullptr, 16)));
        }
        return v;
    }();
    if (!boot_hidden()) return 0;
    const std::uint64_t now = ps2::frames_run(); std::uint32_t m = 0;
    for (const auto &p : list) if (now >= p.first && now < p.first + 6) m |= p.second;
    return m;
}
void feed_pad() {
    ps2::set_pad_buttons(static_cast<std::uint16_t>(g_buttons.load() | boot_press()), 0);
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
// liboasissimpsons.so). His rule: a stall is a crash, read where it stands before changing anything.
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
extern "C" int oasis_hp3_wide;
static void hp3_wide();
static void hp3_rate();   // 60 pictures a second (test), below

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
    ps2::g_options.on_vblank = [] {
        // (Azkaban only: hp3_rate / hp3_wide write at that game's addresses; never called in this app)
        // SCENE SKIP (his word 2026-12-22; Port.skip): while it is on the port fast-forwards as the PC's FFX skip does (window.cpp 1565:
        // one picture in 30, no clock wait, the skipped sound dropped), so a scene or film passes quickly and the game's state stays
        // exactly as if it had been watched.
        perf_hint_frame();
        // HIDDEN BOOT (see boot_hide_frame): fast-forward with no picture until the game's title frame, then as normal.
        static int boot_state = 0;   // 0 not looked at, 1 hiding, 2 over
        if (boot_state == 0) { boot_state = boot_hidden() ? 1 : 2; if (boot_state == 1) { ps2::set_fast_forward(true); LOGI("hidden boot: to frame %llu", static_cast<unsigned long long>(boot_hide_frame())); } }
        if (boot_state == 1 && !boot_hidden()) { boot_state = 2; ps2::set_fast_forward(false); LOGI("hidden boot: over at frame %llu", static_cast<unsigned long long>(ps2::frames_run())); }
        const bool ff = ps2::fast_forward();
        const auto due = pace_due();   // before the post: the drawing thread reads this frame's time
        if (boot_state == 1) { ps2::post_present(); perf_hint_end(); feed_pad(); return; }   // EVERY picture is still handed over, only without the clock wait: post_present is what makes the game wait for the drawing thread (gs.cpp: at most 2 pictures behind); with none, and with one in 30, the drawing queue grew until "mmap failed: Out of memory" 8 s in (Hit & Run, 2026-12-25). The game screen keeps a black cover on until bootOver().
        if (!ff || ps2::frames_run() % 30 == 0) ps2::post_present();
        if (!ff) std::this_thread::sleep_until(due);
        perf_hint_end();
        feed_pad();
    };
    // FILL ZOOM, TEST SWITCH (his "anything must fill the screen fully", 2026-12-23): env OASIS_ZOOM=<0..1> shows the 4:3 picture wider,
    // top and bottom cut (runtime gpu.cpp encode_present). 1 = as wide as the screen. Nothing sets it yet: first seen by picture.
    if (const char *f = std::getenv("OASIS_STDERR")) { std::freopen(f, "w", stderr); std::setvbuf(stderr, nullptr, _IOLBF, 0); }   // measuring: the runtime's own log lines into a file of the app
    // (Azkaban only: OASIS_HP3_WIDE is not read in this app)
    if (const char *z = std::getenv("OASIS_ZOOM")) ps2_picture_zoom = std::strtof(z, nullptr);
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

// ---- the Kotlin side (com.oasis.simpsons.Port)
// 60 PICTURES A SECOND (his open item "Azkaban 30 vs 60"; TEST SWITCH ONLY until proven: env OASIS_HP3_60). The PCSX2 collection's patch file
// for this disc (SLUS-20926_51E019BC.pnach, group "60 FPS" by asasega) changes ONE data word: 0x0047B81C from 2 to 1; his disc's program holds
// 2 there (read from SLUS_209.26). Written only while the word holds one of the two values, and put back to 2 when the switch is off
// (quick saves carry it). Whether the game's speed stays right at 60 is NOT known yet: that is what the test is for.
// A REALLY WIDER PICTURE (his "anything must fill the screen fully" and "the screen are over fillling to zoom in", 2026-12-23): not a zoom.
// TEST SWITCH env OASIS_HP3_WIDE=1 (the public 16:9 values) or 2 (19.5:9). Source: the PCSX2 collection's SLUS-20926_51E019BC.pnach,
// groups "Widescreen 16:9" and "Remove Blackbars" (PeterDelta). His disc's program holds the expected words at every place (read from
// SLUS_209.26: 0021ACAC lui 3F80, 003DB0C4 lui 4348, 00134338 lui 3B08, 00129E9C lui 3FAA, 004C73B0 float 0.3333). The four code places
// are in generated\hp3 units 0046, 00B6, 000D, 000A under #if __ANDROID__ and read oasis_hp3_wide. Two DATA places are written here:
// 004C73B0 float 0.3333 -> 1.9036 (written only while the word holds one of the two; put back when off), and the byte 004D93C0 -> 0
// every frame (the scenes' black bars; the public entry writes it every frame too). NOT understood: what 003DB0C4, 00134338 and
// 004C73B0 measure, so 19.5:9 uses the 16:9 values there. Nothing sets the switch until the pictures say it is right.
extern "C" { int oasis_hp3_wide = 0; }
static void hp3_wide() {
    std::uint32_t now; std::memcpy(&now, &ps2::g_ram[0x4C73B0], 4);
    const std::uint32_t off = 0x3EAAAAABu, on = 0x3FF3AAABu, want = oasis_hp3_wide ? on : off;
    if ((now == off || now == on) && now != want) std::memcpy(&ps2::g_ram[0x4C73B0], &want, 4);
    // MEASURING (env OASIS_HP3_BARLOG): what the game itself keeps in the 16 bytes at 004D93C0, printed whenever they change
    static const bool barlog = std::getenv("OASIS_HP3_BARLOG") != nullptr;
    if (barlog) { static std::uint8_t was[16]; static long n = 0; ++n; if (std::memcmp(was, &ps2::g_ram[0x4D93C0], 16) != 0) { std::memcpy(was, &ps2::g_ram[0x4D93C0], 16);
        __android_log_print(ANDROID_LOG_INFO, "OASiSSIMPSONS", "bars f%ld: %02x %02x %02x %02x  %02x %02x %02x %02x  %02x %02x %02x %02x  %02x %02x %02x %02x", n, was[0],was[1],was[2],was[3],was[4],was[5],was[6],was[7],was[8],was[9],was[10],was[11],was[12],was[13],was[14],was[15]); } }
    // MEASURED on his phone 2026-12-23 (logs\wide4-bars.txt): the game writes 1 to the bytes 004D93C0 AND 004D93C4 once when a scene
    // starts (frame 5205) and 0 to both once when it ends (7140). OASIS_HP3_BARMASK (test): bit 0 zeroes the first, bit 1 the second.
    static const int mask = [] { const char *m = std::getenv("OASIS_HP3_BARMASK"); return m ? std::atoi(m) : 0; }();
    if (oasis_hp3_wide && (mask & 1)) ps2::g_ram[0x4D93C0] = 0;
    if (oasis_hp3_wide && (mask & 2)) ps2::g_ram[0x4D93C4] = 0;
    // Run wide5 (mask 2): bars stayed, so the bars are the FIRST byte alone. The second byte is left to the game and is our scene flag:
    // while it is up the runtime draws no interface pieces (gpu.cpp squeeze_draw, ps2_ui_hide), so a scene fills the screen bare.
    // Run wide6: with the first byte zeroed the HUD stayed on in scenes (the second byte did not serve as a flag). So the default is now
    // mask 0 = the game untouched (it hides its own HUD in a scene) and the bars are simply not drawn (gpu.cpp, ps2_drop_bars).
    ps2_drop_bars = oasis_hp3_wide && mask == 0 && ps2::g_ram[0x4D93C0] != 0;   // only while the game says a scene is on (a page's borders look like bars)
    // FILMS (run def28: the two opening films came out stretched with their own bands): the runtime makes a film's sprite taller so
    // it fills in its true shape. 1.625 = 19.5:9 over 4:3. OASIS_HP3_FILM (test) names another factor; 1 = as the disc draws it.
    // WHEN: the game's own marker. Seven PC snapshots (logs\hp3-f1500..f9000.state, 2026-12-23): the word at 0x5142F0 is 1 in both
    // opening films (frames 1500, 2700) and 0 on the "I solemnly swear" page, in scenes and in play; the only small value in
    // 0x3F0000..0x600000 that does that. OASIS_HP3_FILM (test): another factor, 1 = as the disc draws it. Its changes go to logcat.
    static const float film = [] { const char *f = std::getenv("OASIS_HP3_FILM"); return f ? std::strtof(f, nullptr) : 1.625f; }();
    std::uint32_t fm; std::memcpy(&fm, ps2::g_ram + 0x5142F0, 4);
    static std::uint32_t fm_was = 0xFFFFFFFFu;
    if (fm != fm_was) { __android_log_print(ANDROID_LOG_INFO, "OASiSSIMPSONS", "film marker 0x5142F0: %u (was %u)", fm, fm_was); fm_was = fm; }
    ps2_film_fill = (oasis_hp3_wide && fm == 1u) ? film : 0.0f;
}
static void hp3_rate() {
    static const bool fast = std::getenv("OASIS_HP3_60") != nullptr;
    const std::uint32_t now = ps2::ld32(0x0047B81Cu), want = fast ? 1u : 2u;
    if (now != want && (now == 1u || now == 2u)) { ps2::st32(0x0047B81Cu, want); LOGI("rate word 0x47B81C set to %u at frame %llu", want, static_cast<unsigned long long>(ps2::frames_run())); }
}

extern "C" {

JNIEXPORT void JNICALL Java_com_oasis_simpsons_Port_surface(JNIEnv *env, jclass, jobject surface, jint width, jint height) {
    if (surface && !g_window) g_window = ANativeWindow_fromSurface(env, surface);
    g_width.store(static_cast<std::uint32_t>(width));
    g_height.store(static_cast<std::uint32_t>(height));
    g_resized.store(true);
}

JNIEXPORT void JNICALL Java_com_oasis_simpsons_Port_skip(JNIEnv *, jclass, jboolean on) { ps2::set_fast_forward(on); LOGI("scene skip %s at frame %llu", on ? "ON" : "off", static_cast<unsigned long long>(ps2::frames_run())); }

JNIEXPORT void JNICALL Java_com_oasis_simpsons_Port_pad(JNIEnv *, jclass, jint buttons, jint axes) {
    g_buttons.store(static_cast<std::uint32_t>(buttons));
    g_axes.store(static_cast<std::uint32_t>(axes));
}

// A start setting the runtime reads from the environment (PS2_SCALE, PS2_SHARP_2D, PS2_NIS ...: gs/gpu/gpu.cpp 5323-5328, system.cpp 743).
JNIEXPORT void JNICALL Java_com_oasis_simpsons_Port_env(JNIEnv *env, jclass, jstring name, jstring value) {
    const char *n = env->GetStringUTFChars(name, nullptr), *v = env->GetStringUTFChars(value, nullptr);
    setenv(n, v, 1);
    env->ReleaseStringUTFChars(name, n);
    env->ReleaseStringUTFChars(value, v);
}

JNIEXPORT void JNICALL Java_com_oasis_simpsons_Port_quickSave(JNIEnv *, jclass) { ps2::quick_request(ps2::QuickKey::save); LOGI("quick save asked (View + right stick)"); }

JNIEXPORT void JNICALL Java_com_oasis_simpsons_Port_autosave(JNIEnv *, jclass, jint seconds) { g_autosave_s.store(seconds); }
// The game screen came to the front (true) or left it (false). Leaving takes a quick save first: Android may end a background app.
JNIEXPORT void JNICALL Java_com_oasis_simpsons_Port_playing(JNIEnv *, jclass, jboolean on) {
    if (!on && g_playing.load()) ps2::quick_request(ps2::QuickKey::save);
    g_playing.store(on);
}

JNIEXPORT void JNICALL Java_com_oasis_simpsons_Port_look(JNIEnv *, jclass, jint options) { g_look.store(options); }

JNIEXPORT void JNICALL Java_com_oasis_simpsons_Port_mute(JNIEnv *, jclass, jboolean on) { g_mute.store(on); }

// Runs the port: the arguments are main.cpp's own (disc image, --window, --game-dir, --memcard ...). Returns when the game ends.
JNIEXPORT jint JNICALL Java_com_oasis_simpsons_Port_run(JNIEnv *env, jclass, jobjectArray args) {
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
// HIDDEN BOOT: true once the game has reached its title (or there is no hidden boot); the game screen then takes its black cover off.
extern "C" JNIEXPORT jboolean JNICALL Java_com_oasis_simpsons_Port_bootOver(JNIEnv *, jclass) { return boot_hidden() ? JNI_FALSE : JNI_TRUE; }
