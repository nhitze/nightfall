package app.nightfall.domain

import kotlinx.serialization.Serializable
import java.time.Duration
import java.time.Instant
import java.time.LocalTime
import java.time.ZoneId

@Serializable
enum class SleepTimerOption(
    val title: String,
    private val duration: Duration?,
) {
    FIFTEEN_MINUTES("15 minutes", Duration.ofMinutes(15)),
    THIRTY_MINUTES("30 minutes", Duration.ofMinutes(30)),
    FORTY_FIVE_MINUTES("45 minutes", Duration.ofMinutes(45)),
    ONE_HOUR("60 minutes", Duration.ofHours(1)),
    NINETY_MINUTES("90 minutes", Duration.ofMinutes(90)),
    UNTIL_MORNING("Until morning", null),
    ;

    fun deadline(
        from: Instant,
        zone: ZoneId,
        morningHour: Int = 7,
    ): Instant {
        duration?.let { return from.plus(it) }

        val now = from.atZone(zone)
        val hour = morningHour.coerceIn(0, 23)
        var morning = now.toLocalDate().atTime(LocalTime.of(hour, 0)).atZone(zone)
        if (!morning.isAfter(now)) {
            morning = morning.plusDays(1)
        }
        return morning.toInstant()
    }
}

data class FadeInSchedule(
    val durationMillis: Long = 3_000L,
) {
    fun multiplier(elapsedMillis: Long): Float {
        if (durationMillis <= 0) return 1f
        return (elapsedMillis.toFloat() / durationMillis.toFloat()).coerceIn(0f, 1f)
    }
}

@Serializable
data class NightModeSchedule(
    val isEnabled: Boolean = false,
    val startHour: Int = 21,
    val endHour: Int = 7,
) {
    fun isActive(
        at: Instant,
        zone: ZoneId,
    ): Boolean {
        if (!isEnabled || startHour == endHour) return false
        val hour = at.atZone(zone).hour
        return if (startHour < endHour) {
            hour in startHour until endHour
        } else {
            hour >= startHour || hour < endHour
        }
    }
}

data class TimerSnapshot(
    val deadline: Instant?,
) {
    fun remainingAt(now: Instant): Duration? =
        deadline?.let { end ->
            if (end.isAfter(now)) Duration.between(now, end) else Duration.ZERO
        }

    fun fadeMultiplierAt(
        now: Instant,
        fadeDuration: Duration = Duration.ofMinutes(5),
    ): Float {
        require(!fadeDuration.isNegative && !fadeDuration.isZero) {
            "Fade duration must be positive."
        }

        val remaining = remainingAt(now) ?: return 1f
        if (remaining.isZero) return 0f
        if (remaining >= fadeDuration) return 1f
        return remaining.toMillis().toFloat() / fadeDuration.toMillis()
    }
}
