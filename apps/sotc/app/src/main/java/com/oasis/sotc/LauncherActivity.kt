package com.oasis.sotc

import android.annotation.SuppressLint
import android.app.Activity
import android.content.Intent
import android.os.Bundle
import android.view.InputDevice
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.webkit.JavascriptInterface
import android.webkit.WebView
import java.io.File

/**
 * AZKABAN'S OWN PRE-LAUNCHER (his "Build them", 2026-12-22, after the mock-up ps2-android\mockups\azkaban-prelauncher-mock-v2.html):
 * the game's boot screens first, then a launcher in the game's own title-menu style. The page is assets/launcher.html (ours); its
 * pictures are frames of the game from HIS disc and are NOT in the app: they are read from files/launcher/frame_*.jpg in the app's
 * folder, beside his disc image. The WebView only ever shows that one local page: the app has no INTERNET permission.
 * Controller: D-pad / left stick, A = select, B = back (keys are passed to the page's act()).
 */
class LauncherActivity : Activity() {
    private lateinit var web: WebView
    // THE GAME'S OWN MENU SOUNDS: files/launcher/move.wav, ok.wav, back.wav in the app's folder, cut from the sound our PC port's sound chip
    // put out on HIS disc's title menu (tools-py\wavdiff.py). Not in the app. A missing file = the page's stand-in tone.
    private var pool: android.media.SoundPool? = null
    private val sounds = HashMap<String, Int>()

    /** What the page may ask the app. Settings keys are Settings.kt's own. */
    inner class Bridge {
        /** One picture of the launcher (files/launcher/frame_N.jpg, made from his disc) as a data: address the page can show. Tried first and
         *  showed broken pictures: a file:// address (build 3) and an intercepted https address (build 4; with no INTERNET permission the
         *  WebView blocks such loads before the app can answer them). */
        @JavascriptInterface fun frame(n: String): String {
            val f = File(Settings.dir(this@LauncherActivity), "launcher/frame_" + n.filter { it.isLetterOrDigit() } + ".jpg")
            val p = File(Settings.dir(this@LauncherActivity), "launcher/frame_" + n.filter { it.isLetterOrDigit() } + ".png")
            if (!f.isFile && p.isFile) return "data:image/png;base64," + android.util.Base64.encodeToString(p.readBytes(), android.util.Base64.NO_WRAP)
            return if (f.isFile) "data:image/jpeg;base64," + android.util.Base64.encodeToString(f.readBytes(), android.util.Base64.NO_WRAP) else ""
        }
        @JavascriptInterface fun get(key: String): Int = Settings.get(this@LauncherActivity, key)
        @JavascriptInterface fun set(key: String, value: Int) { Settings.set(this@LauncherActivity, key, value) }
        /** True when the animated boot is on the phone (files/launcher/boot.mp4): the page then shows no stills. */
        @JavascriptInterface fun bootVideo(): Boolean = bootFile.isFile
        /** The page left the boot (a press, or the film ended): the film stops, its layer goes, the menu music starts. */
        @JavascriptInterface fun bootEnd() = runOnUiThread { try { bootPlayer?.release() } catch (e: Exception) {}; bootPlayer = null; bootSurface?.visibility = View.GONE; bootDone = true; startMusic() }
        @JavascriptInterface fun snd(name: String): Boolean { val id = sounds[name] ?: return false; pool?.play(id, 1f, 1f, 1, 0, 1f); return true }
        @JavascriptInterface fun info(what: String): String = when (what) {
            "heat" -> Heat.text(web.context)
            "quick" -> Settings.quickSaves(this@LauncherActivity).firstOrNull()?.let { java.text.SimpleDateFormat("d MMM HH:mm", java.util.Locale.US).format(java.util.Date(it.lastModified())) } ?: "none yet (it starts at the title)"
            "card" -> Settings.card(this@LauncherActivity).let { if (it.exists() && it.length() > 0) "here (" + it.length() / 1024 + " KB)" else "made by the game at its first save" }
            "copies" -> (File(Settings.dir(this@LauncherActivity), "card-backups").list()?.size ?: 0).toString() + " kept (newest 5)"
            "disc" -> Settings.disc(this@LauncherActivity).let { if (it.exists()) if (it.isDirectory) "data pack (no disc file needed)" else it.name + " \u00b7 " + it.length() / 1048576 + " MB" else "NOT FOUND: put your own Shadow of the Colossus .iso in this app's folder" }
            "version" -> "0.1 \u00b7 build 1"
            else -> ""
        }
        /** LOAD and MEMORY CARD pages (his word 2026-12-25: these belong in the launcher, not behind the game's own menus). Read only. */
        @JavascriptInterface fun saves(): String = try {
            val day = java.text.SimpleDateFormat("d MMM HH:mm", java.util.Locale.US)
            val o = org.json.JSONObject()
            o.put("states", org.json.JSONArray(Settings.quickSaves(this@LauncherActivity).map { org.json.JSONObject().put("f", it.name).put("t", day.format(java.util.Date(it.lastModified()))).put("kb", it.length() / 1024) }))
            val card = Card(Settings.card(this@LauncherActivity))
            o.put("card", org.json.JSONArray(card.saves().map { s -> val fs = card.files(s); org.json.JSONObject().put("n", s.name).put("title", card.title(s)).put("t", s.modified).put("kb", (fs.sumOf { it.length } + 1023) / 1024).put("files", fs.size) }))
            o.put("copies", org.json.JSONArray((File(Settings.dir(this@LauncherActivity), "card-backups").listFiles() ?: emptyArray()).sortedByDescending { it.lastModified() }.map { org.json.JSONObject().put("f", it.name).put("t", day.format(java.util.Date(it.lastModified()))) }))
            o.toString()
        } catch (e: Exception) { "{\"states\":[],\"card\":[],\"copies\":[]}" }
        /** "continue" = from the newest auto-save if there is one; "title" = the game's own title menu. */
        @JavascriptInterface fun play(mode: String) = runOnUiThread {
            if (!Settings.disc(this@LauncherActivity).exists()) return@runOnUiThread
            val st = if (mode.startsWith("state:")) File(Settings.dir(this@LauncherActivity), "quick/states/" + File(mode.substring(6)).name).takeIf { it.isFile } else null   // "state:<file name>" = straight from that saved state
            startActivity(Intent(this@LauncherActivity, GameActivity::class.java).putExtra("continue", st != null || (mode == "continue" && Settings.quickSaves(this@LauncherActivity).isNotEmpty())).also { if (st != null) it.putExtra("state", st.path) })
        }
    }

