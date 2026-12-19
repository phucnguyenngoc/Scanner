package com.example.docscan.engine

import android.content.Context
import android.util.AtomicFile
import com.example.docscan.model.BatchPage
import com.example.docscan.model.DocumentQuad
import com.example.docscan.model.PointF2
import com.example.docscan.model.SideScores
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

internal data class ScanDraft(
    val pages: List<BatchPage>,
    val selected: Int,
    val front: IdCardFaceData?,
    val back: IdCardFaceData?,
    val config: IdCardA4Config,
    val editingCard: Boolean
)

/** Each manifest lives with its images, so clearing one session leaves the other intact. */
internal class ScanDraftStore(private val context: Context) {
    // Activity recreation can overlap a background write from the previous Activity.
    companion object { val lock = Any() }
    private val unreadable = mutableSetOf<File>()
    private var committedFaces = emptyList<IdCardFaceData>()
    val hasReadErrors get() = unreadable.isNotEmpty()
    private fun manifest(dir: File) = AtomicFile(File(dir, "draft-v1.json"))

    private fun read(dir: File): JSONObject? = try {
        JSONObject(manifest(dir).readFully().decodeToString())
    } catch (e: java.io.FileNotFoundException) {
        if (manifest(dir).baseFile.exists()) throw e
        null
    }

    private fun write(dir: File, data: JSONObject?) {
        val file = manifest(dir)
        if (data == null) {
            if (dir !in unreadable) file.delete()
            return
        }
        file.writeMetadata(data.toString().encodeToByteArray())
        unreadable.remove(dir)
    }

    private fun image(id: String, rotation: Int, revision: Long, quad: DocumentQuad?) =
        JSONObject().put("id", id).put("rotation", rotation).put("revision", revision).apply {
            if (quad != null) {
                val coords = JSONArray()
                for (p in quad.points()) coords.put(p.x).put(p.y)
                put("corners", coords).put("confidence", quad.confidence)
                quad.sideScores?.let { put("scores", JSONArray(listOf(it.top, it.right, it.bottom, it.left))) }
            }
        }

    private fun JSONObject.quad(): DocumentQuad? {
        val coords = optJSONArray("corners") ?: return null
        fun point(i: Int) = PointF2(coords.getDouble(i).toFloat(), coords.getDouble(i + 1).toFloat())
        val scores = optJSONArray("scores")?.let {
            SideScores(it.getDouble(0).toFloat(), it.getDouble(1).toFloat(),
                it.getDouble(2).toFloat(), it.getDouble(3).toFloat())
        }
        return DocumentQuad(point(0), point(2), point(4), point(6), getDouble("confidence").toFloat(), scores)
    }

    fun save(draft: ScanDraft) = synchronized(lock) {
        var failure: Exception? = null
        try {
            writeBatch(draft)
        } catch (e: Exception) {
            failure = e
        }
        try {
            writeCard(draft)
        } catch (e: Exception) {
            failure?.let { e.addSuppressed(it) }
            throw e
        }
        failure?.let { throw it }
        Unit
    }

    private fun writeBatch(draft: ScanDraft) = with(draft) {
        val batch = if (pages.isEmpty()) null else JSONObject()
            .put("selected", selected)
            .put("pages", JSONArray().apply {
                for (page in pages) put(image(page.id, page.rotationDegrees, page.revision, page.quad)
                    .put("flatten", page.autoFlatten).put("a4", page.forceA4).put("filter", page.filterMode.name))
            })
        write(BatchSessionRepository.sessionDir(context), batch)
    }

    private fun writeCard(draft: ScanDraft) = with(draft) {
        val card = if (front == null && back == null) null else JSONObject()
            .put("active", editingCard)
            .put("front", front?.let { image(it.id, it.rotationDegrees, it.revision, it.quad) })
            .put("back", back?.let { image(it.id, it.rotationDegrees, it.revision, it.quad) })
            .put("scale", config.scalePercent).put("gap", config.gapMm).put("top", config.topMarginMm)
            .put("border", config.borderExpandPercent).put("dpi", config.dpi)
            .put("filter", config.filterMode.name).put("outline", config.drawCardOutline)
        val dir = IdCardSessionRepository.sessionDir(context)
        write(dir, card)
        // Never remove the images needed for recovery until the replacement manifest
        // is durable. A swap can move a face to the other slot without replacing it.
        if (card == null && manifest(dir).baseFile.exists()) return@with
        val next = listOfNotNull(front, back)
        for (previous in committedFaces) {
            if (next.none { it.id == previous.id }) IdCardSessionRepository.deleteFace(previous)
        }
        committedFaces = next
    }

    private fun JSONObject.imageId() = getString("id").also { id ->
        require(id.isNotBlank() && id.all { it.isLetterOrDigit() || it == '-' })
    }

    fun load(): ScanDraft = synchronized(lock) {
        val empty = ScanDraft(emptyList(), 0, null, null, IdCardA4Config(), false)
        val batch = recover(BatchSessionRepository.sessionDir(context), empty, ::readBatch)
        recover(IdCardSessionRepository.sessionDir(context), batch, ::readCard).also {
            committedFaces = listOfNotNull(it.front, it.back)
        }
    }

    private fun recover(dir: File, draft: ScanDraft, decode: (File, ScanDraft) -> ScanDraft): ScanDraft =
        try {
            decode(dir, draft).also { unreadable.remove(dir) }
        } catch (e: Exception) {
            android.util.Log.e("DNScanner", "Cannot restore ${dir.name}", e)
            unreadable.add(dir)
            draft
        }

    private fun readBatch(batchDir: File, draft: ScanDraft): ScanDraft {
        val batch = read(batchDir)
        val rows = batch?.getJSONArray("pages") ?: JSONArray()
        val pages = List(rows.length()) { index ->
            with(rows.getJSONObject(index)) {
                val id = imageId()
                BatchPage(id, File(batchDir, "${id}_raw.jpg").path, File(batchDir, "${id}_proc.jpg").path,
                    quad(), getBoolean("flatten"), getBoolean("a4"), getInt("rotation"),
                    ScanFilterMode.valueOf(getString("filter")), getLong("revision"))
            }
        }
        val selected = (batch?.optInt("selected") ?: 0).coerceIn(0, pages.lastIndex.coerceAtLeast(0))
        return draft.copy(pages = pages, selected = selected)
    }

    private fun readCard(cardDir: File, draft: ScanDraft): ScanDraft {
        val card = read(cardDir) ?: return draft
        require(card.has("front") || card.has("back"))
        fun face(key: String) = if (!card.has(key)) null else card.getJSONObject(key).run {
            val id = imageId()
            IdCardFaceData(id, File(cardDir, "${id}_raw.jpg").path, File(cardDir, "${id}_card.jpg").path,
                quad(), getInt("rotation"), getLong("revision"))
        }
        val config = card.run {
            IdCardA4Config(getDouble("scale").toFloat(), getDouble("gap").toFloat(),
                getDouble("top").toFloat(), getDouble("border").toFloat(), getInt("dpi"),
                ScanFilterMode.valueOf(getString("filter")), getBoolean("outline"))
        }
        return draft.copy(front = face("front"), back = face("back"), config = config,
            editingCard = card.optBoolean("active"))
    }
}
