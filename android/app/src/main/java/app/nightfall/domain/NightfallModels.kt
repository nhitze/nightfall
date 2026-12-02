package app.nightfall.domain

import kotlinx.serialization.Serializable
import java.util.UUID

@Serializable
enum class SoundKind(
    val title: String,
    val assetFilename: String?,
    val glyph: String,
) {
    WHITE_NOISE("White noise", null, "≋"),
    PINK_NOISE("Pink noise", null, "∿"),
    BROWN_NOISE("Brown noise", null, "〰"),
    RAIN("Rain", "Rain.wav", "☂"),
    OCEAN("Ocean waves", "Ocean.wav", "≈"),
    FAN("Fan", "Fan.wav", "✺"),
    FIREPLACE("Fireplace", "Fireplace.wav", "♨"),
    TRAIN("Train", "Train.wav", "▰"),
    STEAM_TRAIN("Steam Train", "SteamTrain.wav", "☁"),
    WIND("Wind", "Wind.wav", "≋"),
    FOREST("Forest", "Forest.wav", "♧"),
    BIRDSONG("Birdsong", "Birdsong.wav", "✦"),
    FOREST_STREAM("Forest stream", "ForestStream.wav", "≋"),
    CRICKETS("Crickets", "Crickets.wav", "∿"),
    NIGHT_FOREST("Night forest", "NightForest.wav", "☾"),
    ROOF_RAIN("Roof rain", "RoofRain.wav", "☂"),
    BROOK("Brook", "Brook.wav", "◡"),
    SHORE("Shore waves", "Shore.wav", "≈"),
    GRASS_WIND("Grass wind", "GrassWind.wav", "⌁"),
    HEARTH("Hearth", "Hearth.wav", "♨"),
    WATERMILL("Watermill", "Watermill.wav", "☸"),
    OWLS("Owls", "Owls.wav", "◉"),
    DISTANT_STORM("Distant storm", "DistantStorm.wav", "⚡"),
}

@Serializable
data class MixComponent(
    val sound: SoundKind,
    val volume: Float = DEFAULT_COMPONENT_VOLUME,
    val id: String = UUID.randomUUID().toString(),
) {
    init {
        require(volume.isFinite() && volume in 0f..1f) {
            "Sound volume must be between 0 and 1."
        }
    }

    companion object {
        const val DEFAULT_COMPONENT_VOLUME = 0.65f
    }
}

