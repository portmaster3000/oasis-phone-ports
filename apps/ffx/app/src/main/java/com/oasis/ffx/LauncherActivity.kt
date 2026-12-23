package com.oasis.ffx

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/**
 * What opens first: the screen before the game starts, for everything that only changes at a start (video, sound, card, mods,
 * cheats), then PLAY. His words: only "FINAL FANTASY X" on it, in the game's own menu style, as if the game's makers had shipped
 * it for Android. So: the game's deep blue, pale-edged windows, a HELP bar on top that explains the row the cursor is on (the game's
 * own menus do that), a serif title. Controller first (D-pad moves, A changes or opens, B goes back to PLAY); touch works too.
 */
class LauncherActivity : Activity() {
    private val pale = Color.WHITE; private val dim = Color.rgb(0x90, 0x90, 0x98); private val gold = Color.rgb(0x60, 0xE8, 0xE8)  // white text, grey for unavailable, FF7's cyan for values
    private lateinit var help: TextView
    private lateinit var page: LinearLayout
    private lateinit var scroll: ScrollView
    private val tabs = ArrayList<TextView>()
    private val tabHands = ArrayList<android.widget.ImageView>()
    private var current = 0
    // Our own menu sounds (res/raw, made from plain tones by us; nothing from any game): move, confirm, back, not available.
    private val pool = android.media.SoundPool.Builder().setMaxStreams(3).build()
    private val snd = HashMap<String, Int>()
    // The menu song: his own FF7's title music (files\music\menu.ogg, the Ogg stream out of HIS copy's pre.akb; never inside this app).
    private var song: android.media.MediaPlayer? = null
    private fun music() {
        val f = java.io.File(Settings.dir(this), "music/menu.ogg")
        val want = f.exists() && Settings.get(this, "navmusic") == 0
        if (want && song == null) song = try { android.media.MediaPlayer().apply { setDataSource(f.path); isLooping = true; setVolume(0.6f, 0.6f); prepare(); start() } } catch (e: Exception) { null }
        if (!want) { song?.release(); song = null }
    }
    private var quiet = true  // no blips while a page is being built or focus is placed by the app itself
    private fun play(name: String) { if (!quiet && Settings.get(this, "navsound") == 0) snd[name]?.let { pool.play(it, 1f, 1f, 1, 0, 1f) } }
    private val names = listOf("PLAY", "VIDEO", "SOUND", "SAVES", "MODS", "CHEATS", "CONTROLS", "ABOUT")
    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()

    // FF7's menu window (his word 2026-12-22: "ff7 style launcher for ffx"): a blue box, lighter at the top left and nearly black at the
    // bottom right, inside a pale grey rim. Corner colours are FF7's default window colours AS I REMEMBER THEM (0,88,176 / 0,0,80 /
    // 0,0,128 / 0,0,32): NOT yet read from his copy; to be checked against his FF7's Config screen by picture.
    private fun window(selected: Boolean): android.graphics.drawable.Drawable {
        val fill = GradientDrawable(GradientDrawable.Orientation.TL_BR, intArrayOf(Color.rgb(0, 88, 176), Color.rgb(0, 0, 104), Color.rgb(0, 0, 32))).apply { cornerRadius = dp(5).toFloat() }
        val rim = GradientDrawable(GradientDrawable.Orientation.TOP_BOTTOM, intArrayOf(Color.rgb(0xE8, 0xE8, 0xE8), Color.rgb(0x80, 0x80, 0x88))).apply { cornerRadius = dp(7).toFloat(); setStroke(dp(1), Color.rgb(0x30, 0x30, 0x38)) }
        return android.graphics.drawable.LayerDrawable(arrayOf(rim, fill)).apply { val w = dp(3); setLayerInset(1, w, w, w, w) }
    }

