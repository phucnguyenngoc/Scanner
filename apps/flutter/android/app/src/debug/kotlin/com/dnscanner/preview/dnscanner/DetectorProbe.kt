package com.dnscanner.preview.dnscanner

import com.example.docscan.engine.DocumentDetector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

internal fun installProbe(engine: FlutterEngine): () -> Unit {
    val messenger = engine.dartExecutor.binaryMessenger
    // The default serial background queue protects the detector's reusable workspace.
    // The LG spike uses the Kotlin corpus default (384) for both stills and live frames.
    val detector = DocumentDetector(maxSide = 384)
    val channel = MethodChannel(
        messenger, "dnscanner/detector", StandardMethodCodec.INSTANCE,
        messenger.makeBackgroundTaskQueue()
    ).apply {
        setMethodCallHandler { call, result ->
            if (call.method != "detect") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                result.success(detect(detector, call.arguments))
            } catch (e: IllegalArgumentException) {
                result.error("invalid_frame", e.message, null)
            } catch (e: Exception) {
                result.error("detection_failed", e.message, null)
            }
        }
    }
    return { channel.setMethodCallHandler(null) }
}

private fun detect(detector: DocumentDetector, args: Any?): Map<String, Any?> {
    require(args is Map<*, *>) { "Expected a frame map" }
    fun int(key: String): Int = args[key] as? Int ?: throw IllegalArgumentException("Expected int: $key")
    val width = int("width")
    val height = int("height")
    val yStride = int("yStride")
    val y = args["y"]
    require(width >= 32 && height >= 32) { "Detector requires at least 32x32" }
    require(y is ByteArray && yStride >= width && (height - 1L) * yStride + width <= y.size) {
        "Invalid Y plane or stride"
    }
    val u = args["u"]
    val v = args["v"]
    val uvStride = int("uvStride")
    val uvPixelStride = int("uvPixelStride")
    if (u != null || v != null) {
        require(u is ByteArray && v is ByteArray) { "Provide both U and V planes" }
        val columns = (width + 1L) / 2
        val rows = (height + 1L) / 2
        val required = (rows - 1) * uvStride + (columns - 1) * uvPixelStride + 1
        require(uvPixelStride > 0 && uvStride >= columns * uvPixelStride &&
            required <= minOf(u.size, v.size)) { "Invalid chroma planes or strides" }
    }
    val start = System.nanoTime()
    val found = detector.detect(
        y, width, height, yStride,
        u = u as? ByteArray, v = v as? ByteArray,
        uvRowStride = uvStride, uvPixelStride = uvPixelStride
    )
    val elapsedUs = (System.nanoTime() - start) / 1_000
    return mapOf(
        "corners" to found?.quad?.normalizedOrder()?.points()?.flatMap { listOf(it.x.toDouble(), it.y.toDouble()) },
        "elapsedUs" to elapsedUs,
        "quality" to found?.quality?.toDouble()
    )
}
