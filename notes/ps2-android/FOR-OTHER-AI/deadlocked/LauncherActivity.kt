package com.oasis.deadlocked

import android.app.Activity
import android.content.Intent
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorFilter
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PixelFormat
import android.graphics.RadialGradient
import android.graphics.Shader
import android.graphics.Typeface
import android.graphics.drawable.Drawable
import android.os.Bundle
import android.text.TextUtils
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/**
 * RATCHET: DEADLOCKED's own pre-launcher (his word 2026-12-22: "make our own launcher for each port we make", never FFX's).
 * Built to ps2-android\mockups\deadlocked-prelauncher-mock-v1.html, which he saw before "build deadlock".
 * THE SAME OUTER SHAPE AS EVERY PORT'S LAUNCHER (continuity): a bar on top with the help text, a rail of pages on the left, the page
 * on the right. What is Deadlocked's own: the DreadZone broadcast look.
 * COLOURS: the Deadlocked palette on record in ratchet\GLOWUP-UI.md 3e (sampled from his Catacrom reference picture): frame edge
 * #F08A3C, warm glass #4A261E -> #261816, cool glass #30373E -> #1C2127, gold #FBE0A6 / #F2C06A, red #D0342C, cyan #69BCE5,
 * hazard stripes #D8AC69. Frames as recorded there: all four corners cut, gradient glass, bright edge line, inner hairline.
 * OURS, NOT THE GAME'S (stand-ins, to be replaced by the game's own from his disc): the font (Android's condensed bold; the mock-up
 * used Bahnschrift), the menu tones (res/raw, plain tones made by us), no emblem yet (the game's helmet emblem is not read yet).
 * Sizes in dp are the mock-up's proportions on his 2340x1080 screen. Controller first: D-pad moves, A changes or opens, B goes back.
 */
class LauncherActivity : Activity() {
    private val edge = Color.rgb(0xF0, 0x8A, 0x3C); private val gold = Color.rgb(0xFB, 0xE0, 0xA6); private val gold2 = Color.rgb(0xF2, 0xC0, 0x6A)
    private val red = Color.rgb(0xD0, 0x34, 0x2C); private val cyan = Color.rgb(0x69, 0xBC, 0xE5); private val hazard = Color.rgb(0xD8, 0xAC, 0x69)
    private val dim = Color.rgb(0x8D, 0x83, 0x78)   // the mock-up's grey for what is not available
    private val warm = intArrayOf(Color.rgb(0x4A, 0x26, 0x1E), Color.rgb(0x26, 0x18, 0x16)); private val cool = intArrayOf(Color.rgb(0x30, 0x37, 0x3E), Color.rgb(0x1C, 0x21, 0x27))
    private lateinit var help: TextView
    private lateinit var page: LinearLayout
    private val tabs = ArrayList<TextView>()
    private var current = 0
    private val names = listOf("PLAY", "VIDEO", "SOUND", "SAVES", "MODS", "CHEATS", "CONTROLS", "ABOUT")
    private val pool = android.media.SoundPool.Builder().setMaxStreams(3).build()
    private val snd = HashMap<String, Int>()
    private var quiet = true  // no blips while a page is being built or focus is placed by the app itself
    private fun play(name: String) { if (!quiet && Settings.get(this, "navsound") == 0) snd[name]?.let { pool.play(it, 1f, 1f, 1, 0, 1f) } }
    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()
    private val face: Typeface = Typeface.create("sans-serif-condensed", Typeface.BOLD)

    /** A shape with cut corners. `cuts`: which of the four corners (top-left, top-right, bottom-right, bottom-left) are cut. */
    private fun cutPath(l: Float, t: Float, r: Float, b: Float, c: Float, cuts: BooleanArray = booleanArrayOf(true, true, true, true)) = Path().apply {
        moveTo(l + if (cuts[0]) c else 0f, t); lineTo(r - if (cuts[1]) c else 0f, t); if (cuts[1]) lineTo(r, t + c)
        lineTo(r, b - if (cuts[2]) c else 0f); if (cuts[2]) lineTo(r - c, b)
        lineTo(l + if (cuts[3]) c else 0f, b); if (cuts[3]) lineTo(l, b - c)
        lineTo(l, t + if (cuts[0]) c else 0f); close()
    }