@Serializable
data class SoundMix(
    val name: String,
    val components: List<MixComponent>,
    val id: String = UUID.randomUUID().toString(),
    val isStarterPreset: Boolean = false,
) {
    val displayName: String
        get() = if (components.size == 1) components.first().sound.title else name

    companion object {
        fun single(sound: SoundKind): SoundMix = SoundMix(name = sound.title, components = listOf(MixComponent(sound)))

        private fun preset(
            id: String,
            name: String,
            components: List<MixComponent>,
        ) = SoundMix(name = name, components = components, id = id, isStarterPreset = true)

        val starterPresets =
            listOf(
                preset(
                    "starter-rainy-night",
                    "Rainy Night",
                    listOf(MixComponent(SoundKind.RAIN), MixComponent(SoundKind.BROWN_NOISE, volume = 0.4f)),
                ),
                preset(
                    "starter-quiet-room",
                    "Quiet Room",
                    listOf(MixComponent(SoundKind.FAN), MixComponent(SoundKind.WHITE_NOISE, volume = 0.35f)),
                ),
                preset(
                    "starter-campfire",
                    "Campfire",
                    listOf(MixComponent(SoundKind.FIREPLACE), MixComponent(SoundKind.WIND, volume = 0.35f)),
                ),
                preset(
                    "starter-morning-brook",
                    "Morning Brook",
                    listOf(MixComponent(SoundKind.FOREST_STREAM), MixComponent(SoundKind.BIRDSONG, volume = 0.5f)),
                ),
                preset(
                    "starter-dawn-chorus",
                    "Dawn Chorus",
                    listOf(
                        MixComponent(SoundKind.BIRDSONG),
                        MixComponent(SoundKind.FOREST, volume = 0.45f),
                        MixComponent(SoundKind.PINK_NOISE, volume = 0.25f),
                    ),
                ),
                preset(
                    "starter-creek-and-birds",
                    "Creek and Birds",
                    listOf(MixComponent(SoundKind.BROOK), MixComponent(SoundKind.BIRDSONG, volume = 0.45f)),
                ),
                preset(
                    "starter-roof-rain",
                    "Roof Rain",
                    listOf(MixComponent(SoundKind.ROOF_RAIN), MixComponent(SoundKind.BROWN_NOISE, volume = 0.35f)),
                ),
                preset(
                    "starter-tent-storm",
                    "Tent Storm",
                    listOf(MixComponent(SoundKind.DISTANT_STORM), MixComponent(SoundKind.RAIN, volume = 0.45f)),
                ),
                preset(
                    "starter-quiet-thunder",
                    "Quiet Thunder",
                    listOf(
                        MixComponent(SoundKind.DISTANT_STORM, volume = 0.7f),
                        MixComponent(SoundKind.BROWN_NOISE, volume = 0.4f),
                    ),
                ),
                preset(
                    "starter-dusk-shore",
                    "Dusk Shore",
                    listOf(MixComponent(SoundKind.SHORE), MixComponent(SoundKind.PINK_NOISE, volume = 0.3f)),
                ),
                preset(
                    "starter-waves-and-wind",
                    "Waves and Wind",
                    listOf(MixComponent(SoundKind.SHORE), MixComponent(SoundKind.WIND, volume = 0.35f)),
                ),
                preset(
                    "starter-cricket-field",
                    "Cricket Field",
                    listOf(MixComponent(SoundKind.CRICKETS), MixComponent(SoundKind.NIGHT_FOREST, volume = 0.5f)),
                ),
                preset(
                    "starter-meadow-breeze",
                    "Meadow Breeze",
                    listOf(MixComponent(SoundKind.CRICKETS), MixComponent(SoundKind.GRASS_WIND, volume = 0.5f)),
                ),
                preset(
                    "starter-owl-watch",
                    "Owl Watch",
                    listOf(MixComponent(SoundKind.OWLS), MixComponent(SoundKind.NIGHT_FOREST, volume = 0.55f)),
                ),
                preset(
                    "starter-after-rain",
                    "After Rain",
                    listOf(MixComponent(SoundKind.NIGHT_FOREST), MixComponent(SoundKind.ROOF_RAIN, volume = 0.45f)),
                ),
                preset(
                    "starter-fireside-rain",
                    "Fireside Rain",
                    listOf(MixComponent(SoundKind.HEARTH), MixComponent(SoundKind.ROOF_RAIN, volume = 0.5f)),
                ),
                preset(
                    "starter-fireside-window",
                    "Fireside Window",
                    listOf(MixComponent(SoundKind.HEARTH), MixComponent(SoundKind.RAIN, volume = 0.5f)),
                ),
                preset(
                    "starter-old-mill",
                    "Old Mill",
                    listOf(MixComponent(SoundKind.WATERMILL), MixComponent(SoundKind.BROOK, volume = 0.5f)),
                ),
                preset(
                    "starter-mill-in-the-woods",
                    "Mill in the Woods",
                    listOf(MixComponent(SoundKind.WATERMILL), MixComponent(SoundKind.FOREST, volume = 0.45f)),
                ),
                preset(
                    "starter-tall-grass",
                    "Tall Grass",
                    listOf(
                        MixComponent(SoundKind.GRASS_WIND),
                        MixComponent(SoundKind.CRICKETS, volume = 0.45f),
                        MixComponent(SoundKind.BROWN_NOISE, volume = 0.3f),
                    ),
                ),
                preset(
                    "starter-deep-rest",
                    "Deep Rest",
                    listOf(
                        MixComponent(SoundKind.BROWN_NOISE, volume = 0.5f),
                        MixComponent(SoundKind.OCEAN, volume = 0.45f),
                        MixComponent(SoundKind.RAIN, volume = 0.3f),
                    ),
                ),
                preset(
                    "starter-sleepy-train",
                    "Sleepy Train",
                    listOf(MixComponent(SoundKind.TRAIN), MixComponent(SoundKind.BROWN_NOISE, volume = 0.4f)),
                ),
                preset(
                    "starter-windy-field",
                    "Windy Field",
                    listOf(
                        MixComponent(SoundKind.GRASS_WIND),
                        MixComponent(SoundKind.WIND, volume = 0.4f),
                        MixComponent(SoundKind.PINK_NOISE, volume = 0.25f),
                    ),
                ),
                preset(
                    "starter-forest-floor",
                    "Forest Floor",
                    listOf(
                        MixComponent(SoundKind.FOREST_STREAM),
                        MixComponent(SoundKind.FOREST, volume = 0.5f),
                        MixComponent(SoundKind.NIGHT_FOREST, volume = 0.35f),
                    ),
                ),
            )
    }
}

