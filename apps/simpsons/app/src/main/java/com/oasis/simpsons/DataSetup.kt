package com.oasis.simpsons

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.OpenableColumns
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.TextView
import java.io.BufferedInputStream
import java.io.File
import java.io.InputStream
import java.util.zip.CRC32

/**
 * "Get game data": the first screen of the app when it has no game data yet (his order 2026-12-25: "install like a game that was built for
 * android": no cable, no hand copy). Nothing of the game is in the app; this screen brings the data in from HIS OWN copy, two ways:
 *   1. a data file on a USB stick or in this phone's storage, picked with Android's own file picker (needs no permission);
 *   2. straight from his PC over the home network (tools-py\datafile.py serve): found by a broadcast on UDP 47800, read over TCP 47801.
 *      This is the ONLY use of the INTERNET permission in the app, and it only talks to the PC that answered on the home network.
 * Both read the same stream (datafile.py says what is in it): launcher/... files and pack/... (the data pack the game reads instead of an .iso).
 * The pack is written to files/pack-new and only takes the place of files/pack when EVERY file's CRC matched and the list of contents is
 * there; a broken or stopped copy changes nothing. Saves and the memory card are never touched.
 * Plain look on purpose for this first version (our own screen, not the game's art); it works by touch and by gamepad (focus + A).
 *   3. a FULL build has the stream inside the app itself and unpacks it on the first start (see onCreate).
 * A test can start it with: am start -n com.oasis.simpsons/.DataSetup --es file <name of a data file in the app's own folder> | --ez wifi true
 */
class DataSetup : Activity() {
    private val game = "simpsons"
    private lateinit var status: TextView
    private lateinit var bar: ProgressBar
    private val buttons = ArrayList<Button>()
    @Volatile private var busy = false

