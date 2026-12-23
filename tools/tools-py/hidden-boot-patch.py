# hidden-boot-patch.py <android_window.cpp>...   Puts the HIDDEN BOOT into an app's native window file (once; looks for boot_hide_frame).
# His word 2026-12-25: "remove the boot up logos in each games after the pre lunchar dont need to see the boot loader twice".
import sys
A = '''// HIDDEN BOOT (his word 2026-12-25: the launcher already plays the boot logos, so the game must not show them a second time).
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
    ps2::set_pad_buttons(static_cast<std::uint16_t>(g_buttons.load() | boot_press()), 0);'''
B = '''        // HIDDEN BOOT (see boot_hide_frame): fast-forward with no picture until the game's title frame, then as normal.
        static int boot_state = 0;   // 0 not looked at, 1 hiding, 2 over
        if (boot_state == 0) { boot_state = boot_hidden() ? 1 : 2; if (boot_state == 1) { ps2::set_fast_forward(true); LOGI("hidden boot: to frame %llu", static_cast<unsigned long long>(boot_hide_frame())); } }
        if (boot_state == 1 && !boot_hidden()) { boot_state = 2; ps2::set_fast_forward(false); LOGI("hidden boot: over at frame %llu", static_cast<unsigned long long>(ps2::frames_run())); }
        const bool ff = ps2::fast_forward();
        const auto due = pace_due();   // before the post: the drawing thread reads this frame's time
        if (boot_state == 1) { ps2::post_present(); perf_hint_end(); feed_pad(); return; }   // EVERY picture is still handed over, only without the clock wait: post_present is what makes the game wait for the drawing thread (gs.cpp: at most 2 pictures behind); with none, and with one in 30, the drawing queue grew until "mmap failed: Out of memory" 8 s in (Hit & Run, 2026-12-25). The game screen keeps a black cover on until bootOver().'''
for f in sys.argv[1:]:
    t = open(f, encoding='utf-8', newline='').read()
    if 'Port_bootOver' in t: print(f, 'already'); continue
    a0 = 'void feed_pad() {\n    ps2::set_pad_buttons(static_cast<std::uint16_t>(g_buttons.load()), 0);'
    b0 = '        const bool ff = ps2::fast_forward();\n        const auto due = pace_due();   // before the post: the drawing thread reads this frame\'s time'
    nl = '\r\n' if '\r\n' in t else '\n'
    a0, b0, a, b = [s.replace('\n', nl) for s in (a0, b0, A, B)]
    if t.count(a0) != 1 or t.count(b0) != 1: sys.exit(f + ': anchors not found once')
    t = t.replace(a0, a).replace(b0, b)
    import re
    g = re.search(r'Java_com_oasis_(\w+?)_Port_skip', t).group(1)
    t = t.rstrip() + nl + '// HIDDEN BOOT: true once the game has reached its title (or there is no hidden boot); the game screen then takes its black cover off.' + nl + 'extern "C" JNIEXPORT jboolean JNICALL Java_com_oasis_' + g + '_Port_bootOver(JNIEnv *, jclass) { return boot_hidden() ? JNI_FALSE : JNI_TRUE; }' + nl
    for inc in ('<vector>', '<utility>', '<cstring>'):
        if '#include ' + inc not in t:
            i = t.index('#include <'); t = t[:i] + '#include ' + inc + nl + t[i:]
    open(f, 'w', encoding='utf-8', newline='').write(t); print(f, 'done')
