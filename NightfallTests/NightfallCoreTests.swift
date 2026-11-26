import XCTest
@testable import Nightfall

final class MixCreationTests: XCTestCase {
    func testItCreatesMixesWithUpToThreeDistinctSounds() throws {
        let mix = try MixFactory.make(
            name: "  Soft rain  ",
            components: [
                MixComponent(sound: .rain),
                MixComponent(sound: .brownNoise),
                MixComponent(sound: .wind)
            ]
        )

        XCTAssertEqual(mix.name, "Soft rain")
        XCTAssertEqual(mix.components.count, 3)
    }

    func testItRejectsEmptyOversizedAndDuplicateMixes() {
        XCTAssertThrowsError(try MixFactory.make(name: "", components: [])) {
            XCTAssertEqual($0 as? MixValidationError, .empty)
        }
        XCTAssertThrowsError(try MixFactory.make(
            name: "Too much",
            components: [
                MixComponent(sound: .rain),
                MixComponent(sound: .wind),
                MixComponent(sound: .fan),
                MixComponent(sound: .forest)
            ]
        )) {
            XCTAssertEqual($0 as? MixValidationError, .tooManySounds)
        }
        XCTAssertThrowsError(try MixFactory.make(
            name: "Duplicate",
            components: [MixComponent(sound: .rain), MixComponent(sound: .rain)]
        )) {
            XCTAssertEqual($0 as? MixValidationError, .duplicateSound)
        }
    }
}

final class SoundCatalogTests: XCTestCase {
    func testExpandedCatalogAndPresetLibraryAreInternallyConsistent() throws {
        XCTAssertEqual(SoundKind.all.count, 22)
        XCTAssertEqual(Set(SoundKind.all.map(\.rawValue)).count, SoundKind.all.count)
        XCTAssertEqual(SoundKind.all.compactMap(\.bundledFilename).count, 19)
        XCTAssertEqual(SoundMix.starterPresets.count, 24)
        XCTAssertEqual(Set(SoundMix.starterPresets.map(\.id)).count, 24)
        XCTAssertEqual(Set(SoundMix.starterPresets.map(\.name)).count, 24)

        for mix in SoundMix.starterPresets {
            let validated = try MixFactory.make(name: mix.name, components: mix.components)
            XCTAssertEqual(validated.name, mix.name)
        }

        for filename in SoundKind.all.compactMap(\.bundledFilename) {
            let resource = filename.replacingOccurrences(of: ".wav", with: "")
            XCTAssertNotNil(
                Bundle.main.url(forResource: resource, withExtension: "wav"),
                "Missing bundled asset \(filename)"
            )
        }
    }
}

final class VolumeCalculationTests: XCTestCase {
    func testItCombinesMasterSoundAndFadeVolumesAndClampsInputs() {
        XCTAssertEqual(AudioVolume.output(master: 0.5, sound: 0.4, fade: 0.5), 0.1, accuracy: 0.0001)
        XCTAssertEqual(AudioVolume.output(master: 2, sound: -1), 0)
        XCTAssertEqual(AudioVolume.output(master: 2, sound: 2), 1)
    }
}

final class TimerCountdownTests: XCTestCase {
    func testItCountsDownAndFadesDuringTheFinalFiveMinutes() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let deadline = start.addingTimeInterval(10 * 60)
        let timer = TimerSnapshot(deadline: deadline)

        XCTAssertEqual(timer.remaining(at: start) ?? -1, 600, accuracy: 0.001)
        XCTAssertEqual(timer.fadeMultiplier(at: deadline.addingTimeInterval(-150)), 0.5, accuracy: 0.001)
        XCTAssertEqual(timer.fadeMultiplier(at: deadline), 0)
        XCTAssertEqual(timer.remaining(at: deadline) ?? -1, 0, accuracy: 0.001)
    }
}

final class FadeInScheduleTests: XCTestCase {
    func testItRampsFromSilenceToFullVolumeAndStaysThere() {
        let schedule = FadeInSchedule(duration: 3)

        XCTAssertEqual(schedule.multiplier(elapsed: 0), 0)
        XCTAssertEqual(schedule.multiplier(elapsed: -1), 0)
        XCTAssertEqual(schedule.multiplier(elapsed: 1.5), 0.5, accuracy: 0.001)
        XCTAssertEqual(schedule.multiplier(elapsed: 3), 1)
        XCTAssertEqual(schedule.multiplier(elapsed: 30), 1)
    }
}

final class NightModeScheduleTests: XCTestCase {
    func testItHandlesOvernightAndDaytimeRanges() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let at = { (hour: Int) in
            calendar.date(from: DateComponents(year: 2026, month: 1, day: 1, hour: hour))!
        }
        let overnight = NightModeSchedule(isEnabled: true, startHour: 21, endHour: 7)
        let daytime = NightModeSchedule(isEnabled: true, startHour: 9, endHour: 17)

