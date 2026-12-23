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
#include "ffxmenu/ffxmenu.hpp"
#include "gore/gore.hpp"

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

#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, "OASiSFFX", __VA_ARGS__)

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

void feed_pad() {
    ps2::set_pad_buttons(static_cast<std::uint16_t>(g_buttons.load()), 0);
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
// liboasisffx.so). His rule: a stall is a crash, read where it stands before changing anything.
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
                if (std::strncmp(comm, "ps2", 3) == 0 || std::strncmp(comm, "ffx-port", 8) == 0) {
                    tgkill(getpid(), tid, SIGUSR2);
                    std::this_thread::sleep_for(std::chrono::milliseconds(150));  // one stack at a time in the log
                }
            }
            closedir(dir);
        }
    }
}

}  // namespace
extern "C" int oasis_ffx_wide;
static void ffx_wide_data();   // FULL SCREEN, below

bool open_window(bool) {
    if (!g_window) { LOGI("open_window: no surface yet"); return false; }
    open_audio();
    return true;
}

void poll_input() { feed_pad(); }

int run_window(const std::function<int()> &emulate) {
    // HIS IN-GAME "MODS" PAGE in FFX's own main menu (above Sphere Grid) with the cutscene skip and the scene selector, and the gore
    // it lists: the PC starts both in main.cpp only under PS2_RINGGATE (with its Windows-only Minecraft link); here they start alone.
    // Their hook points are already in the game code (generated\ffx: hook_entry at 0x2471A0 ...).
    ps2gore::start(ps2::g_options.game_dir);
    ffxmenu::start(ps2::g_options.game_dir);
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
    oasis_ffx_wide = std::getenv("OASIS_FFX_WIDE") != nullptr;
    ps2::g_options.on_vblank = [] {
        ffx_wide_data();
        const auto due = pace_due();   // before the post: the drawing thread reads this frame's time
        ps2::post_present();
        if (!ps2::fast_forward()) std::this_thread::sleep_until(due);
        feed_pad();
    };
    if (pace_gate_on()) ps2_present_gate = present_gate;
    ps2::start_render_thread();
    ps2::start_vu_thread();
    std::thread(ps2::run_vu_thread).detach();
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
    while (!done.load())
        if (ps2::render_pending(true, none, [] {}, 8.0) == ps2::Rendered::idle) ps2::wait_render_work(4);
    emulation.join();
    ps2::flush_memory_card();
    return result;
}

// ---- the Kotlin side (com.oasis.ffx.Port)
// FULL SCREEN 19.5:9 (his word 2026-12-22: "make each game draw the wider picture so it fills the screen"). The game's own picture values are
// instruction constants in its main program, which is compiled into this app: generated\ffx units 0006, 001D, 0029, 0058 carry both values
// under #if __ANDROID__ and read this switch (x scale 0.8 -> 0.492308, widths 512 -> 832 and 500 -> 936, world map and sphere grid 1.0 -> 0.615;
// all from our own patch file patches-ours\SLUS-20312_BB3D833A.pnach "Widescreen 19.5:9", proven on the emulator app 2026-12-21).
// The y scale is DATA (0x00311344, 0.93333 = 0x3F6EEEEF on the disc; wide 0x3F5EEEEF as that group): written only while the word holds one of
// the two, and put back when the setting is off (quick saves carry it).
extern "C" int oasis_ffx_wide = 0;
static void ffx_wide_data() {
    const std::uint32_t now = ps2::ld32(0x00311344u), want = oasis_ffx_wide ? 0x3F5EEEEFu : 0x3F6EEEEFu;
    if (now != want && (now == 0x3F5EEEEFu || now == 0x3F6EEEEFu)) ps2::st32(0x00311344u, want);
}

extern "C" {

JNIEXPORT void JNICALL Java_com_oasis_ffx_Port_surface(JNIEnv *env, jclass, jobject surface, jint width, jint height) {
    if (surface && !g_window) g_window = ANativeWindow_fromSurface(env, surface);
    g_width.store(static_cast<std::uint32_t>(width));
    g_height.store(static_cast<std::uint32_t>(height));
    g_resized.store(true);
}

JNIEXPORT void JNICALL Java_com_oasis_ffx_Port_pad(JNIEnv *, jclass, jint buttons, jint axes) {
    g_buttons.store(static_cast<std::uint32_t>(buttons));
    g_axes.store(static_cast<std::uint32_t>(axes));
}

// A start setting the runtime reads from the environment (PS2_SCALE, PS2_SHARP_2D, PS2_NIS ...: gs/gpu/gpu.cpp 5323-5328, system.cpp 743).
JNIEXPORT void JNICALL Java_com_oasis_ffx_Port_env(JNIEnv *env, jclass, jstring name, jstring value) {
    const char *n = env->GetStringUTFChars(name, nullptr), *v = env->GetStringUTFChars(value, nullptr);
    setenv(n, v, 1);
    env->ReleaseStringUTFChars(name, n);
    env->ReleaseStringUTFChars(value, v);
}

JNIEXPORT void JNICALL Java_com_oasis_ffx_Port_quickSave(JNIEnv *, jclass) { ps2::quick_request(ps2::QuickKey::save); LOGI("quick save asked (View + right stick)"); }

JNIEXPORT void JNICALL Java_com_oasis_ffx_Port_autosave(JNIEnv *, jclass, jint seconds) { g_autosave_s.store(seconds); }
// The game screen came to the front (true) or left it (false). Leaving takes a quick save first: Android may end a background app.
JNIEXPORT void JNICALL Java_com_oasis_ffx_Port_playing(JNIEnv *, jclass, jboolean on) {
    if (!on && g_playing.load()) ps2::quick_request(ps2::QuickKey::save);
    g_playing.store(on);
}

JNIEXPORT void JNICALL Java_com_oasis_ffx_Port_look(JNIEnv *, jclass, jint options) { g_look.store(options); }

JNIEXPORT void JNICALL Java_com_oasis_ffx_Port_mute(JNIEnv *, jclass, jboolean on) { g_mute.store(on); }

// Runs the port: the arguments are main.cpp's own (disc image, --window, --game-dir, --memcard ...). Returns when the game ends.
JNIEXPORT jint JNICALL Java_com_oasis_ffx_Port_run(JNIEnv *env, jclass, jobjectArray args) {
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
