package com.example

import androidx.compose.runtime.MutableState
import com.example.docscan.engine.*
import com.example.docscan.model.*
import java.io.File
import org.junit.Assert.*
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [36])
class ScanRecoveryTest {
    @Test fun replacedFacesAreRetiredOnlyAfterSuccessfulManifestCommit() {
        val context = androidx.test.core.app.ApplicationProvider.getApplicationContext<android.content.Context>()
        val dir = IdCardSessionRepository.sessionDir(context)
        fun image(name: String) = File(dir, name).apply { writeText(name) }.absolutePath
        fun face(id: String) = IdCardFaceData(id, image("${id}_raw.jpg"), image("${id}_card.jpg"), null)
        val old = face("old")
        val retained = face("retained")
        val replacement = face("replacement")
        val store = ScanDraftStore(context)
        val original = ScanDraft(emptyList(), 0, old, retained, IdCardA4Config(), true)
        val next = original.copy(front = retained, back = replacement)
        store.save(original)
        // Prevent AtomicFile from opening its staging stream.
        val blocked = File(dir, "draft-v1.json.new").apply { mkdir() }
        val marker = File(blocked, "blocked").apply { writeText("blocked") }
        try {
            assertTrue(runCatching { store.save(next) }.isFailure)
            assertEquals(original, ScanDraftStore(context).load())
            assertTrue(File(old.rawImagePath).isFile)
            assertTrue(File(old.processedImagePath).isFile)
        } finally {
            marker.delete()
            blocked.delete()
        }
        store.save(next)
        assertEquals(next, ScanDraftStore(context).load())
        assertFalse(File(old.rawImagePath).exists())
        assertFalse(File(old.processedImagePath).exists())
        for (face in listOf(retained, replacement)) {
            assertTrue(File(face.rawImagePath).isFile)
            assertTrue(File(face.processedImagePath).isFile)
        }
    }

    @Test fun damagedCardDoesNotBlockBatchRecovery() = verifyIsolation(damageCard = true)
    @Test fun damagedBatchDoesNotBlockCardRecovery() = verifyIsolation(damageCard = false)

    private fun verifyIsolation(damageCard: Boolean) {
        val context = androidx.test.core.app.ApplicationProvider.getApplicationContext<android.content.Context>()
        val batchDir = BatchSessionRepository.sessionDir(context)
        val cardDir = IdCardSessionRepository.sessionDir(context)
        fun image(dir: File, name: String) = File(dir, name).apply { writeText(name) }.absolutePath
        val page = BatchPage("a", image(batchDir, "a_raw.jpg"), image(batchDir, "a_proc.jpg"), null)
        val face = IdCardFaceData("b", image(cardDir, "b_raw.jpg"), image(cardDir, "b_card.jpg"), null)
        ScanDraftStore(context).save(ScanDraft(listOf(page), 0, face, null, IdCardA4Config(), false))
        val broken = File(if (damageCard) cardDir else batchDir, "draft-v1.json")
        broken.writeText("{")
        val controller = Robolectric.buildActivity(MainActivity::class.java).create().start().resume()
        val field = if (damageCard) "batchPagesState" else "idCardFrontState"
        val original: Any = if (damageCard) listOf(page) else face
        val edited: Any = if (damageCard) listOf(page.copy(rotationDegrees = 90)) else face.copy(rotationDegrees = 90)
        assertEquals(original, controller.get().state(field).value)
        controller.get().state(field).value = edited
        controller.recreate()
        assertEquals(edited, controller.get().state(field).value)
        assertEquals("{", broken.readText())
        val replacement = if (damageCard) "idCardFrontState" else "batchPagesState"
        val value: Any = if (damageCard) face else listOf(page)
        controller.get().state(replacement).value = value
        controller.recreate()
        assertEquals(value, controller.get().state(replacement).value)
        controller.pause().stop().destroy()
    }

    @Suppress("UNCHECKED_CAST")
    private fun MainActivity.state(name: String) =
        MainActivity::class.java.getDeclaredField(name).apply { isAccessible = true }
            .get(this) as MutableState<Any?>

    @Test fun newActivityRecoversBothDraftsWithoutSavedInstanceState() {
        val controller = Robolectric.buildActivity(MainActivity::class.java).create().start().resume()
        val original = controller.get()
        val quad = DocumentQuad(PointF2(1f, 2f), PointF2(32f, 1f), PointF2(34f, 51f),
            PointF2(3f, 54f), 0.81f, SideScores(.1f, .2f, .3f, .4f))
        fun image(dir: File, name: String) = File(dir, name).apply { writeText(name) }.absolutePath
        val pages = listOf("b", "a").map { id ->
            val dir = BatchSessionRepository.sessionDir(original)
            BatchPage(id, image(dir, "${id}_raw.jpg"), image(dir, "${id}_proc.jpg"),
                if (id == "a") quad else null, false, false, 90, ScanFilterMode.BLACK_WHITE, 42)
        }
        val faces = listOf("y", "x").map { id ->
            val dir = IdCardSessionRepository.sessionDir(original)
            IdCardFaceData(id, image(dir, "${id}_raw.jpg"), image(dir, "${id}_card.jpg"), quad, 270)
        }
        val expected = mapOf("batchPagesState" to pages, "batchSelectedIndexState" to 1,
            "idCardFrontState" to faces[0], "idCardBackState" to faces[1],
            "idCardConfigState" to IdCardA4Config(scalePercent = 91f, filterMode = ScanFilterMode.GRAYSCALE))
        expected.forEach { (field, value) -> original.state(field).value = value }
        controller.recreate()
        expected.forEach { (field, value) -> assertEquals(field, value, controller.get().state(field).value) }
        controller.pause().stop().destroy()
        original.cacheDir.listFiles()?.filter { it.name in setOf("batch_pages", "id_card_session") }
            ?.forEach { it.deleteRecursively() }
        val fresh = Robolectric.buildActivity(MainActivity::class.java).create()
        expected.forEach { (field, value) -> assertEquals(field, value, fresh.get().state(field).value) }
        (pages.map { it.rawImagePath } + faces.map { it.processedImagePath }).forEach {
            assertTrue(File(it).isFile)
        }
        fresh.destroy()
    }
}