        XCTAssertTrue(overnight.isActive(at: at(22), calendar: calendar))
        XCTAssertTrue(overnight.isActive(at: at(3), calendar: calendar))
        XCTAssertFalse(overnight.isActive(at: at(12), calendar: calendar))
        XCTAssertTrue(daytime.isActive(at: at(10), calendar: calendar))
        XCTAssertFalse(daytime.isActive(at: at(20), calendar: calendar))
        XCTAssertFalse(
            NightModeSchedule(isEnabled: false, startHour: 21, endHour: 7)
                .isActive(at: at(22), calendar: calendar)
        )
    }
}

final class MorningTimerTests: XCTestCase {
    func testUntilMorningUsesTheConfiguredHour() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let start = calendar.date(from: DateComponents(year: 2026, month: 1, day: 1, hour: 22))!
        let deadline = SleepTimerOption.untilMorning.deadline(
            from: start,
            calendar: calendar,
            morningHour: 6
        )

        XCTAssertEqual(calendar.component(.hour, from: deadline), 6)
        XCTAssertEqual(deadline.timeIntervalSince(start), 8 * 60 * 60, accuracy: 1)
    }

    func testFifteenMoreMinutesStartsAtTheCurrentTime() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        XCTAssertEqual(
            SleepTimerOption.fifteenMinutes.deadline(from: now),
            now.addingTimeInterval(15 * 60)
        )
    }
}

final class QuickLaunchTests: XCTestCase {
    func testItFindsStarterPresetsByShortcutIdentifier() {
        XCTAssertEqual(MixLibrary.findById("rainy-night")?.name, "Rainy Night")
        XCTAssertEqual(MixLibrary.findById("quiet-room")?.name, "Quiet Room")
        XCTAssertEqual(MixLibrary.findById("campfire")?.name, "Campfire")
        XCTAssertEqual(MixLibrary.findById("morning-brook")?.name, "Morning Brook")
        XCTAssertEqual(MixLibrary.findById("forest-floor")?.name, "Forest Floor")
        XCTAssertNil(MixLibrary.findById("unknown"))
    }

    func testItAlsoFindsSavedMixesByIdentifier() {
        var preferences = NightfallPreferences.initial
        let saved = SoundMix(name: "Bedtime", components: [MixComponent(sound: .ocean)])
        preferences.favoriteMixes = [saved]

        XCTAssertEqual(MixLibrary.findById(saved.id.uuidString, in: preferences)?.name, "Bedtime")
    }

    func testItParsesShortcutURLsFromPathOrQuery() {
        XCTAssertEqual(
            QuickLaunch.mixID(from: URL(string: "nightfall://play/rainy-night")!),
            "rainy-night"
        )
        XCTAssertEqual(
            QuickLaunch.mixID(from: URL(string: "nightfall://play?mix=campfire")!),
            "campfire"
        )
    }

    func testItRejectsForeignAndIncompleteShortcutURLs() {
        XCTAssertNil(QuickLaunch.mixID(from: URL(string: "https://example.com/play/rainy-night")!))
        XCTAssertNil(QuickLaunch.mixID(from: URL(string: "nightfall://play")!))
        XCTAssertNil(QuickLaunch.mixID(from: URL(string: "nightfall://play?mix=")!))
    }
}

final class PersistenceRoundTripTests: XCTestCase {
    func testItPersistsPreferencesLocallyAndReadsThemBack() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("NightfallTests-\(UUID().uuidString)", isDirectory: true)
        let fileURL = directory.appendingPathComponent("preferences.json")
        defer { try? FileManager.default.removeItem(at: directory) }

        let persistence = JSONPersistenceService(fileURL: fileURL)
        var expected = NightfallPreferences.initial
        expected.activeMix = SoundMix(
            name: "Rainy Night",
            components: [MixComponent(sound: .rain), MixComponent(sound: .brownNoise)]
        )
        expected.masterVolume = 0.37
        expected.soundVolumes[SoundKind.rain.id] = 0.22
        expected.favoriteSoundIDs.insert(SoundKind.forest.id)
        expected.favoriteMixes = [SoundMix.starterPresets[0]]
        expected.timerOption = .ninetyMinutes
        expected.timerDeadline = Date(timeIntervalSince1970: 1_800_000_300)
        expected.hasSeenOnboarding = true
        expected.nightModeEnabled = true
        expected.morningHour = 6
        expected.scheduledNightMode = NightModeSchedule(isEnabled: true, startHour: 22, endHour: 6)

        try persistence.save(expected)

        XCTAssertEqual(persistence.load(), expected)
    }
}