    // THE ANIMATED BOOT (his word 2026-12-23: "non of pre luancher boot stuff is amited that hsould be", and its sound ran ahead of its
    // pictures): files/launcher/boot.mp4 in the app's folder = HIS game's own boot, recorded on this phone from his disc (boot-rec.sh) with
    // the sound of the same run in the same file (tools-py\boot-make.py), so nothing is heard before it is seen. Not in the app. It plays on a
    // layer under the page, which is see-through until the film ends or a press; then the menu and its music. With loop_ms in
    // launcher/boot.txt the film goes back there instead of ending (a press-start screen that keeps moving). No file = the stills as before.
    private val bootFile get() = File(Settings.dir(this), "launcher/boot.mp4")
    private var bootPlayer: android.media.MediaPlayer? = null
    private var bootSurface: android.view.SurfaceView? = null
    private var pageReady = false; private var surfReady = false; private var bootStarted = false; private var bootDone = false
    private fun startBoot() {
        if (bootStarted || !pageReady || !surfReady) return
        bootStarted = true
        try {
            bootPlayer = android.media.MediaPlayer().apply {
                setDataSource(bootFile.path); setDisplay(bootSurface!!.holder)
                val v = if (intent.getBooleanExtra("mute", false)) 0f else 1f   // the game's own mix
                val loop = try { File(Settings.dir(this@LauncherActivity), "launcher/boot.txt").readLines().first { it.startsWith("loop_ms=") }.substring(8).trim().toLong() } catch (e: Exception) { -1L }
                setOnSeekCompleteListener { it.start() }
                setOnCompletionListener { if (loop >= 0) it.seekTo(loop, android.media.MediaPlayer.SEEK_CLOSEST) else web.evaluateJavascript("endBoot()", null) }
                setVolume(v, v); prepare(); start()
            }
        } catch (e: Exception) { android.util.Log.w("OASiS", "boot film: " + e); bootPlayer = null; web.evaluateJavascript("endBoot()", null) }
    }

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // No game data in the app's folder yet (a fresh install on another phone): the "Get game data" screen first.
        if (!Settings.disc(this).exists()) { startActivity(Intent(this, DataSetup::class.java)); finish(); return }
        window.attributes = window.attributes.apply { layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS }
        pool = android.media.SoundPool.Builder().setMaxStreams(3).build()
        for (n in listOf("move", "ok", "back", "end")) File(Settings.dir(this), "launcher/$n.wav").let { if (it.isFile) sounds[n] = pool!!.load(it.path, 1) }
        web = WebView(this)
        web.setBackgroundColor(0xFF000000.toInt())
        web.settings.javaScriptEnabled = true                 // our own page only
        web.settings.allowFileAccess = true                   // the pictures in the app's own folder
        @Suppress("DEPRECATION") run { web.settings.allowFileAccessFromFileURLs = true }
        web.settings.mediaPlaybackRequiresUserGesture = false // the page's menu tones
        web.addJavascriptInterface(Bridge(), "Android")
        web.isFocusable = false                               // keys come to the Activity, which names them for the page
        if (bootFile.isFile) {
            val root = android.widget.FrameLayout(this)
            bootSurface = android.view.SurfaceView(this).also { v ->
                v.holder.addCallback(object : android.view.SurfaceHolder.Callback {
                    override fun surfaceCreated(h: android.view.SurfaceHolder) { surfReady = true; if (bootStarted) try { bootPlayer?.setDisplay(h); bootPlayer?.start() } catch (e: Exception) {} else startBoot() }
                    override fun surfaceChanged(h: android.view.SurfaceHolder, f: Int, w: Int, hh: Int) {}
                    override fun surfaceDestroyed(h: android.view.SurfaceHolder) { surfReady = false; try { bootPlayer?.pause(); bootPlayer?.setDisplay(null) } catch (e: Exception) {} }
                })
            }
            root.addView(bootSurface); web.setBackgroundColor(0); root.addView(web); setContentView(root)
            web.webViewClient = object : android.webkit.WebViewClient() { override fun onPageFinished(v: WebView, url: String) { pageReady = true; startBoot() } }
        } else setContentView(web)
        @Suppress("DEPRECATION")
        web.systemUiVisibility = View.SYSTEM_UI_FLAG_FULLSCREEN or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY or
            View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
        web.loadUrl("file:///android_asset/launcher.html")
    }

    private fun act(what: String) = web.evaluateJavascript("act('$what')", null)
    override fun dispatchKeyEvent(e: KeyEvent): Boolean {
        val what = when (e.keyCode) {
            KeyEvent.KEYCODE_DPAD_UP -> "up"; KeyEvent.KEYCODE_DPAD_DOWN -> "down"; KeyEvent.KEYCODE_DPAD_LEFT -> "left"; KeyEvent.KEYCODE_DPAD_RIGHT -> "right"
            KeyEvent.KEYCODE_BUTTON_A, KeyEvent.KEYCODE_ENTER, KeyEvent.KEYCODE_DPAD_CENTER, KeyEvent.KEYCODE_BUTTON_START -> "ok"
            KeyEvent.KEYCODE_BUTTON_B, KeyEvent.KEYCODE_BACK -> "back"
            else -> return super.dispatchKeyEvent(e)
        }
        if (e.action == KeyEvent.ACTION_DOWN && e.repeatCount == 0) act(what)
        return true
    }
    // The D-pad of many pads arrives as a hat axis, and the left stick as X/Y: one step per push.
    private var hx = 0; private var hy = 0
    override fun dispatchGenericMotionEvent(e: MotionEvent): Boolean {
        if (e.source and InputDevice.SOURCE_JOYSTICK == InputDevice.SOURCE_JOYSTICK && e.action == MotionEvent.ACTION_MOVE) {
            fun dir(a: Float, b: Float) = when { a < -0.6f || b < -0.6f -> -1; a > 0.6f || b > 0.6f -> 1; else -> 0 }
            val x = dir(e.getAxisValue(MotionEvent.AXIS_HAT_X), e.getAxisValue(MotionEvent.AXIS_X)); val y = dir(e.getAxisValue(MotionEvent.AXIS_HAT_Y), e.getAxisValue(MotionEvent.AXIS_Y))
            if (x != hx) { hx = x; if (x < 0) act("left"); if (x > 0) act("right") }
            if (y != hy) { hy = y; if (y < 0) act("up"); if (y > 0) act("down") }
            return true
        }
        return super.dispatchGenericMotionEvent(e)
    }
    // THE GAME'S OWN TITLE MUSIC (his word 2026-12-22: "each lunncher get there own music menu"): files/launcher/music.wav in the app's
    // folder, recorded from what our PC port's sound chip put out on HIS disc's title screen (pc-menu-sounds.ps1, tools-py\\wavcut.py);
    // not in the app. Looped; stops when the launcher leaves the screen (the game has its own sound). A test's "--ez mute true" plays it
    // at volume 0 (tests are silent, his rule), which still shows in the system's player list. No file = no music.
    private var music: android.media.MediaPlayer? = null
    override fun onResume() { super.onResume(); if (!bootFile.isFile || bootDone) startMusic() }
    private fun startMusic() {
        val f = File(Settings.dir(this), "launcher/music.wav"); if (!f.isFile || music != null) { music?.start(); return }
        try {
            music = android.media.MediaPlayer().apply {
                setDataSource(f.path); isLooping = true
                val v = if (intent.getBooleanExtra("mute", false)) 0f else 0.7f   // 0.7: OUR choice, under the menu sounds (1.0)
                setVolume(v, v); prepare(); start()
            }
        } catch (e: Exception) { android.util.Log.w("OASiS", "launcher music: " + e); music = null }
    }
    override fun onPause() { super.onPause(); try { music?.pause() } catch (e: Exception) {} }
    override fun onDestroy() { super.onDestroy(); pool?.release(); pool = null; try { music?.release() } catch (e: Exception) {}; music = null; try { bootPlayer?.release() } catch (e: Exception) {}; bootPlayer = null }
}
