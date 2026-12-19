package com.example.docscan

import android.content.Context
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import androidx.test.core.app.ApplicationProvider
import com.example.docscan.engine.RecentPdfRepository
import com.example.docscan.ui.visiblePdfs
import java.io.File
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.Implementation
import org.robolectric.annotation.Implements

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36], shadows = [RecentPdfRepositoryTest.OnePageRenderer::class])
class RecentPdfRepositoryTest {
    // Exercise actual file copies and index reloads independently of native PDF rendering.
    @Implements(PdfRenderer::class)
    class OnePageRenderer {
        @Implementation
        fun __constructor__(descriptor: ParcelFileDescriptor) { descriptor.close() }

        @Implementation
        fun getPageCount() = 1

        @Implementation
        fun close() = Unit
    }

    @Test
    fun unreadableIndexRejectsSaveAndDeleteWithoutReplacingLibrary() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val source = File(context.cacheDir, "scan.pdf").apply { writeText("original") }
        val original = checkNotNull(RecentPdfRepository.saveScannedPdf(context, source, true))
        val library = File(context.filesDir, "recent_pdfs")
        val index = File(library, "recent_index.json")
        val damaged = index.readText().dropLast(1)
        index.writeText(damaged)
        source.writeText("replacement")

        assertNull(RecentPdfRepository.saveScannedPdf(context, source, true))
        assertEquals(damaged, index.readText())
        assertNull(RecentPdfRepository.delete(context, original.id))
        assertEquals(damaged, index.readText())
        assertEquals(listOf(File(original.filePath)), library.listFiles()?.filter { it.extension == "pdf" })
        assertEquals("original", File(original.filePath).readText())
    }

    @Test
    fun addingDocument26RetainsTheFirstDocumentAndItsOriginalContents() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val source = File(context.cacheDir, "scan.pdf")
        val saved = (1..26).map { index ->
            source.writeText("document $index")
            checkNotNull(RecentPdfRepository.saveScannedPdf(context, source, true, customDisplayName = "scan-$index"))
        }

        val library = RecentPdfRepository.loadAll(context)
        assertEquals(saved.reversed(), library)
        assertEquals("document 1", File(library.last().filePath).readText())
        assertEquals(saved.reversed().take(25), visiblePdfs(library, "", showAll = false))
        assertEquals(saved.reversed(), visiblePdfs(library, "", showAll = true))
        assertEquals(listOf(saved.first()), visiblePdfs(library, "SCAN-1.pdf", showAll = false))
    }
}