    private fun text(s: String, size: Float, color: Int, face: Typeface = Typeface.create("sans-serif-condensed", Typeface.BOLD)) = Ff7Text(this).apply {
        text = s; textSize = size; setTextColor(color); typeface = face; setShadowLayer(3f, 2f, 2f, Color.BLACK)
    }

    /** One selectable line in the game's window style; `say` is shown in the HELP bar while the cursor is on it. */
    private fun line(title: String, value: String, say: String, enabled: Boolean = true, act: (TextView) -> Unit = {}): View {
        val v = text(value, 14f, if (enabled) gold else dim)
        return LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(6), dp(5), dp(14), dp(5))
            val hand = android.widget.ImageView(this@LauncherActivity).apply { Ff7.hand?.let { setImageBitmap(it) }; alpha = 0f; scaleType = android.widget.ImageView.ScaleType.FIT_CENTER }
            addView(hand, LinearLayout.LayoutParams(dp(34), dp(20)).apply { rightMargin = dp(8) })
            isFocusable = true; isFocusableInTouchMode = false; isClickable = true; defaultFocusHighlightEnabled = false
            nextFocusLeftId = tabs[current].id
            addView(text(title, 15f, if (enabled) pale else dim), LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f))
            addView(v)
            setOnFocusChangeListener { _, has -> hand.alpha = if (has) 1f else 0f; if (has) { help.text = say; play("move") } }
            setOnClickListener { help.text = say; play(if (enabled) "ok" else "no"); if (enabled) act(v) }
            layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply { bottomMargin = dp(5) }
        }
    }

    /** The game's own face sheet from the app's folder, made opaque: the PS2 writes "fully solid" as alpha 128, Android reads that as half see-through. */
    private fun faceSheet(): android.graphics.Bitmap? {
        val f = java.io.File(Settings.dir(this), "game/faces.png"); if (!f.exists()) return null
        val b = android.graphics.BitmapFactory.decodeFile(f.path)?.copy(android.graphics.Bitmap.Config.ARGB_8888, true) ?: return null
        if (b.width != 256 || b.height != 128) return null
        val px = IntArray(b.width * b.height); b.getPixels(px, 0, b.width, 0, 0, b.width, b.height)
        for (i in px.indices) { val a = px[i] ushr 24; px[i] = (minOf(255, a * 2) shl 24) or (px[i] and 0xFFFFFF) }
        b.setPixels(px, 0, b.width, 0, 0, b.width, b.height); return b
    }

    /**
     * The game's own FINAL FANTASY X logo (his word 2026-12-22, with the picture of it: the logo over Yuna's sending). It is cut out of
     * the game's title screen picture, game\\title.png in the app's folder on the phone: texture a0818dc28d950ab8, 512x512, written out
     * of his disc by the port itself on the phone (never inside the app). There the game draws that logo on dark blue, at x 22..222,
     * y 252..388 (read off the picture). 
     * Drawn with square pixels (200:136 = 1.47 wide). On a TV the PS2 spreads this 512-wide picture over 4:3, 7/6 wider; build 29 did
     * that and he called it stretched, and the logo in the picture he sent is 1.5 wide (225x150), so square pixels are the art's shape.
     * The logo after "Listen to my story" itself is a video on the disc, not a picture, so it cannot be taken from there.
     * No file, or not that picture = the plain lettering.
     */
    private fun logo() = cut(22, 252, 200, 136)

    /** A piece of the title picture with its edges faded (see logo()). The gold FINAL FANTASY X bar is at x 0..440, y 368..432 (read off the picture). */
    private fun cut(x0: Int, y0: Int, w: Int, h: Int): android.graphics.Bitmap? {
        val f = java.io.File(Settings.dir(this), "game/title.png"); if (!f.exists()) return null
        val t = try { android.graphics.BitmapFactory.decodeFile(f.path) } catch (e: Exception) { null } ?: return null
        if (t.width != 512 || t.height != 512) return null
        val px = IntArray(w * h); t.getPixels(px, 0, w, x0, y0, w, h)
        // THE GOLD BAR IS RE-ORDERED (his choice 2026-12-22, option D of the question put to him): the round X badge on the LEFT, the
        // words FINAL FANTASY to its right, nothing mirrored that has letters. In the picture the bar reads: plain bar x 0..104, the
        // words x 104..374, the badge x 374..440 (read off the picture). New order: badge, words, then the plain bar turned round so
        // its fading end points outward.
        if (y0 == 368 && w == 440) for (y in 0 until h) {
            val o = y * w; val row = px.copyOfRange(o, o + w)
            for (x in 0 until 66) px[o + x] = row[374 + x]
            for (x in 0 until 270) px[o + 66 + x] = row[104 + x]
            for (x in 0 until 104) px[o + 336 + x] = row[103 - x]
        }
        // The dark ground is taken away: how bright the ground is, is measured on the piece itself (the brightest of its four corners); a
        // pixel is solid once it is 40 levels brighter than that, and the edges fade over a few pixels (both our choice, checked by picture).
        val lum = { c: Int -> maxOf(c shr 16 and 255, c shr 8 and 255, c and 255) }
        val ground = maxOf(lum(px[0]), lum(px[w - 1]), lum(px[(h - 1) * w]), lum(px[h * w - 1]))
        val fade = minOf(12, h / 4)
        for (y in 0 until h) for (x in 0 until w) {
            val d = minOf(minOf(x, w - 1 - x), minOf(y, h - 1 - y))
            val key = ((lum(px[y * w + x]) - ground - 2) * 255 / 40).coerceIn(0, 255)
            px[y * w + x] = ((key * minOf(fade, d) / fade) shl 24) or (px[y * w + x] and 0xFFFFFF)
        }
        return android.graphics.Bitmap.createBitmap(px, w, h, android.graphics.Bitmap.Config.ARGB_8888)
    }

    /** Puts the party's faces into a row, after its title. The game's own sheet (game\\faces.png in the app's folder on the phone, written
     *  out of his disc by the port itself, never inside the app): 256x128, eight 64x64 faces, number n at column n % 4, row n / 4.
     *  The three who fight are bright, the rest dimmed. No sheet = no faces (the help line names the party). */
    private fun faces(row: LinearLayout, party: List<Int>) {
        val sheet = faceSheet() ?: return
        party.filter { it in 0..7 }.forEachIndexed { k, id ->
            val face = android.graphics.Bitmap.createBitmap(sheet, id % 4 * 64, id / 4 * 64, 64, 64)
            row.addView(android.widget.ImageView(this).apply { setImageBitmap(face); alpha = if (k < 3) 1f else 0.55f
                scaleType = android.widget.ImageView.ScaleType.FIT_CENTER }, 2 + k, LinearLayout.LayoutParams(dp(30), dp(30)).apply { rightMargin = dp(3) })
        }
    }

    private fun rows(list: List<Row>) = list.forEach { r ->
        if (r.later != null) page.addView(line(r.title, r.later, r.help + "  (" + r.later.lowercase() + ")", false))
        else page.addView(line(r.title, r.choices[Settings.get(this, r.key)] + "  ›", r.help + (if (r.restart) "  Used from the next start." else "")) { v ->
            val next = (Settings.get(this, r.key) + 1) % r.choices.size
            Settings.set(this, r.key, next); v.text = r.choices[next] + "  ›"; music()
            if (r.key == "skin" && next == 0) { startActivity(Intent(this, TitleActivity::class.java)); finish() }   // back to the game-style skin
        })
    }

    private fun head(s: String) = page.addView(text(s, 12f, dim).apply { setPadding(dp(4), dp(2), 0, dp(6)); letterSpacing = 0.15f })

    private fun play(resume: Boolean = false, scene: String? = null) {
        // (the card backup and the tidy-up are made by the game screen itself at every start: GameActivity)
        startActivity(Intent(this, GameActivity::class.java).putExtra("continue", resume).apply { if (scene != null) putExtra("scene", scene) })
    }

    private fun show(i: Int) {
        current = i
        tabs.forEachIndexed { n, t -> t.setTextColor(if (n == i) gold else pale) }
        page.removeAllViews()
        scroll.background = window(false); scroll.scrollTo(0, 0)
        val disc = Settings.disc(this); val card = Settings.card(this)
        when (names[i]) {
            "PLAY" -> {
                val logo = logo()
                // ONE header (his notes 2026-12-22: the logo beside the gold bar read as two stickers with box edges): the game's gold
                // FINAL FANTASY X bar across the whole window, and the logo over Yuna's sending as a faint mark behind the window's right
                // half. Both are cut from the game's title picture with its dark ground taken away, so no box shows.
                val bar = cut(0, 368, 440, 64)
                if (logo != null) scroll.background = android.graphics.drawable.LayerDrawable(arrayOf(window(false), android.graphics.drawable.BitmapDrawable(resources, logo).apply { alpha = 64 })).apply {
                    setLayerGravity(1, Gravity.END or Gravity.CENTER_VERTICAL); setLayerSize(1, dp(230) * logo.width / logo.height, dp(230)); setLayerInsetEnd(1, dp(16)) }   // (how faint and how big: our choice)
                if (bar != null) page.addView(android.widget.ImageView(this).apply { setImageBitmap(bar); scaleType = android.widget.ImageView.ScaleType.FIT_CENTER; adjustViewBounds = true },
                    LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply { leftMargin = dp(2); rightMargin = dp(8); bottomMargin = dp(8) })
                else page.addView(text("FINAL FANTASY X", 30f, pale, Typeface.SERIF).apply { letterSpacing = 0.12f; setPadding(dp(4), dp(6), 0, dp(2)) })
                // (with the logo up, "Your disc image is ready." is left out so the page fits the screen; the warning always shows)
                if (!disc.exists() || bar == null) page.addView(text(if (disc.exists()) "Your disc image is ready." else "No disc image yet: put your own FFX .iso in this app's folder (see ABOUT).", 13f, dim).apply { setPadding(dp(4), 0, 0, dp(12)) })
                page.addView(line("NEW GAME  /  LOAD", "PLAY  ›", "Starts the game. It opens on the game's own title screen: NEW GAME or LOAD.", disc.exists()) { play() }.also { it.post { it.requestFocus() } })
                val q = Settings.quickSaves(this)
                // CONTINUE shows who is in the party and the gil of the newest quick save (his word 2026-12-22: heads and gil on the PLAY
                // page, away from the save list). Read from the quick save itself (Card.state); nothing readable = the plain row.
                val info = if (q.isEmpty()) null else Card.state(q[0])
                val whoNames = listOf("Tidus", "Yuna", "Auron", "Kimahri", "Wakka", "Lulu", "Rikku")
                val row = line("CONTINUE", if (q.isEmpty()) "NO SAVE YET" else (if (info != null) "%d:%02d   %d GIL".format(info.seconds / 3600, info.seconds / 60 % 60, info.gil) else android.text.format.DateFormat.format("MMM d  HH:mm", q[0].lastModified()).toString()) + "  >",
                    "Carries on from the exact moment of your newest quick save or auto-save, even in the middle of a battle." +
                        (if (info != null) "  Party: " + info.party.joinToString(", ") { whoNames.getOrElse(it) { n -> "No. " + n } } + "." else ""), disc.exists() && q.isNotEmpty()) { play(true) }
                if (info != null) faces(row as LinearLayout, info.party)
                page.addView(row)
                // Under it, as FFX's own menu has its Location bar: where that save is, and when it was made (his word 2026-12-22:
                // "like in game say where and how long play time is"). The place is the game's own name, read out of the save.
                if (q.isNotEmpty()) page.addView(text((if (info?.place != null) "Location   " + info.place + "      " else "") + "Saved " +
                    android.text.format.DateFormat.format("MMM d  HH:mm", q[0].lastModified()), 12f, if (disc.exists()) pale else dim).apply {
                    gravity = Gravity.END; setPadding(0, 0, dp(14), dp(8)) }, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
                head("THIS START")
                val s = { k: String, l: List<String> -> l[Settings.get(this, k)] }
                page.addView(text(listOf(s("shape", Settings.video[0].choices), s("scale", Settings.video[1].choices), s("look", Settings.video[2].choices),
                    "Edges " + s("edges", Settings.video[3].choices), "Sound " + s("sound", Settings.sound[0].choices)).joinToString("  ·  "), 11f, pale).apply { setPadding(dp(4), 0, 0, 0); maxLines = 1 })
            }
            "VIDEO" -> { head("VIDEO"); rows(Settings.video) }
            "SOUND" -> { head("SOUND"); rows(Settings.sound) }
            "SAVES" -> {
                head("MEMORY CARD")
                val backups = java.io.File(Settings.dir(this), "card-backups").listFiles()?.size ?: 0
                page.addView(line("Card in slot 1", if (card.exists()) (card.length() / 1024).toString() + " KB" else "NEW", "The memory card the game starts with. It is this app's own card: your other apps' saves are never touched.", false))
                page.addView(line("Backups", backups.toString() + " KEPT", "A copy of the card is made before every start. The newest five are kept.", false))
                // THE SAVES ON THE CARD, read straight from the card image (Card.kt, read only). A copies one out as plain files.
                if (card.exists()) {
                    val c = try { Card(card) } catch (e: Exception) { null }
                    val list = try { c?.saves() ?: emptyList() } catch (e: Exception) { emptyList() }   // (a card we cannot read never stops the launcher)
                    val out = java.io.File(Settings.dir(this), "saves")
                    if (c == null || !c.ok) page.addView(line("Saves on the card", "CANNOT READ", "This card image is not in the PS2's own format.", false))
                    else if (list.isEmpty()) page.addView(line("Saves on the card", "NONE YET", "Save at a save sphere in the game and it shows here.", false))
                    // Each save by its play time; the party is named in the help line. (The heads and gil moved to the PLAY page on his word.)
                    val names = listOf("Tidus", "Yuna", "Auron", "Kimahri", "Wakka", "Lulu", "Rikku")
                    for (sv in list) {
                        val info = try { c!!.info(sv) } catch (e: Exception) { null }
                        val title = if (info == null) sv.name.removePrefix("BASLUS-20312") else "%d:%02d".format(info.seconds / 3600, info.seconds / 60 % 60)
                        val who = info?.party?.joinToString(", ") { names.getOrElse(it) { n -> "No. " + n } } ?: ""
                        val row = line(title, "COPY OUT  >",
                            (if (who.isNotEmpty()) "Party: " + who + ". " else "") + "Saved " + sv.modified + ". A copies this save out as plain files into the saves folder. The card is not changed.", true) {
                            val n = try { c!!.export(sv, out) } catch (e: Exception) { -1 }
                            help.text = if (n >= 0) "Copied " + n + " files to " + java.io.File(out, sv.name).path else "Could not copy this save out."
                        } as LinearLayout
                        page.addView(row)
                    }
                }
                page.addView(line("Bring in a card", "LATER", "Copies a card from your other apps or the PC version. Your original is never changed.  (later)", false))
                rows(Settings.saves)
                val q = Settings.quickSaves(this)
                page.addView(line("Quick saves", q.size.toString() + " KEPT", "Saves of the exact moment (auto-saves too). CONTINUE on the PLAY page loads the newest. " + (q.sumOf { it.length() } / 1048576) + " MB used.", false))
                // SCENE SELECTOR: save states of the game at points of the story, in game\scenes as NN-name.state (the PC version's files
                // load here as they are: proven with 02-zanarkand). The game starts AT the scene; the memory card is not touched by it.
                head("GO TO A SCENE")
                val scenes = (java.io.File(Settings.dir(this), "game/scenes").listFiles { f -> f.name.endsWith(".state") && f.name.length > 9 && f.name[2] == '-' }
                    ?: emptyArray()).sortedBy { it.name }
                if (scenes.isEmpty()) page.addView(line("No scenes yet", "", "Scene files go in the game/scenes folder beside the disc image.", false))
                for (f in scenes) page.addView(line(f.name.substring(3).removeSuffix(".state").replace('-', ' ').uppercase(), "GO  >",
                    "Starts the game at this scene. Your memory card is not changed by it; saving afterwards saves as usual.", true) { play(scene = f.name.substring(0, 2)) })
            }
            "MODS" -> {
                // THE MODS FOLDER: the port lays every file in <game folder>\mods over the disc's file of the same name at start
                // (runtime disc.cpp mount_overlay, system.cpp 1082). A mod switched off here is moved to mods-off beside it.
                head("MODS FOLDER")
                val on = java.io.File(Settings.dir(this), "game/mods").apply { mkdirs() }; val off = java.io.File(Settings.dir(this), "game/mods-off").apply { mkdirs() }
                val all = (on.walkTopDown().filter { it.isFile }.map { it to true } + off.walkTopDown().filter { it.isFile }.map { it to false }).sortedBy { it.first.name }.toList()
                if (all.isEmpty()) page.addView(line("No mods yet", "", "Put a mod's files in: " + on.path + "   Each file replaces the disc's file of the same name.", false))
                all.forEach { (f, isOn) ->
                    val rel = f.relativeTo(if (isOn) on else off).path
                    page.addView(line(rel, if (isOn) "ON  ›" else "OFF  ›", "Replaces the disc's " + rel + " from the next start. " + (f.length() / 1024) + " KB.") {
                        val to = java.io.File(if (isOn) off else on, rel); to.parentFile?.mkdirs(); f.renameTo(to); show(current)
                        page.post { (0 until page.childCount).map { page.getChildAt(it) }.firstOrNull { it.isFocusable }?.requestFocus() }  // the page was rebuilt: the cursor goes back onto the list (build 14 left it nowhere)
                    })
                }
                head("BUILT-IN MODS"); rows(Settings.mods)
            }
            "CHEATS" -> { head("CHEATS"); rows(Settings.cheats) }
            "CONTROLS" -> {
                head("CONTROLS")
                listOf("A" to "Confirm  ✕", "B" to "Cancel  ○", "X" to "□", "Y" to "Menu  △", "LB / RB" to "L1 / R1", "LT / RT" to "L2 / R2", "View / Menu" to "Select / Start",
                    "Sticks and D-pad" to "As on the PS2 pad").forEach { (a, b) -> page.addView(line(a, b, "The controller's buttons by position, as on a PS2 pad. Changing them comes later.", false)) }
            }
            "ABOUT" -> {
                head("ABOUT")
                page.addView(line("Disc image", if (disc.exists()) disc.name else "NOT FOUND", "Your own disc image. Nothing of the game is inside this app. Folder: " + Settings.dir(this).path, false))
                page.addView(line("Memory card", card.name, "Folder: " + Settings.dir(this).path, false))
                page.addView(line("Game log", "logs", "If the game stops, its log is in quick/logs beside the disc image.", false))
                page.addView(line("Version", "0.1 · first native build", "Final Fantasy X running as a native program on this phone, no emulator.", false))
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Ff7.load(this)
        window.attributes = window.attributes.apply { layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS }
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(Color.BLACK)
            setPadding(dp(6), dp(6), dp(6), dp(6))  // the windows reach the screen's edges (his word 2026-12-22: "cover the entire phone screen"); the camera hole is kept clear INSIDE the windows, below
        }
        // the HELP bar, as the game's own menus have on top
        help = text("", 13f, pale).apply { setPadding(dp(14), dp(6), dp(14), dp(6)); background = window(false); setLines(2) }   // always two lines high: a longer text must never push the windows off the screen (his report 2026-12-22)
        // (a fixed height: two lines of help measured 140 px = 53 dp on his phone, build 34's picture; the bar never grows or shrinks)
        help.gravity = Gravity.CENTER_VERTICAL
        root.addView(help, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(54)).apply { bottomMargin = dp(8) })
        val body = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
        val rail = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; background = window(false); setPadding(dp(6), dp(8), dp(6), dp(8)) }
        names.forEachIndexed { i, n ->
            val t = text(n, 15f, pale).apply {
                id = View.generateViewId(); setPadding(dp(4), dp(5), dp(10), dp(5)); isFocusable = true; isClickable = true; defaultFocusHighlightEnabled = false
                setOnFocusChangeListener { v, has -> tabHands[i].alpha = if (has) 1f else 0f; if (has) { help.text = "Choose a page."; play("move"); if (current != i) show(i) } }
                setOnClickListener { play("ok"); show(i) }
            }
            val h = android.widget.ImageView(this).apply { Ff7.hand?.let { setImageBitmap(it) }; alpha = 0f }
            tabHands.add(h)
            rail.addView(LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL; addView(h, LinearLayout.LayoutParams(dp(30), dp(18))); addView(t) })
            tabs.add(t)
        }
        body.addView(rail, LinearLayout.LayoutParams(dp(150), ViewGroup.LayoutParams.MATCH_PARENT).apply { rightMargin = dp(12) })
        // THE WINDOW IS THE PART THAT STAYS, the rows scroll inside it. Before build 38 the window was drawn on the rows themselves: on a
        // long page (SAVES) it grew past the bottom of the screen and its lower edge was never seen (picture l37-saves.png; his words
        // 2026-12-22: "it move the ui box past the screen and stretches off").
        page = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(dp(12), dp(6), dp(12), dp(6)) }
        scroll = ScrollView(this).apply { addView(page); isFillViewport = true; background = window(false); setPadding(0, dp(4), 0, dp(4)) }
        body.addView(scroll, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.MATCH_PARENT, 1f))
        root.addView(body, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        // The camera hole: the phone says how far it reaches in from each side; the rail's and the page's contents start past it.
        root.setOnApplyWindowInsetsListener { _, ins ->
            val l = ins.displayCutout?.safeInsetLeft ?: 0; val r = ins.displayCutout?.safeInsetRight ?: 0
            rail.setPadding(dp(6) + l, dp(8), dp(6), dp(8)); rail.layoutParams = rail.layoutParams.apply { width = dp(150) + l }
            page.setPadding(dp(12), dp(10), dp(12) + r, dp(10)); help.setPadding(dp(14) + l, dp(6), dp(14) + r, dp(6))
            ins
        }
        setContentView(root)
        @Suppress("DEPRECATION")
        root.systemUiVisibility = View.SYSTEM_UI_FLAG_FULLSCREEN or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY or
            View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION
        listOf("move" to R.raw.nav_move, "ok" to R.raw.nav_ok, "back" to R.raw.nav_back, "no" to R.raw.nav_no).forEach { (n, id) ->
            // His own FF7's menu sounds when they are on the phone (files\nav-sounds, decoded from HIS copy, never inside this app); else our tones.
            val own = java.io.File(Settings.dir(this), "nav-sounds/nav_$n.wav")
            snd[n] = if (own.exists()) pool.load(own.path, 1) else pool.load(this, id, 1)
        }
        show(0)
        root.postDelayed({ quiet = false }, 400)
    }

    override fun onResume() { super.onResume(); show(current); music() }
    override fun onPause() { super.onPause(); song?.release(); song = null }

    @Deprecated("the game's own cancel: back to PLAY, then out")
    override fun onBackPressed() { play("back"); if (current != 0) show(0) else super.onBackPressed() }
}
