package com.oasis.deadlocked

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
 * DEADLOCKED'S PRE-LAUNCHER, GAME SKIN (2026-12-22, after ps2-android\mockups\deadlocked-prelauncher-mock-v2.html; made as FFX's TitleActivity):
 * the game's boot screens, then a launcher in the game's own menu style over its stadium. What opens first. The page is assets/launcher.html
 * (ours); its pictures, menu sounds and music come from HIS disc and are NOT in the app: files/launcher/ in the app's folder.
 * SKIN: setting "skin" 0 = this, 1 = OMEGA = LauncherActivity, the launcher of build 15 with everything it had. Either switches to the other.
 */
class TitleActivity : Activity() {
    private lateinit var web: WebView
    // THE GAME'S OWN MENU SOUNDS: files/launcher/move.wav, ok.wav, back.wav in the app's
    // folder, cut from the sound our PC port's sound chip put out on HIS disc's title menu. Not in the app. Missing file = that sound is silent
    // here and the page falls back to its stand-in tone.
    private var pool: android.media.SoundPool? = null
    private val sounds = HashMap<String, Int>()

    /** What the page may ask the app. Settings keys are Settings.kt's own. */
    inner class Bridge {
        /** One picture of the launcher (files/launcher/frame_N.jpg, made from his disc) as a data: address the page can show. Tried first and
         *  showed broken pictures: a file:// address (build 3) and an intercepted https address (build 4; with no INTERNET permission the
         *  WebView blocks such loads before the app can answer them). */
        @JavascriptInterface fun frame(n: String): String {
            val f = File(Settings.dir(this@TitleActivity), "launcher/frame_" + n.filter { it.isDigit() } + ".jpg")
            return if (f.isFile) "data:image/jpeg;base64," + android.util.Base64.encodeToString(f.readBytes(), android.util.Base64.NO_WRAP) else ""
        }
        @JavascriptInterface fun get(key: String): Int = Settings.get(this@TitleActivity, key)
        @JavascriptInterface fun set(key: String, value: Int) { Settings.set(this@TitleActivity, key, value) }
        private fun row(key: String) = (Settings.video + Settings.sound + Settings.saves + Settings.cheats).firstOrNull { it.key == key }
        @JavascriptInterface fun title(key: String): String = row(key)?.title ?: key
        @JavascriptInterface fun choices(key: String): String = row(key)?.choices?.joinToString("|") ?: "\u2014"
        /** Plays one of the game's own menu sounds; false when its file is not there. */
        @JavascriptInterface fun snd(name: String): Boolean { val id = sounds[name] ?: return false; pool?.play(id, 1f, 1f, 1, 0, 1f); return true }
        /** True when the animated boot is on the phone (files/launcher/boot.mp4): the page then shows no stills. */
        @JavascriptInterface fun bootVideo(): Boolean = bootFile.isFile
        /** The page left the boot (a press): the film stops and its layer goes. */
        @JavascriptInterface fun bootEnd() = runOnUiThread { try { bootPlayer?.release() } catch (e: Exception) {}; bootPlayer = null; bootSurface?.visibility = View.GONE }
        @JavascriptInterface fun classic() = runOnUiThread { startActivity(Intent(this@TitleActivity, LauncherActivity::class.java)); finish() }
        @JavascriptInterface fun info(what: String): String = when (what) {
            "heat" -> Heat.text(web.context)
            "quick" -> Settings.quickSaves(this@TitleActivity).firstOrNull()?.let { java.text.SimpleDateFormat("d MMM HH:mm", java.util.Locale.US).format(java.util.Date(it.lastModified())) } ?: "none yet (it starts at the title)"
            "card" -> Settings.card(this@TitleActivity).let { if (it.exists() && it.length() > 0) "here (" + it.length() / 1024 + " KB)" else "made by the game at its first save" }
            "copies" -> (File(Settings.dir(this@TitleActivity), "card-backups").list()?.size ?: 0).toString() + " kept (newest 5)"
            "disc" -> Settings.disc(this@TitleActivity).let { if (it.exists()) it.name + " \u00b7 " + it.length() / 1048576 + " MB" else "NOT FOUND: put your own Deadlocked .iso in this app's folder" }
            "version" -> "build 32"
            else -> ""
        }
        /** "continue" = from the newest auto-save if there is one; "title" = the game's own title menu. */
        @JavascriptInterface fun play(mode: String) = runOnUiThread {
            if (!Settings.disc(this@TitleActivity).exists()) return@runOnUiThread
            startActivity(Intent(this@TitleActivity, GameActivity::class.java).putExtra("continue", mode == "continue" && Settings.quickSaves(this@TitleActivity).isNotEmpty()))
        }
    }