@Serializable
data class NightfallPreferences(
    val activeMix: SoundMix = SoundMix.single(SoundKind.RAIN),
    val masterVolume: Float = 0.65f,
    val soundVolumes: Map<SoundKind, Float> = emptyMap(),
    val favoriteSoundIds: Set<SoundKind> = emptySet(),
    val favoriteMixes: List<SoundMix> = emptyList(),
    val recentMixes: List<SoundMix> = emptyList(),
    val timerOption: SleepTimerOption = SleepTimerOption.THIRTY_MINUTES,
    val timerDeadlineEpochMillis: Long? = null,
    val hasSeenOnboarding: Boolean = false,
    val nightModeEnabled: Boolean = false,
    val useLightAppearance: Boolean = false,
    val morningHour: Int = 7,
    val scheduledNightMode: NightModeSchedule = NightModeSchedule(),
) {
    companion object {
        val initial = NightfallPreferences()
    }
}

enum class MixValidationFailure {
    EMPTY,
    TOO_MANY_SOUNDS,
    DUPLICATE_SOUND,
}

class MixValidationException(
    val failure: MixValidationFailure,
) : IllegalArgumentException(failure.name)

object MixFactory {
    const val MAXIMUM_SOUNDS = 3

    fun create(
        name: String,
        components: List<MixComponent>,
    ): SoundMix {
        if (components.isEmpty()) {
            throw MixValidationException(MixValidationFailure.EMPTY)
        }
        if (components.size > MAXIMUM_SOUNDS) {
            throw MixValidationException(MixValidationFailure.TOO_MANY_SOUNDS)
        }
        if (components.map(MixComponent::sound).distinct().size != components.size) {
            throw MixValidationException(MixValidationFailure.DUPLICATE_SOUND)
        }

        val cleanName = name.trim().ifEmpty { "My Mix" }
        return SoundMix(name = cleanName, components = components.toList())
    }
}

object MixLibrary {
    const val ACTION_PLAY_MIX = "app.nightfall.action.PLAY_MIX"
    const val EXTRA_MIX_ID = "app.nightfall.extra.MIX_ID"
    const val RAINY_NIGHT_ID = "rainy-night"
    const val QUIET_ROOM_ID = "quiet-room"
    const val CAMPFIRE_ID = "campfire"

    private val starterAliases =
        mapOf(
            "starter-rainy-night" to RAINY_NIGHT_ID,
            "starter-quiet-room" to QUIET_ROOM_ID,
            "starter-campfire" to CAMPFIRE_ID,
        )

    fun findById(
        id: String,
        preferences: NightfallPreferences = NightfallPreferences.initial,
    ): SoundMix? {
        if (id.isBlank()) return null
        val candidates =
            preferences.favoriteMixes +
                preferences.recentMixes +
                listOf(preferences.activeMix) +
                SoundMix.starterPresets
        return candidates.firstOrNull { it.id == id || aliasFor(it) == id }
    }

    private fun aliasFor(mix: SoundMix): String? =
        starterAliases[mix.id]
            ?: when (mix.name) {
                "Rainy Night" -> RAINY_NIGHT_ID
                "Quiet Room" -> QUIET_ROOM_ID
                "Campfire" -> CAMPFIRE_ID
                else -> if (mix.isStarterPreset) slug(mix.name) else null
            }

    private fun slug(name: String): String? =
        name
            .lowercase()
            .replace("&", "and")
            .replace(Regex("[^a-z0-9-]"), "-")
            .replace(Regex("-+"), "-")
            .trim('-')
            .takeIf { it.isNotEmpty() }
}