    /** The DreadZone frame: orange edge, glass that darkens downward, a faint gold hairline inside (GLOWUP-UI 3e). */
    private inner class Frame(private val glass: IntArray) : Drawable() {
        private val p = Paint(Paint.ANTI_ALIAS_FLAG)
        override fun draw(c: Canvas) {
            val w = bounds.width().toFloat(); val h = bounds.height().toFloat(); val k = dp(1).toFloat()
            p.shader = null; p.style = Paint.Style.FILL; p.color = edge
            c.drawPath(cutPath(0f, 0f, w, h, 7 * k), p)
            p.shader = LinearGradient(0f, 0f, 0f, h, glass[0], glass[1], Shader.TileMode.CLAMP)
            c.drawPath(cutPath(k, k, w - k, h - k, 6.5f * k), p)
            p.shader = null; p.style = Paint.Style.STROKE; p.strokeWidth = k / 2; p.color = Color.argb(46, 0xFB, 0xE0, 0xA6)   // 0.18 of gold, the mock-up's hairline
            c.drawPath(cutPath(3.5f * k, 3.5f * k, w - 3.5f * k, h - 3.5f * k, 5 * k), p)
        }
        override fun setAlpha(a: Int) {}
        override fun setColorFilter(f: ColorFilter?) {}
        @Deprecated("needed by Drawable") override fun getOpacity() = PixelFormat.TRANSLUCENT
    }

    /** A row or a tab: dark, or lit red when the cursor is on it (rows get the gold bar on the left). Two opposite corners cut. */
    private inner class Plate(private val lit: Boolean, private val row: Boolean) : Drawable() {
        private val p = Paint(Paint.ANTI_ALIAS_FLAG)
        override fun draw(c: Canvas) {
            val w = bounds.width().toFloat(); val h = bounds.height().toFloat(); val k = dp(1).toFloat()
            val shape = cutPath(0f, 0f, w, h, 5 * k, if (row) booleanArrayOf(false, true, false, true) else booleanArrayOf(true, false, true, false))
            p.style = Paint.Style.FILL
            if (lit) p.shader = LinearGradient(0f, 0f, w, 0f, if (row) Color.argb(217, 0xD0, 0x34, 0x2C) else red, if (row) Color.argb(38, 0xD0, 0x34, 0x2C) else Color.rgb(0x7D, 0x1D, 0x18), Shader.TileMode.CLAMP)
            else { p.shader = null; p.color = if (row) Color.argb(72, 0, 0, 0) else Color.TRANSPARENT }
            c.drawPath(shape, p); p.shader = null
            if (lit && row) { p.color = gold; c.drawRect(0f, 0f, 2 * k, h - 5 * k, p) }
            if (lit && !row) { p.style = Paint.Style.STROKE; p.strokeWidth = k; p.color = edge; c.drawPath(shape, p) }
        }
        override fun setAlpha(a: Int) {}
        override fun setColorFilter(f: ColorFilter?) {}
        @Deprecated("needed by Drawable") override fun getOpacity() = PixelFormat.TRANSLUCENT
    }

    /** Behind everything: near-black warming toward the top right, with the red shard lines kept dim (GLOWUP-UI 3). */
    private inner class Backdrop : Drawable() {
        private val p = Paint(Paint.ANTI_ALIAS_FLAG)
        override fun draw(c: Canvas) {
            val w = bounds.width().toFloat(); val h = bounds.height().toFloat()
            p.style = Paint.Style.FILL
            p.shader = RadialGradient(w * 0.7f, 0f, w * 0.9f, intArrayOf(Color.rgb(0x3A, 0x1C, 0x14), Color.rgb(0x17, 0x0E, 0x0C), Color.rgb(0x08, 0x06, 0x05)), floatArrayOf(0f, 0.55f, 1f), Shader.TileMode.CLAMP)
            c.drawRect(0f, 0f, w, h, p); p.shader = null
            p.color = Color.argb(41, 0xD0, 0x34, 0x2C); p.strokeWidth = dp(3).toFloat()   // 0.16, the mock-up's shard lines
            c.drawLine(w * 0.30f, h, w * 0.46f, 0f, p); c.drawLine(w * 0.55f, h, w * 0.71f, 0f, p)
            c.drawLine(w * 0.12f, 0f, w * 0.30f, h, p); c.drawLine(w * 0.74f, 0f, w * 0.92f, h, p)
        }
        override fun setAlpha(a: Int) {}
        override fun setColorFilter(f: ColorFilter?) {}
        @Deprecated("needed by Drawable") override fun getOpacity() = PixelFormat.OPAQUE
    }

