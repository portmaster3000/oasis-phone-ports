# launcher-saves-patch.py <game>...   LOAD and MEMORY CARD inside the launcher (his word 2026-12-25: "even the save page it self it keep
# opening to the game ... same for opening memory card ... fix them into the luncher"; only SAVING stays in the game).
# Per app (once; looks for "fun saves()"):
#   Card.kt            a READ-ONLY reader of the PS2 card image (the FFX app's, checked there 2026-12-22) + the save's own title from icon.sys
#   LauncherActivity   bridge saves(): JSON {"states":[{f,t,kb}],"card":[{n,title,t,kb,files}],"copies":[{f,t}]}
#                      play("state:<file name>") starts the game straight from that saved state
#   GameActivity       extra "state" = the state file Continue loads instead of the newest
# The page (each game's <game>-real.js) decides how the lists look.
import sys, re
CARD = r'''package com.oasis.GAME

import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * READS a PS2 memory-card image (never writes one) for the launcher's LOAD and MEMORY CARD pages: the save folders on it, their files and
 * each save's own title. Copied from the FFX app's Card.kt, where the layout was CHECKED 2026-12-22 on the PC port's own card file
 * (superblock "Sony PS2 Memory Card Format ", u16 page length at 0x28, u16 pages per cluster at 0x2A, u32 clusters at 0x30, u32 first
 * allocatable cluster at 0x34, u32 root folder's cluster at 0x3C, 32 x u32 at 0x50 = the clusters listing the allocation table's
 * clusters; 16 spare bytes after each page when the file's size says so; allocation entry: top bit = in use, low 31 bits = next,
 * 0xFFFFFFFF = last; folder entry 512 bytes: u16 mode at 0 (0x8000 exists, 0x0020 folder), u32 length at 4, u32 first cluster at 0x10,
 * modified time at 0x18 (0, sec, min, hour, day, month, u16 year), name at 0x40).
 * The title: a save's icon.sys starts with "PS2D"; u16 at 6 = where the title's second line starts (bytes); the title itself is 68 bytes
 * of Shift-JIS at 0xC0 (the public description of the PS2 save icon file; shown as read, nothing made up when it is missing).
 */
class Card(file: File) {
    class Entry(val name: String, val folder: Boolean, val length: Int, val cluster: Int, val modified: String)

    private val d: ByteArray = try { file.readBytes() } catch (e: Exception) { ByteArray(0) }
    private val b = ByteBuffer.wrap(d).order(ByteOrder.LITTLE_ENDIAN)
    val ok = d.size > 0x200 && String(d, 0, 28, Charsets.US_ASCII) == "Sony PS2 Memory Card Format "
    private val page = if (ok) b.getShort(0x28).toInt() and 0xFFFF else 512
    private val perCluster = if (ok) b.getShort(0x2A).toInt() and 0xFFFF else 2
    private val first = if (ok) b.getInt(0x34) else 0
    private val root = if (ok) b.getInt(0x3C) else 0
    private val pages = if (ok) b.getInt(0x30).toLong() * perCluster else 0L
    private val raw = if (pages > 0 && d.size.toLong() == pages * (page + 16)) page + 16 else page
    private val clusterBytes = page * perCluster
    private val perTable = clusterBytes / 4

    private fun cluster(c: Int): ByteArray {
        val out = ByteArray(clusterBytes)
        for (i in 0 until perCluster) {
            val at = (c.toLong() * perCluster + i) * raw
            if (at < 0 || at + page > d.size) return out
            System.arraycopy(d, at.toInt(), out, i * page, page)
        }
        return out
    }
    private fun word(a: ByteArray, i: Int) = ByteBuffer.wrap(a).order(ByteOrder.LITTLE_ENDIAN).getInt(i * 4)
    private fun next(c: Int): Int {
        val list = c / perTable
        val table = word(cluster(b.getInt(0x50 + (list / perTable) * 4)), list % perTable)
        return word(cluster(table), c % perTable)
    }
    private fun read(start: Int, length: Int): ByteArray {
        if (length <= 0 || length > d.size) return ByteArray(0)
        val out = java.io.ByteArrayOutputStream()
        var c = start
        var guard = 0
        while (out.size() < length && guard++ < 20000) {
            out.write(cluster(first + c))
            val n = next(c)
            if (n == -1 || n >= 0) break   // 0xFFFFFFFF = last; top bit clear = not in use
            c = n and 0x7FFFFFFF
        }
        return out.toByteArray().copyOf(length)
    }
    private fun entries(start: Int, count: Int): List<Entry> {
        if (count <= 0 || count > 4096) return emptyList()   // (a damaged folder length never becomes a crash)
        val data = read(start, count * 512)
        val e = ByteBuffer.wrap(data).order(ByteOrder.LITTLE_ENDIAN)
        return (0 until count).mapNotNull { i ->
            val o = i * 512
            val mode = e.getShort(o).toInt() and 0xFFFF
            if (mode and 0x8000 == 0) return@mapNotNull null
            var end = 0
            while (end < 32 && data[o + 0x40 + end].toInt() != 0) end++
            val name = String(data, o + 0x40, end, Charsets.US_ASCII)
            fun u(k: Int) = data[o + 0x18 + k].toInt() and 0xFF
            val year = e.getShort(o + 0x1E).toInt() and 0xFFFF
            Entry(name, mode and 0x20 != 0, e.getInt(o + 4), e.getInt(o + 0x10), "%04d-%02d-%02d %02d:%02d".format(year, u(5), u(4), u(3), u(2)))
        }
    }

    /** The save folders on the card. */
    fun saves(): List<Entry> {
        if (!ok) return emptyList()
        val self = entries(root, 1).firstOrNull() ?: return emptyList()
        return entries(root, self.length).filter { it.folder && it.name != "." && it.name != ".." }
    }
    fun files(save: Entry): List<Entry> = entries(save.cluster, save.length).filter { !it.folder }

    /** The save's own title as its icon.sys gives it (two lines joined by a space), "" when there is none. */
    fun title(save: Entry): String = try {
        val f = files(save).firstOrNull { it.name.equals("icon.sys", true) }
        val a = if (f == null) ByteArray(0) else read(f.cluster, f.length)
        if (a.size < 0xC0 + 68 || String(a, 0, 4, Charsets.US_ASCII) != "PS2D") "" else {
            val br = (a[6].toInt() and 0xFF) or ((a[7].toInt() and 0xFF) shl 8)
            var end = 0
            while (end < 68 && a[0xC0 + end].toInt() != 0) end++
            fun text(from: Int, to: Int) = if (to > from) java.text.Normalizer.normalize(String(a, 0xC0 + from, to - from, java.nio.charset.Charset.forName("Shift_JIS")), java.text.Normalizer.Form.NFKC).trim() else ""
            if (br in 1 until end && br % 2 == 0) (text(0, br) + " " + text(br, end)).trim() else text(0, end)
        }
    } catch (e: Exception) { "" }
}
'''
SAVES = '''        /** LOAD and MEMORY CARD pages (his word 2026-12-25: these belong in the launcher, not behind the game's own menus). Read only. */
        @JavascriptInterface fun saves(): String = try {
            val day = java.text.SimpleDateFormat("d MMM HH:mm", java.util.Locale.US)
            val o = org.json.JSONObject()
            o.put("states", org.json.JSONArray(Settings.quickSaves(this@LauncherActivity).map { org.json.JSONObject().put("f", it.name).put("t", day.format(java.util.Date(it.lastModified()))).put("kb", it.length() / 1024) }))
            val card = Card(Settings.card(this@LauncherActivity))
            o.put("card", org.json.JSONArray(card.saves().map { s -> val fs = card.files(s); org.json.JSONObject().put("n", s.name).put("title", card.title(s)).put("t", s.modified).put("kb", (fs.sumOf { it.length } + 1023) / 1024).put("files", fs.size) }))
            o.put("copies", org.json.JSONArray((File(Settings.dir(this@LauncherActivity), "card-backups").listFiles() ?: emptyArray()).sortedByDescending { it.lastModified() }.map { org.json.JSONObject().put("f", it.name).put("t", day.format(java.util.Date(it.lastModified()))) }))
            o.toString()
        } catch (e: Exception) { "{\\"states\\":[],\\"card\\":[],\\"copies\\":[]}" }
'''
for g in sys.argv[1:]:
    k = 'D:/oasis-%s-android/app/src/main/java/com/oasis/%s/' % (g, g)
    t = open(k + 'LauncherActivity.kt', encoding='utf-8', newline='').read()
    if 'fun saves()' in t: print(g, 'already'); continue
    nl = '\r\n' if '\r\n' in t else '\n'
    m = re.search(r'( *)/\*\*[^\r\n]*\*/\r?\n *@JavascriptInterface fun play\(mode: String\)', t) or re.search(r'( *)@JavascriptInterface fun play\(mode: String\)', t)
    if not m: sys.exit(g + ': play() not found')
    t = t[:m.start()] + SAVES.replace('\n', nl) + t[m.start():]
    old = re.search(r'startActivity\(Intent\(this@LauncherActivity, GameActivity::class\.java\)\.putExtra\("continue", mode == "continue" && Settings\.quickSaves\(this@LauncherActivity\)\.isNotEmpty\(\)\)\)', t)
    if not old: sys.exit(g + ': play() start line not as expected')
    new = ('val st = if (mode.startsWith("state:")) File(Settings.dir(this@LauncherActivity), "quick/states/" + File(mode.substring(6)).name).takeIf { it.isFile } else null   // "state:<file name>" = straight from that saved state' + nl +
           '            startActivity(Intent(this@LauncherActivity, GameActivity::class.java).putExtra("continue", st != null || (mode == "continue" && Settings.quickSaves(this@LauncherActivity).isNotEmpty())).also { if (st != null) it.putExtra("state", st.path) })')
    t = t[:old.start()] + new + t[old.end():]
    open(k + 'LauncherActivity.kt', 'w', encoding='utf-8', newline='').write(t)
    a = open(k + 'GameActivity.kt', encoding='utf-8', newline='').read()
    s = 'it.add("--load-state"); it.add("newest")'
    if a.count(s) != 1: sys.exit(g + ': GameActivity load-state not found once')
    open(k + 'GameActivity.kt', 'w', encoding='utf-8', newline='').write(a.replace(s, 'it.add("--load-state"); it.add(intent.getStringExtra("state") ?: "newest")'))
    open(k + 'Card.kt', 'w', encoding='utf-8', newline='\n').write(CARD.replace('com.oasis.GAME', 'com.oasis.' + g))
    print(g, 'done')
