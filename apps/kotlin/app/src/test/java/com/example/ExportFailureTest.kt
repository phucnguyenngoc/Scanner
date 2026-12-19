package com.example

import android.os.Looper
import androidx.compose.runtime.MutableState
import com.example.docscan.engine.*
import com.example.docscan.model.*
import java.awt.image.BufferedImage
import java.io.File
import java.util.concurrent.ExecutorService
import java.util.concurrent.TimeUnit
import javax.imageio.ImageIO
import org.junit.Assert.*
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.shadows.ShadowToast

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36])
class ExportFailureTest {
    @Test fun failedEditKeepsFilterAndReportsWriteError() {
        val controller = Robolectric.buildActivity(MainActivity::class.java).create()
        val activity = controller.get()
        fun field(name: String) = MainActivity::class.java.getDeclaredField(name)
            .apply { isAccessible = true }.get(activity)
        val dir = BatchSessionRepository.sessionDir(activity)
        val raw = File(dir, "raw.jpg")
        ImageIO.write(BufferedImage(96, 60, BufferedImage.TYPE_INT_RGB), "jpg", raw)
        // A regular file cannot hold a child. Opening the temporary output must fail.
        val page = BatchPage("a", raw.path, File(raw, "out.jpg").path, null, forceA4 = false)
        @Suppress("UNCHECKED_CAST")
        val pages = field("batchPagesState") as MutableState<List<BatchPage>>
        pages.value = listOf(page)
        val edit: (BatchPage) -> BatchPage = { it.copy(filterMode = ScanFilterMode.ORIGINAL) }
        MainActivity::class.java.getDeclaredMethod("updateBatchPageAsync", Int::class.javaPrimitiveType,
            Function1::class.java).apply { isAccessible = true }.invoke(activity, 0, edit)
        (field("executor") as ExecutorService).submit {}.get(30, TimeUnit.SECONDS)
        shadowOf(Looper.getMainLooper()).idle()
        assertEquals(listOf(page), pages.value)
        assertEquals(activity.getString(R.string.status_saved_fail), ShadowToast.getTextOfLatestToast())
        controller.destroy()
    }

    @Test fun batchSurvivesFailedCopy() = verifyFailure(false)
    @Test fun cardSurvivesFailedCopy() = verifyFailure(true)

    @Test fun missingBackAbortsBeforeWritingCardPdf() = verifyFailure(true, missingBack = true)

    private fun verifyFailure(card: Boolean, missingBack: Boolean = false) {
        val controller = Robolectric.buildActivity(MainActivity::class.java).create()
        val activity = controller.get()
        fun field(name: String) = MainActivity::class.java.getDeclaredField(name)
            .apply { isAccessible = true }.get(activity)
        @Suppress("UNCHECKED_CAST")
        fun state(name: String) = field(name) as MutableState<Any?>
        val dir = if (card) IdCardSessionRepository.sessionDir(activity)
            else BatchSessionRepository.sessionDir(activity)
        val image = File(dir, "scan.jpg")
        ImageIO.write(BufferedImage(96, 60, BufferedImage.TYPE_INT_RGB), "jpg", image)
        val draft = state(if (card) "idCardFrontState" else "batchPagesState")
        val original = if (card) IdCardFaceData("a", image.path, image.path, null, 0)
            else listOf(BatchPage("a", image.path, image.path, null))
        draft.value = original
        if (missingBack) {
            state("idCardBackState").value = IdCardFaceData("b", image.path, File(dir, "missing.jpg").path, null)
        }
        // Make the library unwritable while leaving the PDF cache writable.
        val library = File(activity.filesDir, "recent_pdfs")
        if (library.isDirectory) assertTrue(library.delete())
        library.writeText("blocked")
        val method = if (card) "exportIdCardA4ToPdf" else "exportBatchToPdfReader"
        MainActivity::class.java.getDeclaredMethod(method, String::class.java)
            .apply { isAccessible = true }.invoke(activity, "retry.pdf")
        (field("executor") as ExecutorService).submit {}.get(30, TimeUnit.SECONDS)
        shadowOf(Looper.getMainLooper()).idle()
        val cache = File(activity.cacheDir, "pdfs/retry.pdf")
        if (missingBack) {
            assertFalse(cache.exists())
            assertNotNull(state("idCardBackState").value)
        } else assertTrue(cache.length() > 0)
        assertEquals(original, draft.value)
        assertTrue(image.isFile)
        assertEquals(false, state(if (card) "idCardBusyState" else "batchBusyState").value)
        assertEquals(activity.getString(R.string.status_pdf_saved_fail), ShadowToast.getTextOfLatestToast())
        controller.destroy()
    }
}
