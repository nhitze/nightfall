package app.nightfall.domain

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.Instant
import java.time.ZoneOffset

class SleepFriendlyExtrasTest {
    @Test
    fun fadeInRampsFromSilenceToFullVolumeAndStaysThere() {
        val schedule = FadeInSchedule(durationMillis = 3_000L)

        assertEquals(0f, schedule.multiplier(-100L), 0.001f)
        assertEquals(0f, schedule.multiplier(0L), 0.001f)
        assertEquals(0.5f, schedule.multiplier(1_500L), 0.001f)
        assertEquals(1f, schedule.multiplier(3_000L), 0.001f)
        assertEquals(1f, schedule.multiplier(30_000L), 0.001f)
    }

    @Test
    fun nightModeScheduleHandlesOvernightAndDaytimeRanges() {
        val overnight = NightModeSchedule(isEnabled = true, startHour = 21, endHour = 7)
        val daytime = NightModeSchedule(isEnabled = true, startHour = 9, endHour = 17)
        val at = { hour: Int -> Instant.parse("2026-01-01T%02d:00:00Z".format(hour)) }

        assertTrue(overnight.isActive(at(22), ZoneOffset.UTC))
        assertTrue(overnight.isActive(at(3), ZoneOffset.UTC))
        assertFalse(overnight.isActive(at(12), ZoneOffset.UTC))
        assertTrue(daytime.isActive(at(10), ZoneOffset.UTC))
        assertFalse(daytime.isActive(at(20), ZoneOffset.UTC))
        assertFalse(NightModeSchedule().isActive(at(22), ZoneOffset.UTC))
    }

    @Test
    fun untilMorningUsesTheConfiguredHour() {
        val start = Instant.parse("2026-01-01T22:00:00Z")

        assertEquals(
            Instant.parse("2026-01-02T06:00:00Z"),
            SleepTimerOption.UNTIL_MORNING.deadline(start, ZoneOffset.UTC, morningHour = 6),
        )
    }

    @Test
    fun fifteenMoreMinutesStartsAtTheCurrentTime() {
        val now = Instant.parse("2026-01-01T22:00:00Z")

        assertEquals(
            now.plusSeconds(15 * 60),
            SleepTimerOption.FIFTEEN_MINUTES.deadline(now, ZoneOffset.UTC),
        )
    }
}
