package com.example.docscan.engine

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import com.example.docscan.model.DocumentQuad
import com.example.docscan.model.PointF2
import java.io.File
import java.util.UUID

data class IdCardFaceData(
    val id: String,
    val rawImagePath: String,
    val processedImagePath: String,
    val quad: DocumentQuad?,
    val rotationDegrees: Int = 0,
    val revision: Long = System.nanoTime()
)

/**
 * Disk-backed storage for the `IDcard - A4` front & back faces so live adjustments to
 * border expansion (%) and filters always re-render sharply from the original captures.
 */
object IdCardSessionRepository {

    private const val DIR_NAME = "id_card_session"

    fun sessionDir(context: Context): File =
        File(context.noBackupFilesDir, DIR_NAME).apply { mkdirs() }

    fun clear(context: Context) {
        sessionDir(context).listFiles()?.forEach { runCatching { it.delete() } }
    }

    fun deleteFace(face: IdCardFaceData?) {
        face ?: return
        runCatching { File(face.rawImagePath).delete() }
        runCatching { File(face.processedImagePath).delete() }
    }

    fun createFaceFromUri(
        context: Context,
        uri: Uri,
        detector: DocumentDetector,
        config: IdCardA4Config
    ): IdCardFaceData? {
        val rawBmp = ScanImageHelper.decodeUriScaled(context, uri, maxDim = 2200) ?: return null
        return try {
            val yuv = ScanImageHelper.bitmapToYuv420Scaled(rawBmp, maxDim = 480)
            val detected = detector.detect(
                y = yuv.y,
                width = yuv.width,
                height = yuv.height,
                rowStride = yuv.width,
                u = yuv.u,
                v = yuv.v,
                uvRowStride = yuv.uvRowStride,
                uvPixelStride = 1
            )?.quad?.let { q ->
                val s = yuv.scaleToSource
                if (s == 1f) q else DocumentQuad(
                    tl = PointF2(q.tl.x * s, q.tl.y * s),
                    tr = PointF2(q.tr.x * s, q.tr.y * s),
                    br = PointF2(q.br.x * s, q.br.y * s),
                    bl = PointF2(q.bl.x * s, q.bl.y * s),
                    confidence = q.confidence,
                    sideScores = q.sideScores
                )
            }
            createFaceFromBitmap(context, rawBmp, detected, config)
        } finally {
            if (!rawBmp.isRecycled) rawBmp.recycle()
        }
    }

    fun createFaceFromBitmap(
        context: Context,
        rawBmp: Bitmap,
        detectedQuad: DocumentQuad?,
        config: IdCardA4Config
    ): IdCardFaceData? {
        val dir = sessionDir(context)
        val id = UUID.randomUUID().toString()
        val rawFile = File(dir, "${id}_raw.jpg")
        val procFile = File(dir, "${id}_card.jpg")
        val saved = writeImage(rawFile) { rawBmp.compress(Bitmap.CompressFormat.JPEG, 90, it) }
        if (!saved) return null

        val face = IdCardFaceData(
            id = id,
            rawImagePath = rawFile.absolutePath,
            processedImagePath = procFile.absolutePath,
            quad = detectedQuad,
            rotationDegrees = 0,
            revision = System.nanoTime()
        )
        if (!renderFace(rawBmp, face, config)) {
            deleteFace(face)
            return null
        }
        return face
    }

    fun rerenderFace(face: IdCardFaceData, config: IdCardA4Config): IdCardFaceData? {
        val rawBmp = BitmapFactory.decodeFile(face.rawImagePath) ?: return null
        return try {
            if (!renderFace(rawBmp, face, config)) return null
            face.copy(revision = System.nanoTime())
        } finally {
            if (!rawBmp.isRecycled) rawBmp.recycle()
        }
    }

    // Both faces share one filter and border setting. Keep the old front reachable
    // until the back is committed, without copying image data when storage is low.
    fun rerenderBoth(
        front: IdCardFaceData,
        back: IdCardFaceData,
        config: IdCardA4Config
    ): Pair<IdCardFaceData, IdCardFaceData>? {
        val original = File(front.processedImagePath)
        val backup = File(original.parentFile, "${UUID.randomUUID()}.bak")
        try {
            android.system.Os.link(original.path, backup.path)
        } catch (_: android.system.ErrnoException) {
            return null
        }
        val nextFront = rerenderFace(front, config)
        if (nextFront == null) {
            backup.delete()
            return null
        }
        val nextBack = rerenderFace(back, config)
        if (nextBack == null) {
            if (!backup.renameTo(original)) android.util.Log.e("DNScanner", "Cannot restore front image")
            return null
        }
        backup.delete()
        return nextFront to nextBack
    }

    fun loadRawBitmap(face: IdCardFaceData): Bitmap? =
        BitmapFactory.decodeFile(face.rawImagePath)

    fun loadProcessedBitmap(face: IdCardFaceData?): Bitmap? {
        face ?: return null
        val f = File(face.processedImagePath)
        if (!f.exists()) return null
        return BitmapFactory.decodeFile(f.absolutePath)
    }

    private fun renderFace(rawBmp: Bitmap, face: IdCardFaceData, config: IdCardA4Config): Boolean {
        val warped = IdCardComposer.warpIdCardToStandard(
            rawBmp = rawBmp,
            detectedQuad = face.quad,
            expandPercent = config.borderExpandPercent,
            rotationDegrees = face.rotationDegrees,
            targetWidthPx = 1011
        )
        val filtered = PerspectiveWarper.applyFilter(warped, config.filterMode)
        if (filtered !== warped && !warped.isRecycled) warped.recycle()
        return try {
            writeImage(File(face.processedImagePath)) { out ->
                filtered.compress(Bitmap.CompressFormat.JPEG, 88, out)
            }
        } finally {
            if (!filtered.isRecycled && filtered !== rawBmp) filtered.recycle()
        }
    }
}