    // THE ANIMATED BOOT (his word 2026-12-23: "the game pre lunahcer boot stuff start to early i can he[a]r ... the menu ... even before it shows
    // up and the press start menu isnt aminted"): files/launcher/boot.mp4 in the app's folder = HIS game's own boot, recorded on this phone
    // from his disc (boot-rec.sh) with the sound of the same run in the same file (boot-make.py), so sound and picture cannot drift and
    // nothing is heard before it is seen. Not in the app. It plays on a layer under the page, which is see-through until a press; it holds
    // its last picture (the game's press-start screen). No file = the stills and music.wav as before.
    private val bootFile get() = File(Settings.dir(this), "launcher/boot.mp4")
    private var bootPlayer: android.media.MediaPlayer? = null
    private var bootSurface: android.view.SurfaceView? = null
    private var pageReady = false; private var surfReady = false; private var bootStarted = false
    private fun startBoot() {
        if (bootStarted || !pageReady || !surfReady) return
        bootStarted = true
        try {
            bootPlayer = android.media.MediaPlayer().apply {
                setDataSource(bootFile.path); setDisplay(bootSurface!!.holder)
                val v = if (intent.getBooleanExtra("mute", false) || Settings.get(this@TitleActivity, "navmusic") == 1) 0f else 1f   // the game's own mix
                // when the film ends it goes back to loop_ms (files/launcher/boot.txt, written by boot-make.py: a moment inside the
                // press-start screen), so that screen keeps moving for as long as he looks at it
                val loop = try { File(Settings.dir(this@TitleActivity), "launcher/boot.txt").readLines().first { it.startsWith("loop_ms=") }.substring(8).trim().toLong() } catch (e: Exception) { -1L }
                setOnSeekCompleteListener { it.start() }
                setOnCompletionListener { if (loop >= 0) it.seekTo(loop, android.media.MediaPlayer.SEEK_CLOSEST) }
                setVolume(v, v); prepare(); start()
            }
        } catch (e: Exception) { android.util.Log.w("OASiS", "boot film: " + e); bootPlayer = null; web.evaluateJavascript("endBoot&&endBoot()", null) }
    }

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Settings.get(this, "skin") == 1) { startActivity(Intent(this, LauncherActivity::class.java)); finish(); return }
        window.attributes = window.attributes.apply { layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS }
        pool = android.media.SoundPool.Builder().setMaxStreams(3).build()
        for (n in listOf("move", "ok", "back")) File(Settings.dir(this), "launcher/$n.wav").let { if (it.isFile) sounds[n] = pool!!.load(it.path, 1) }
        web = WebView(this)
        web.setBackgroundColor(0xFF000000.toInt())
        web.settings.javaScriptEnabled = true                 // our own page only
        web.settings.allowFileAccess = true                   // the pictures in the app's own folder
        @Suppress("DEPRECATION") run { web.settings.allowFileAccessFromFileURLs = true }
        web.settings.mediaPlaybackRequiresUserGesture = false // the page's menu tones
        web.addJavascriptInterface(Bridge(), "Android")
        // the page's console lines into the log (tag OASiSPAGE): how the cause of the film ending by itself was found (2026-12-23)
        web.webChromeClient = object : android.webkit.WebChromeClient() { override fun onConsoleMessage(m: android.webkit.ConsoleMessage): Boolean { android.util.Log.i("OASiSPAGE", m.message() + " @" + m.lineNumber()); return true } }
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

    private fun act(what: String) { if (::web.isInitialized) web.evaluateJavascript("act('$what')", null) }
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
    override fun onResume() {
        super.onResume()
        if (bootFile.isFile) return   // the boot film carries the game's own sound
        val f = File(Settings.dir(this), "launcher/music.wav"); if (!f.isFile || music != null) { music?.start(); return }
        try {
            music = android.media.MediaPlayer().apply {
                setDataSource(f.path); isLooping = false   // Deadlocked: its piece plays over the logos and title only; our PC port's main menu is silent (measured 2026-12-22: no sound from 29 s on)
                val v = if (intent.getBooleanExtra("mute", false)) 0f else 0.7f   // 0.7: OUR choice, under the menu sounds (1.0)
                setVolume(v, v); prepare(); start()
            }
        } catch (e: Exception) { android.util.Log.w("OASiS", "launcher music: " + e); music = null }
    }
    override fun onPause() { super.onPause(); try { music?.pause() } catch (e: Exception) {} }
    override fun onDestroy() { super.onDestroy(); pool?.release(); pool = null; try { music?.release() } catch (e: Exception) {}; music = null; try { bootPlayer?.release() } catch (e: Exception) {}; bootPlayer = null }
}
