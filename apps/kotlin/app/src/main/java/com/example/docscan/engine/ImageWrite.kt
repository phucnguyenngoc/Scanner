package com.example.docscan.engine

import java.io.File
import java.io.IOException
import java.io.OutputStream
import android.util.AtomicFile

internal fun AtomicFile.writeMetadata(bytes: ByteArray) {
    // Robolectric uses the host filesystem. On Windows AtomicFile.finishWrite's
    // File.renameTo cannot replace a previous manifest.
    if (File.separatorChar == '\\') {
        val pending = File(baseFile.path + ".new")
        try {
            pending.outputStream().use { it.write(bytes); it.fd.sync() }
            check(publish(pending, baseFile))
        } finally {
            if (pending.isFile) pending.delete()
        }
    } else {
        val stream = startWrite()
        try {
            stream.write(bytes)
            stream.fd.sync()
        } catch (e: Exception) {
            failWrite(stream)
            throw e
        }
        finishWrite(stream)
    }
    // AtomicFile can log a failed rename without throwing.
    check(readFully().contentEquals(bytes)) { "Metadata was not committed" }
}

private fun publish(pending: File, target: File): Boolean {
    if (File.separatorChar != '\\') return pending.renameTo(target)
    @Suppress("NewApi")
    java.nio.file.Files.move(pending.toPath(), target.toPath(), java.nio.file.StandardCopyOption.ATOMIC_MOVE)
    return true
}

internal fun writeImage(target: File, encode: (OutputStream) -> Boolean): Boolean {
    return try {
        // Same directory so rename publishes only a fully written image.
        val pending = File.createTempFile("scan-", ".tmp", target.absoluteFile.parentFile)
        try {
            val encoded = pending.outputStream().use { out ->
                encode(out).also { if (it) out.fd.sync() }
            }
            if (!encoded || pending.length() == 0L) return false
            publish(pending, target)
        } finally {
            pending.delete()
        }
    } catch (_: IOException) {
        false
    } catch (_: RuntimeException) {
        false
    }
}