    /** The hazard stripes at the left of the broadcast bar. */
    private inner class Stripes : Drawable() {
        private val p = Paint(Paint.ANTI_ALIAS_FLAG)
        override fun draw(c: Canvas) {
            val w = bounds.width().toFloat(); val h = bounds.height().toFloat(); val s = dp(6).toFloat()
            c.save(); c.clipRect(0f, 0f, w, h); p.color = Color.rgb(0x1A, 0x13, 0x10); c.drawRect(0f, 0f, w, h, p)
            p.color = hazard; p.strokeWidth = s * 0.7f
            var x = -h; while (x < w + h) { c.drawLine(x, h, x + h, 0f, p); x += s * 2 }
            c.restore()
        }
        override fun setAlpha(a: Int) {}
        override fun setColorFilter(f: ColorFilter?) {}
        @Deprecated("needed by Drawable") override fun getOpacity() = PixelFormat.OPAQUE
    }

    private fun text(s: String, size: Float, color: Int, spacing: Float = 0.06f) = TextView(this).apply {
        text = s; textSize = size; setTextColor(color); typeface = face; letterSpacing = spacing; setShadowLayer(2f, 1f, 1f, Color.BLACK)
    }

    /** One selectable row; `say` goes to the bar on top while the cursor is on it. */
    private fun line(title: String, value: String, say: String, enabled: Boolean = true, act: (TextView) -> Unit = {}): LinearLayout {
        val t = text(title, 15f, if (enabled) gold else dim); val v = text(value, 15f, if (enabled) gold2 else dim)
        return LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(12), dp(6), dp(14), dp(6)); background = Plate(false, true)
            isFocusable = true; isFocusableInTouchMode = false; isClickable = true; defaultFocusHighlightEnabled = false
            nextFocusLeftId = tabs[current].id
            addView(t, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)); addView(v)
            setOnFocusChangeListener { _, has ->
                background = Plate(has, true)
                if (enabled) { t.setTextColor(if (has) Color.WHITE else gold); v.setTextColor(if (has) Color.WHITE else gold2) }
                if (has) { help.text = say; play("move") }
            }
            setOnClickListener { help.text = say; play(if (enabled) "ok" else "no"); if (enabled) act(v) }
            layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply { bottomMargin = dp(4) }
        }
    }

    private fun rows(list: List<Row>) = list.forEach { r ->
        if (r.later != null) page.addView(line(r.title, r.later, r.help, false))
        else page.addView(line(r.title, "◀ " + r.choices[Settings.get(this, r.key)] + " ▶", r.help + (if (r.restart) "  Used from the next start." else "")) { v ->
            val next = (Settings.get(this, r.key) + 1) % r.choices.size
            Settings.set(this, r.key, next); v.text = "◀ " + r.choices[next] + " ▶"
            if (r.key == "skin" && next == 0) { startActivity(Intent(this, TitleActivity::class.java)); finish() }   // back to the game-style launcher
        })
    }

    /** A section heading: hazard-coloured letters and a line that fades to the right. */
    private fun head(s: String) = page.addView(LinearLayout(this).apply {
        orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL; setPadding(dp(2), dp(2), 0, dp(6))
        addView(text(s, 11f, hazard, 0.24f))
        addView(View(this@LauncherActivity).apply { background = android.graphics.drawable.GradientDrawable(android.graphics.drawable.GradientDrawable.Orientation.LEFT_RIGHT, intArrayOf(edge, Color.TRANSPARENT)) },
            LinearLayout.LayoutParams(0, dp(1), 1f).apply { leftMargin = dp(8) })
    })
    private fun sub(s: String, color: Int = dim) = page.addView(text(s, 11f, color, 0.05f).apply { setPadding(dp(12), 0, dp(8), dp(8)) })

    private fun play(resume: Boolean = false) {
        // (the card backup and the tidy-up are made by the game screen itself at every start: GameActivity)
        startActivity(Intent(this, GameActivity::class.java).putExtra("continue", resume))
    }

    private fun show(i: Int) {
        current = i
        tabs.forEachIndexed { n, t -> t.background = Plate(n == i, false); t.setTextColor(if (n == i) Color.WHITE else gold2); t.text = (if (n == i) "▶ " else "") + names[n] }
        page.removeAllViews()
        val disc = Settings.disc(this); val card = Settings.card(this)
        when (names[i]) {
            "PLAY" -> {
                head("TONIGHT ON DREADZONE")
                page.addView(line("ENTER THE ARENA", "PLAY ▶", "Starts the game on its own title screen.", disc.exists()) { play() }.also { it.post { it.requestFocus() } })
                if (!disc.exists()) sub("No disc image yet: put your own Deadlocked .iso in this app's folder (see ABOUT).", gold2)
                // CONTINUE: the newest quick save, by its date. The place, health and bolts of the mock-up's example are NOT shown yet:
                // where Deadlocked keeps them in a save has not been read from the game, and nothing here is guessed.
                val q = Settings.quickSaves(this)
                page.addView(line("CONTINUE", if (q.isEmpty()) "NO SAVE YET" else android.text.format.DateFormat.format("MMM d  HH:mm", q[0].lastModified()).toString() + " ▶",
                    "Carries on from the exact moment of your newest quick save or auto-save.", disc.exists() && q.isNotEmpty()) { play(true) })
                head("THIS START")
                val s = { k: String, l: List<Row> -> l.first { it.key == k }.choices[Settings.get(this, k)] }
                sub(listOf("DRAWING " + s("scale", Settings.video), s("look", Settings.video), "EDGES " + s("edges", Settings.video), "SOUND " + s("sound", Settings.sound)).joinToString("  ·  "), gold2)
            }
            "VIDEO" -> { head("VIDEO"); rows(Settings.video) }
            "SOUND" -> { head("SOUND"); rows(Settings.sound) }
            "SAVES" -> {
                head("SAVES"); rows(Settings.saves)
                val q = Settings.quickSaves(this)
                page.addView(line("Quick saves", q.size.toString() + " KEPT", "Saves of the exact moment (auto-saves too). CONTINUE on the PLAY page loads the newest. " + (q.sumOf { it.length() } / 1048576) + " MB used.", false))
                val backups = java.io.File(Settings.dir(this), "card-backups").listFiles()?.size ?: 0
                page.addView(line("Memory card", if (card.exists()) (card.length() / 1024).toString() + " KB" else "NEW", "This app's own memory card. Your other apps' saves and your PC's card are never touched.", false))
                page.addView(line("Card backups", backups.toString() + " KEPT", "A copy of the card is made before every start. The newest five are kept.", false))
                head("GO TO A PLANET")
                page.addView(line("Planets come from your own save", "LATER", "Starting on a chosen planet, as the PC version's scene select does.  (later)", false))
            }
            "MODS" -> {
                // THE MODS FOLDER: the port lays every file in <game folder>\mods over the disc's file of the same name at start
                // (runtime disc.cpp mount_overlay). A mod switched off here is moved to mods-off beside it.
                head("MODS")
                val on = java.io.File(Settings.dir(this), "game/mods").apply { mkdirs() }; val off = java.io.File(Settings.dir(this), "game/mods-off").apply { mkdirs() }
                val all = (on.walkTopDown().filter { it.isFile }.map { it to true } + off.walkTopDown().filter { it.isFile }.map { it to false }).sortedBy { it.first.name }.toList()
                if (all.isEmpty()) page.addView(line("Mods folder", "0 FOUND", "Put a mod's files in: " + on.path + "   Each file replaces the disc's file of the same name.", false))
                all.forEach { (f, isOn) ->
                    val rel = f.relativeTo(if (isOn) on else off).path
                    page.addView(line(rel, if (isOn) "◀ ON ▶" else "◀ OFF ▶", "Replaces the disc's " + rel + " from the next start. " + (f.length() / 1024) + " KB.") {
                        val to = java.io.File(if (isOn) off else on, rel); to.parentFile?.mkdirs(); f.renameTo(to); show(current)
                        page.post { (0 until page.childCount).map { page.getChildAt(it) }.firstOrNull { it.isFocusable }?.requestFocus() }
                    })
                }
                page.addView(line("Skins, weapons, arenas", "LATER", "Built-in mods come after the plain game is proven on this phone.  (later)", false))
            }
            "CHEATS" -> { head("CHEATS"); sub("Only cheats already found in the game and written down for Deadlocked. Off by default."); rows(Settings.cheats) }
            "CONTROLS" -> {
                head("CONTROLS")
                listOf("A" to "✕", "B" to "○", "X" to "□", "Y" to "△", "LB / RB" to "L1 / R1", "LT / RT" to "L2 / R2", "View / Menu" to "Select / Start",
                    "View + right stick press" to "QUICK SAVE").forEach { (a, b) -> page.addView(line(a, b, "The controller's buttons by position, as on a PS2 pad. Changing them comes later.", false)) }
            }
            "ABOUT" -> {
                head("ABOUT")
                sub("Your own port, built from your own disc. Nothing of the game is inside the app.")
                page.addView(line("Disc image", if (disc.exists()) disc.name else "NOT FOUND", "Your own disc image. Folder: " + Settings.dir(this).path, false))
                page.addView(line("Memory card", card.name, "Folder: " + Settings.dir(this).path, false))
                page.addView(line("Game log", "quick/logs", "If the game stops, its log is in quick/logs beside the disc image.", false))
                page.addView(line("Version", "0.1 · FIRST NATIVE BUILD", "Ratchet: Deadlocked running as a native program on this phone, no emulator.", false))
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.attributes = window.attributes.apply { layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS }
        val root = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; background = Backdrop(); setPadding(dp(8), dp(8), dp(8), dp(8)) }
        // THE BROADCAST BAR: stripes, the game's name, the help text, the LIVE tag. A FIXED height (FFX's launcher taught this: a bar
        // that grows with its text pushes the windows under it off the screen); the help text takes two lines at most.
        val top = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL; background = Frame(warm); setPadding(dp(14), 0, dp(14), 0) }
        top.addView(View(this).apply { background = Stripes() }, LinearLayout.LayoutParams(dp(58), dp(18)).apply { rightMargin = dp(12) })
        top.addView(text("RATCHET: DEADLOCKED", 19f, gold, 0.14f).apply { maxLines = 1 }, LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply { rightMargin = dp(14) })
        help = text("", 11f, cyan, 0.03f).apply { maxLines = 2; ellipsize = TextUtils.TruncateAt.END }
        top.addView(help, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f).apply { rightMargin = dp(12) })
        top.addView(text("DREADZONE · LIVE", 10f, Color.WHITE, 0.2f).apply { setBackgroundColor(red); setPadding(dp(8), dp(3), dp(8), dp(3)); maxLines = 1 })
        root.addView(top, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(46)).apply { bottomMargin = dp(8) })

        val body = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        val rail = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; background = Frame(cool); setPadding(dp(10), dp(12), dp(10), dp(12)) }
        names.forEachIndexed { i, n ->
            val t = text(n, 16f, gold2, 0.12f).apply {
                id = View.generateViewId(); setPadding(dp(10), dp(5), dp(10), dp(5)); isFocusable = true; isClickable = true; defaultFocusHighlightEnabled = false; maxLines = 1
                setOnFocusChangeListener { _, has -> if (has) { help.text = "Choose a page."; play("move"); if (current != i) show(i) } }
                setOnClickListener { play("ok"); show(i) }
            }
            rail.addView(t, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply { bottomMargin = dp(2) })
            tabs.add(t)
        }
        body.addView(rail, LinearLayout.LayoutParams(dp(170), ViewGroup.LayoutParams.MATCH_PARENT).apply { rightMargin = dp(10) })
        page = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(dp(16), dp(14), dp(16), dp(12)) }
        body.addView(ScrollView(this).apply { addView(page); isFillViewport = true; background = Frame(warm) }, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1f))
        root.addView(body, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        // THE FRAMES REACH THE SCREEN'S EDGES, as the FFX launcher's do (continuity: the same outer shape in every port); what is INSIDE
        // them stays clear of the camera hole by the phone's own measurement of it (safe insets), added to the inner padding.
        root.setOnApplyWindowInsetsListener { _, insets ->
            val c = insets.displayCutout; val l = c?.safeInsetLeft ?: 0; val r = c?.safeInsetRight ?: 0
            top.setPadding(dp(14) + l, 0, dp(14) + r, 0)
            rail.setPadding(dp(10) + l, dp(12), dp(10), dp(12)); rail.layoutParams = (rail.layoutParams as LinearLayout.LayoutParams).apply { width = dp(170) + l }
            page.setPadding(dp(16), dp(14), dp(16) + r, dp(12)); insets
        }
        setContentView(root)
        @Suppress("DEPRECATION")
        root.systemUiVisibility = View.SYSTEM_UI_FLAG_FULLSCREEN or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY or
            View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
        // Menu tones: OURS (res/raw, plain tones), stand-ins until Deadlocked's own menu sounds are read from his disc on the phone.
        listOf("move" to R.raw.nav_move, "ok" to R.raw.nav_ok, "back" to R.raw.nav_back, "no" to R.raw.nav_no).forEach { (n, id) -> snd[n] = pool.load(this, id, 1) }
        show(0)
        root.postDelayed({ quiet = false }, 400)
    }

    override fun onResume() { super.onResume(); show(current) }

    @Deprecated("B: back to PLAY, then out")
    override fun onBackPressed() { play("back"); if (current != 0) show(0) else super.onBackPressed() }
}
