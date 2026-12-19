package com.example.docscan

import com.example.docscan.engine.writeImage
import org.junit.Assert.*
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.IOException
import java.io.OutputStream

class ImageWriteTest {
    @get:Rule val temp = TemporaryFolder()

    private fun checkFailure(encode: (OutputStream) -> Boolean) {
        val target = temp.newFile("page.jpg").apply { writeText("original") }
        assertFalse(writeImage(target, encode))
        assertEquals("original", target.readText())
        assertEquals(listOf(target), temp.root.listFiles()!!.toList())
    }

    @Test fun diskFullAfterPartialWrite() = checkFailure {
        it.write(42)
        throw IOException("ENOSPC")
    }

    @Test fun encoderReportsFailure() = checkFailure { it.write(42); false }
    @Test fun encoderWritesNothing() = checkFailure { true }

    @Test fun successReplacesOldFile() {
        val target = temp.newFile("page.jpg").apply { writeText("original") }
        assertTrue(writeImage(target) { it.write(42); true })
        assertArrayEquals(byteArrayOf(42), target.readBytes())
        assertEquals(listOf(target), temp.root.listFiles()!!.toList())
    }
}
