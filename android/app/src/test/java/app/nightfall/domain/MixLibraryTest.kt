package app.nightfall.domain

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class MixLibraryTest {
    @Test
    fun findsStarterPresetsByShortcutId() {
        assertEquals("Rainy Night", MixLibrary.findById("rainy-night")?.name)
        assertEquals("Quiet Room", MixLibrary.findById("quiet-room")?.name)
        assertEquals("Campfire", MixLibrary.findById("campfire")?.name)
        assertNull(MixLibrary.findById("unknown"))
    }

    @Test
    fun findsSavedMixesById() {
        val saved = SoundMix(name = "Bedtime", components = listOf(MixComponent(SoundKind.OCEAN)))
        val preferences = NightfallPreferences.initial.copy(favoriteMixes = listOf(saved))

        assertEquals("Bedtime", MixLibrary.findById(saved.id, preferences)?.name)
    }

    @Test
    fun findsNewStarterPresetsByGeneratedAlias() {
        assertEquals("Morning Brook", MixLibrary.findById("morning-brook")?.name)
        assertEquals("Forest Floor", MixLibrary.findById("forest-floor")?.name)
    }

    @Test
    fun expandedCatalogAndPresetLibraryAreInternallyConsistent() {
        assertEquals(23, SoundKind.entries.size)
        assertEquals(20, SoundKind.entries.count { it.assetFilename != null })
        assertEquals(24, SoundMix.starterPresets.size)
        assertEquals(24, SoundMix.starterPresets.map { it.id }.toSet().size)
        assertEquals(24, SoundMix.starterPresets.map { it.name }.toSet().size)

        SoundMix.starterPresets.forEach { mix ->
            assertFalse(mix.components.isEmpty())
            assertTrue(mix.components.size <= MixFactory.MAXIMUM_SOUNDS)
            assertEquals(mix.components.size, mix.components.map { it.sound }.toSet().size)
        }
    }

    @Test
    fun shortcutIdConstantsMatchStaticShortcuts() {
        assertEquals("rainy-night", MixLibrary.RAINY_NIGHT_ID)
        assertEquals("quiet-room", MixLibrary.QUIET_ROOM_ID)
        assertEquals("campfire", MixLibrary.CAMPFIRE_ID)
    }
}
