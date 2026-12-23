package com.oasis.jak;

import android.os.Bundle;
import android.system.Os;
import java.io.File;
import java.util.ArrayList;
import org.libsdl.app.SDLActivity;

/** The game: SDL's Android screen running OpenGOAL's engine (libmain.so, built from D:\jak-android\src). */
public class GameActivity extends SDLActivity {
    // The app's own inner folder (/data/data/com.oasis.jak/files): data\ (from the PC, copied in as the app's own user so the engine may write
    // its log beside it: the first start failed with "Permission denied ... data/log" on files the cable's shell user owned), cfg\ (settings, saves), log.txt
    private File root() { return getFilesDir(); }

    @Override protected void onCreate(Bundle b) {
        try {
            new File(root(), "cfg").mkdirs();
            Os.setenv("OASIS_JAK_LOG", new File(root(), "log.txt").getPath(), true);
            Os.setenv("HOME", new File(root(), "cfg").getPath(), true);
            // one-run switches from a test: --es env "A=1;B=2" (never saved)
            if (getIntent().getBooleanExtra("mute", false)) Os.setenv("OASIS_JAK_MUTE", "1", true);
            String env = getIntent().getStringExtra("env");
            if (env != null) for (String kv : env.split(";")) { int i = kv.indexOf('='); if (i > 0) Os.setenv(kv.substring(0, i), kv.substring(i + 1), true); }
            // THE START FILE for the game code (pc/pckernel.gc, oasis-start-continue): scene selector and cheats. Written on EVERY start,
            // so a plain start always says "- 0 0" (no scene, no cheat change) and nothing is left over from the start before.
            // --es scene <continue point name>   --es cheats_on <bits>   --es cheats_off <bits>   (the launcher sends the same extras)
            String game = getIntent().getStringExtra("game"); if (game == null) game = "jak1";
            File sdir = new File(root(), "cfg/OpenGOAL/" + game + "/settings"); sdir.mkdirs();
            String scene = getIntent().getStringExtra("scene");
            if (scene == null || !scene.matches("[a-z0-9-]{2,40}")) scene = "-";
            long on = 0, off = 0;
            try { String v = getIntent().getStringExtra("cheats_on"); if (v != null) on = Long.parseLong(v); } catch (Exception e) {}
            try { String v = getIntent().getStringExtra("cheats_off"); if (v != null) off = Long.parseLong(v); } catch (Exception e) {}
            try (java.io.FileWriter w = new java.io.FileWriter(new File(sdir, "oasis-start.txt"))) { w.write(scene + " " + on + " " + off + "\n"); }
        } catch (Exception e) { android.util.Log.e("OASiSJak", "env", e); }
        super.onCreate(b);
        // EVEN FRAMES: the game makes 60 pictures a second and his screen runs at 120 Hz (dumpsys display while the game ran, 2026-12-22:
        // mActiveRenderFrameRate=120). Sixty pictures on a 120 Hz screen can land 1, 2 or 3 refreshes apart, which is the "camera stutter
        // when moving around" he reported while the game's own counter said 60/s. Ask Android to run this window's screen at the game's
        // rate (the game's "fps" setting, 60 unless OASIS_JAK_HZ says otherwise; 0 = leave the screen alone). A request, not a setting:
        // it ends with the window and changes nothing saved on the phone.
        try {
            String hz = Os.getenv("OASIS_JAK_HZ");
            float want = hz == null ? 60f : Float.parseFloat(hz);
            if (want > 0) {
                android.view.WindowManager.LayoutParams lp = getWindow().getAttributes();
                lp.preferredRefreshRate = want;
                // Build 15 showed the plain request is not honoured on his phone (screen stayed at 120), and build 16 showed Android
                // refuses "wait 2 refreshes" from the game (eglSwapInterval(2) failed). So also: pick the screen's own 60 Hz mode at
                // the same size if it lists one, and tell Android the game surface's rate (Surface.setFrameRate, Android 11+), which
                // is the system's own way for a 60-picture game on a faster screen.
                android.view.Display d = getWindowManager().getDefaultDisplay();
                android.view.Display.Mode cur = d.getMode();
                StringBuilder modes = new StringBuilder();
                for (android.view.Display.Mode m : d.getSupportedModes()) {
                    modes.append(m.getPhysicalWidth()).append('x').append(m.getPhysicalHeight()).append('@').append(m.getRefreshRate()).append(' ');
                    if (m.getPhysicalWidth() == cur.getPhysicalWidth() && m.getPhysicalHeight() == cur.getPhysicalHeight()
                            && Math.abs(m.getRefreshRate() - want) < 0.5f) lp.preferredDisplayModeId = m.getModeId();
                }
                android.util.Log.i("OASiSJak", "screen modes: " + modes + "| asked mode id " + lp.preferredDisplayModeId);
                getWindow().setAttributes(lp);
                final float rate = want;
                final android.os.Handler h = new android.os.Handler(getMainLooper());
                for (int ms : new int[] {1500, 5000}) h.postDelayed(() -> {
                    try {
                        if (android.os.Build.VERSION.SDK_INT >= 31 && mSurface != null && mSurface.getHolder().getSurface().isValid()) {
                            mSurface.getHolder().getSurface().setFrameRate(rate, android.view.Surface.FRAME_RATE_COMPATIBILITY_FIXED_SOURCE,
                                    android.view.Surface.CHANGE_FRAME_RATE_ALWAYS);
                            android.util.Log.i("OASiSJak", "surface frame rate asked: " + rate);
                        }
                    } catch (Exception e) { android.util.Log.w("OASiSJak", "setFrameRate: " + e); }
                }, ms);
            }
        } catch (Exception e) { android.util.Log.w("OASiSJak", "refresh rate request: " + e); }
    }

    // order matters: each library after the ones it needs; the last one holds SDL_main
    @Override protected String[] getLibraries() {
        return new String[] { "c++_shared", "SDL3", "fmt", "lzokay", "stb_image", "sqlite3", "tree-sitter", "replxx", "libtinyfiledialogs", "draco", "tiny_gltf", "common", "imgui", "main" };
    }

    @Override protected String[] getArguments() {
        ArrayList<String> a = new ArrayList<>();
        String game = getIntent().getStringExtra("game"); if (game == null) game = "jak1";
        a.add("-v"); a.add("--game"); a.add(game);
        a.add("--proj-path"); a.add(new File(root(), "data").getPath());
        a.add("--config-path"); a.add(new File(root(), "cfg").getPath());
        if (getIntent().getBooleanExtra("nodisplay", false)) a.add("--no-display");
        a.add("--"); a.add("-boot"); a.add("-fakeiso");
        return a.toArray(new String[0]);
    }
}
