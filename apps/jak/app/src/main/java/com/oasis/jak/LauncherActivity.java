package com.oasis.jak;

import android.app.Activity;
import android.content.Intent;
import android.media.MediaPlayer;
import android.os.Bundle;
import android.util.Base64;
import android.view.View;
import android.webkit.JavascriptInterface;
import android.webkit.WebView;
import java.io.File;
import java.nio.file.Files;

/** The pre-launcher: OpenGOAL's launcher laid out for the phone (assets/launcher.html, from the mock-up he approved 2026-12-23). The WebView
 *  only ever shows that one local page: the app has no INTERNET permission. Pictures and menu music are files in files/launcher (pushed from
 *  the PC), never inside the app package. */
public class LauncherActivity extends Activity {
    private WebView web;
    private MediaPlayer music;
    private File dir() { return new File(getFilesDir(), "launcher"); }

    class Bridge {
        /** A picture from files/launcher as a data: address (a WebView page from the package may not load files itself). "" if it is not there. */
        @JavascriptInterface public String frame(String name) {
            try {
                File f = new File(dir(), new File(name).getName());
                if (!f.isFile()) return "";
                String type = name.endsWith(".webp") ? "image/webp" : name.endsWith(".png") ? "image/png" : "image/jpeg";
                return "data:" + type + ";base64," + Base64.encodeToString(Files.readAllBytes(f.toPath()), Base64.NO_WRAP);
            } catch (Exception e) { return ""; }
        }
        @JavascriptInterface public boolean installed(String game) { return new File(getFilesDir(), "data/out/" + game + "/iso").isDirectory(); }
        /** Scene select and cheats (ours): the chosen continue point and cheat bits go to GameActivity, which writes oasis-start.txt for the game. */
        @JavascriptInterface public void start(final String game, final String scene, final String on, final String off) {
            runOnUiThread(() -> {
                stopMusic();
                Intent i = new Intent(LauncherActivity.this, GameActivity.class).putExtra("game", game);
                if (scene != null && scene.length() > 0) i.putExtra("scene", scene);
                i.putExtra("cheats_on", on).putExtra("cheats_off", off);
                if (getIntent().getBooleanExtra("mute", false)) i.putExtra("mute", true);
                startActivity(i);
            });
        }
        @JavascriptInterface public String pref(String k, String d) { return getSharedPreferences("launcher", 0).getString(k, d); }
        @JavascriptInterface public void setPref(String k, String v) { getSharedPreferences("launcher", 0).edit().putString(k, v).apply(); }
        @JavascriptInterface public void play(final String game) {
            runOnUiThread(() -> {
                stopMusic();
                Intent i = new Intent(LauncherActivity.this, GameActivity.class).putExtra("game", game);
                if (getIntent().getBooleanExtra("mute", false)) i.putExtra("mute", true);
                startActivity(i);
            });
        }
    }

    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
        getWindow().getAttributes().layoutInDisplayCutoutMode = android.view.WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES;
        web = new WebView(this);
        web.setBackgroundColor(0xff0b0b0b);
        web.getSettings().setJavaScriptEnabled(true);
        web.getSettings().setMediaPlaybackRequiresUserGesture(false);
        web.addJavascriptInterface(new Bridge(), "Android");
        setContentView(web);
        web.loadUrl("file:///android_asset/launcher.html");
    }

    // menu music: files/launcher/music.ogg (or .mp3), ripped on the PC from his own game data; silent if the file is not there or a test asked for mute
    private void startMusic() {
        if (music != null || getIntent().getBooleanExtra("mute", false)) return;
        for (String n : new String[] { "music.ogg", "music.mp3", "music.wav" }) {
            File f = new File(dir(), n);
            if (!f.isFile()) continue;
            try { music = new MediaPlayer(); music.setDataSource(f.getPath()); music.setLooping(true); music.prepare(); music.start(); } catch (Exception e) { music = null; }
            return;
        }
    }
    private void stopMusic() { try { if (music != null) music.release(); } catch (Exception e) {} music = null; }
    @Override protected void onResume() { super.onResume(); startMusic(); }
    @Override protected void onPause() { super.onPause(); stopMusic(); }
}