    private fun say(t: String) = runOnUiThread { status.text = t; android.util.Log.i("OASiSDATA", t) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)   // a copy of several GB must not stop because the screen slept
        val box = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; gravity = Gravity.CENTER; setBackgroundColor(0xFF101014.toInt()); setPadding(80, 30, 80, 30); fitsSystemWindows = true }   // clear of the navigation bar: a line ran under it (2026-12-25)
        fun text(t: String, size: Float, color: Int) = TextView(this).apply { text = t; maxWidth = 1500; textSize = size; setTextColor(color); gravity = Gravity.CENTER; setPadding(0, 10, 0, 10) }
        box.addView(text("Get game data", 26f, 0xFFFFFFFF.toInt()))
        box.addView(text("This app holds no game. Bring in the data made from your own disc on your PC. It is copied once; after that the game starts on its own.", 14f, 0xFFB0B0B8.toInt()))
        fun button(t: String, f: () -> Unit) = Button(this).apply { text = t; textSize = 16f; isAllCaps = false; setOnClickListener { if (!busy) f() } }.also { buttons.add(it); box.addView(it, LinearLayout.LayoutParams(900, LinearLayout.LayoutParams.WRAP_CONTENT).apply { topMargin = 14 }) }
        button("From a USB stick or this phone's storage") { pick() }
        button("From my PC over Wi-Fi") { run("Looking for your PC on the home network...") { wifi() } }
        if (Settings.disc(this).exists()) button("Back to the game") { done() }
        bar = ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal).apply { max = 1000; visibility = View.INVISIBLE }
        box.addView(bar, LinearLayout.LayoutParams(900, LinearLayout.LayoutParams.WRAP_CONTENT).apply { topMargin = 24 })
        status = text("", 14f, 0xFFE8E8A0.toInt()); box.addView(status)
        setContentView(box)
        buttons[0].requestFocus()
        intent.getStringExtra("file")?.let { n -> run("Reading " + n) { File(Settings.dir(this), File(n).name).inputStream() } }
        // A FULL build carries the game's data inside the app (assets/game.oasisdata, put there only by build-full.sh, for his own phones):
        // with no data in the folder yet it is unpacked by itself, once, with no question. ("asset" = a test asking for it again.)
        val inApp = try { assets.list("")?.contains("game.oasisdata") == true } catch (e: Exception) { false }
        if (inApp && (!Settings.disc(this).exists() || intent.getBooleanExtra("asset", false))) run("Preparing the game (first start only)...") { assets.open("game.oasisdata") }
        if (intent.getBooleanExtra("wifi", false)) run("Looking for your PC on the home network...") { wifi() }
    }

    private fun done() { startActivity(Intent(this, LauncherActivity::class.java)); finish() }

    /** Android's own file picker: several parts may be picked at once (a file over 4 GB comes in parts, .001 .002 ...). */
    private fun pick() = startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).apply { addCategory(Intent.CATEGORY_OPENABLE); type = "*/*"; putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true) }, 7)

    private fun name(u: Uri): String = try { contentResolver.query(u, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { if (it.moveToFirst()) it.getString(0) else null } } catch (e: Exception) { null } ?: u.toString()

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 7 || resultCode != RESULT_OK || data == null) return
        val uris = ArrayList<Uri>()
        data.clipData?.let { c -> for (i in 0 until c.itemCount) uris.add(c.getItemAt(i).uri) }
        if (uris.isEmpty()) data.data?.let { uris.add(it) }
        if (uris.isEmpty()) return
        val sorted = uris.sortedBy { name(it) }          // the parts in order: .001, .002 ...
        run("Reading " + name(sorted[0])) {
            val it = sorted.iterator()
            java.io.SequenceInputStream(object : java.util.Enumeration<InputStream> {
                override fun hasMoreElements() = it.hasNext()
                override fun nextElement(): InputStream = contentResolver.openInputStream(it.next())!!
            })
        }
    }

    /** Finds his PC (datafile.py serve) by a broadcast on the home network and opens this game's stream from it. */
    private fun wifi(): InputStream {
        var from: java.net.InetAddress? = null; var port = 0
        java.net.DatagramSocket().use { s ->
            s.broadcast = true; s.soTimeout = 1500
            val ask = "OASISDATA?".toByteArray()
            for (round in 0 until 4) {
                if (from != null) break
                try {
                    s.send(java.net.DatagramPacket(ask, ask.size, java.net.InetAddress.getByName("255.255.255.255"), 47800))
                    val p = java.net.DatagramPacket(ByteArray(64), 64); s.receive(p)
                    val t = String(p.data, 0, p.length).split(" ")
                    if (t.size == 2 && t[0] == "OASISDATA") { from = p.address; port = t[1].toInt() }
                } catch (e: java.net.SocketTimeoutException) {}
                // "sendto failed: EPERM" is what the phone gave with its Wi-Fi switched off (measured 2026-12-25): say that in plain words
                catch (e: java.io.IOException) { throw Exception("This phone is not on Wi-Fi. Switch Wi-Fi on (the same network as your PC) and try again.") }
            }
        }
        val pc = from ?: throw Exception("No answer from your PC. Start \"Phone game data\" on the PC, and have this phone on the same Wi-Fi.")
        if (!pc.isSiteLocalAddress) throw Exception("The answer did not come from the home network.")
        say("Found your PC. Asking for the data...")
        val c = java.net.URL("http://" + pc.hostAddress + ":" + port + "/data/" + game).openConnection() as java.net.HttpURLConnection
        c.connectTimeout = 8000; c.readTimeout = 30000
        if (c.responseCode != 200) throw Exception("Your PC has no data for this game yet (answer " + c.responseCode + ").")
        return c.inputStream
    }

    private fun run(first: String, open: () -> InputStream) {
        if (busy) return
        busy = true; buttons.forEach { it.isEnabled = false }; bar.visibility = View.VISIBLE; bar.progress = 0; say(first)
        Thread {
            val fresh = File(Settings.dir(this), "pack-new")
            try {
                fresh.deleteRecursively()                // only ever our own unfinished copy
                open().use { install(BufferedInputStream(it, 1 shl 20), fresh) }
                say("Done. Starting...")
                runOnUiThread { done() }
            } catch (e: Exception) {
                fresh.deleteRecursively()
                say("Not copied: " + (e.message ?: e.toString()) + "\nNothing was changed. You can try again.")
                runOnUiThread { busy = false; buttons.forEach { it.isEnabled = true }; bar.visibility = View.INVISIBLE; buttons[0].requestFocus() }
            }
        }.start()
    }

    private fun line(s: InputStream): String {
        val b = java.io.ByteArrayOutputStream()
        while (true) { val c = s.read(); if (c < 0 || c == '\n'.code) break; b.write(c); if (b.size() > 2000) throw Exception("this is not a game data file") }
        return b.toString("UTF-8")
    }

    /** Reads one stream (see datafile.py for the format) into the app's folder; throws on anything that is not exactly right. */
    private fun install(s: InputStream, fresh: File) {
        val dir = Settings.dir(this)
        val head = line(s).split(" ")
        if (head.size != 4 || head[0] != "OASISDATA" || head[1] != "1") throw Exception("this is not a game data file")
        if (head[2] != game) throw Exception("this data file is for another game (" + head[2] + ")")
        val total = head[3].toLong().coerceAtLeast(1)
        if (dir.usableSpace < total + (200L shl 20)) throw Exception("not enough free space: " + (total shr 20) + " MB needed, " + (dir.usableSpace shr 20) + " MB free")
        val buf = ByteArray(1 shl 20); var got = 0L; var files = 0; var shown = -1
        while (true) {
            val l = line(s)
            if (l.startsWith("END ")) { if (l.substring(4).trim().toInt() != files) throw Exception("the data file is cut short"); break }
            val p = l.split(" ", limit = 3)
            if (p.size != 3 || p[0] != "F") throw Exception("the data file is cut short or damaged")
            val rel = p[2]
            if (rel.contains("..") || rel.startsWith("/") || !(rel.startsWith("pack/") || rel.startsWith("launcher/"))) throw Exception("the data file names a place it may not write: " + rel)
            val out = if (rel.startsWith("pack/")) File(fresh, rel.substring(5)) else File(dir, rel)
            out.parentFile?.mkdirs()
            var left = p[1].toLong(); val crc = CRC32()
            out.outputStream().use { o ->
                while (left > 0) {
                    val n = s.read(buf, 0, minOf(left, buf.size.toLong()).toInt())
                    if (n < 0) throw Exception("the copy stopped early")
                    o.write(buf, 0, n); crc.update(buf, 0, n); left -= n; got += n
                    val k = (got * 1000 / total).toInt()
                    if (k != shown) { shown = k; runOnUiThread { bar.progress = k; status.text = "Copying: " + (got shr 20) + " of " + (total shr 20) + " MB" } }
                }
            }
            if (line(s) != "C " + String.format("%08x", crc.value)) throw Exception("a file arrived damaged: " + rel)
            files++
        }
        if (!File(fresh, "disc_manifest.tsv").isFile) throw Exception("the data file has no game data in it")
        // Every file matched: the new pack takes the old one's place. The old pack is the same game's data, replaced here on his own
        // press of "Get game data"; his .iso (if there is one), his saves and his memory card are not touched.
        val pack = File(dir, "pack"); val old = File(dir, "pack-old")
        old.deleteRecursively()
        if (pack.exists() && !pack.renameTo(old)) throw Exception("the old data could not be moved aside")
        if (!fresh.renameTo(pack)) { old.renameTo(pack); throw Exception("the new data could not be put in place") }
        old.deleteRecursively()
        android.util.Log.i("OASiSDATA", "installed " + files + " files, " + (got shr 20) + " MB")
    }
}
