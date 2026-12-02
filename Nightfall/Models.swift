import Foundation

enum SoundKind: String, Codable, CaseIterable, Identifiable {
    case whiteNoise
    case pinkNoise
    case brownNoise
    case rain
    case ocean
    case fan
    case fireplace
    case train
    case steamTrain
    case wind
    case forest
    case birdsong
    case forestStream
    case crickets
    case nightForest
    case roofRain
    case brook
    case shore
    case grassWind
    case hearth
    case watermill
    case owls
    case distantStorm

    var id: String { rawValue }

    var name: String {
        switch self {
        case .whiteNoise: "White noise"
        case .pinkNoise: "Pink noise"
        case .brownNoise: "Brown noise"
        case .rain: "Rain"
        case .ocean: "Ocean waves"
        case .fan: "Fan"
        case .fireplace: "Fireplace"
        case .train: "Train"
        case .steamTrain: "Steam Train"
        case .wind: "Wind"
        case .forest: "Forest"
        case .birdsong: "Birdsong"
        case .forestStream: "Forest stream"
        case .crickets: "Crickets"
        case .nightForest: "Night forest"
        case .roofRain: "Roof rain"
        case .brook: "Brook"
        case .shore: "Shore waves"
        case .grassWind: "Grass wind"
        case .hearth: "Hearth"
        case .watermill: "Watermill"
        case .owls: "Owls"
        case .distantStorm: "Distant storm"
        }
    }

    var symbol: String {
        switch self {
        case .whiteNoise: "waveform"
        case .pinkNoise: "waveform.path"
        case .brownNoise: "waveform.path.ecg"
        case .rain: "cloud.rain.fill"
        case .ocean: "water.waves"
        case .fan: "fanblades.fill"
        case .fireplace: "flame.fill"
        case .train: "tram.fill"
        case .steamTrain: "smoke.fill"
        case .wind: "wind"
        case .forest: "tree.fill"
        case .birdsong: "bird.fill"
        case .forestStream: "water.waves"
        case .crickets: "waveform.path.ecg"
        case .nightForest: "moon.stars.fill"
        case .roofRain: "cloud.rain.fill"
        case .brook: "drop.fill"
        case .shore: "water.waves"
        case .grassWind: "wind"
        case .hearth: "flame.fill"
        case .watermill: "gearshape.fill"
        case .owls: "eye.fill"
        case .distantStorm: "cloud.bolt.fill"
        }
    }

    var bundledFilename: String? {
        switch self {
        case .whiteNoise, .pinkNoise, .brownNoise:
            nil
        case .rain: "Rain.wav"
        case .ocean: "Ocean.wav"
        case .fan: "Fan.wav"
        case .fireplace: "Fireplace.wav"
        case .train: "Train.wav"
        case .steamTrain: "SteamTrain.wav"
        case .wind: "Wind.wav"
        case .forest: "Forest.wav"
        case .birdsong: "Birdsong.wav"
        case .forestStream: "ForestStream.wav"
        case .crickets: "Crickets.wav"
        case .nightForest: "NightForest.wav"
        case .roofRain: "RoofRain.wav"
        case .brook: "Brook.wav"
        case .shore: "Shore.wav"
        case .grassWind: "GrassWind.wav"
        case .hearth: "Hearth.wav"
        case .watermill: "Watermill.wav"
        case .owls: "Owls.wav"
        case .distantStorm: "DistantStorm.wav"
        }
    }

    static let all: [SoundKind] = [
        .whiteNoise, .pinkNoise, .brownNoise, .rain, .ocean,
        .fan, .fireplace, .train, .steamTrain, .wind, .forest,
        .birdsong, .forestStream, .crickets, .nightForest,
        .roofRain, .brook, .shore, .grassWind, .hearth,
        .watermill, .owls, .distantStorm
    ]
}

struct MixComponent: Codable, Equatable, Identifiable {
    var id: UUID
    var sound: SoundKind
    var volume: Float

    init(id: UUID = UUID(), sound: SoundKind, volume: Float = 0.65) {
        self.id = id
        self.sound = sound
        self.volume = min(max(volume, 0), 1)
    }
}

struct SoundMix: Codable, Equatable, Identifiable {
    var id: UUID
    var name: String
    var components: [MixComponent]
    var isStarterPreset: Bool

    init(id: UUID = UUID(), name: String, components: [MixComponent], isStarterPreset: Bool = false) {
        self.id = id
        self.name = name
        self.components = components
        self.isStarterPreset = isStarterPreset
    }

    static func single(_ sound: SoundKind) -> SoundMix {
        SoundMix(name: sound.name, components: [MixComponent(sound: sound)])
    }

    private static func preset(
        _ suffix: String,
        name: String,
        components: [MixComponent]
    ) -> SoundMix {
        SoundMix(
            id: UUID(uuidString: "00000000-0000-4000-8000-\(suffix)")!,
            name: name,
            components: components,
            isStarterPreset: true
        )
    }

    static let starterPresets: [SoundMix] = [
        preset(
            "000000000001",
            name: "Rainy Night",
            components: [MixComponent(sound: .rain), MixComponent(sound: .brownNoise, volume: 0.4)]
        ),
        preset(
            "000000000002",
            name: "Quiet Room",
            components: [MixComponent(sound: .fan), MixComponent(sound: .whiteNoise, volume: 0.35)]
        ),
        preset(
            "000000000003",
            name: "Campfire",
            components: [MixComponent(sound: .fireplace), MixComponent(sound: .wind, volume: 0.35)]
        ),
        preset(
            "000000000004",
            name: "Morning Brook",
            components: [MixComponent(sound: .forestStream), MixComponent(sound: .birdsong, volume: 0.5)]
        ),
        preset(
            "000000000005",
            name: "Dawn Chorus",
            components: [
                MixComponent(sound: .birdsong),
                MixComponent(sound: .forest, volume: 0.45),
                MixComponent(sound: .pinkNoise, volume: 0.25)
            ]
        ),
        preset(
            "000000000006",
            name: "Creek and Birds",
            components: [MixComponent(sound: .brook), MixComponent(sound: .birdsong, volume: 0.45)]
        ),
        preset(
            "000000000007",
            name: "Roof Rain",
            components: [MixComponent(sound: .roofRain), MixComponent(sound: .brownNoise, volume: 0.35)]
        ),
        preset(
            "000000000008",
            name: "Tent Storm",
            components: [MixComponent(sound: .distantStorm), MixComponent(sound: .rain, volume: 0.45)]
        ),
        preset(
            "000000000009",
            name: "Quiet Thunder",
            components: [MixComponent(sound: .distantStorm, volume: 0.7), MixComponent(sound: .brownNoise, volume: 0.4)]
        ),
        preset(
            "00000000000A",
            name: "Dusk Shore",
            components: [MixComponent(sound: .shore), MixComponent(sound: .pinkNoise, volume: 0.3)]
        ),
        preset(
            "00000000000B",
            name: "Waves and Wind",
            components: [MixComponent(sound: .shore), MixComponent(sound: .wind, volume: 0.35)]
        ),
        preset(
            "00000000000C",
            name: "Cricket Field",
            components: [MixComponent(sound: .crickets), MixComponent(sound: .nightForest, volume: 0.5)]
        ),
        preset(
            "00000000000D",
            name: "Meadow Breeze",
            components: [MixComponent(sound: .crickets), MixComponent(sound: .grassWind, volume: 0.5)]
        ),
        preset(
            "00000000000E",
            name: "Owl Watch",
            components: [MixComponent(sound: .owls), MixComponent(sound: .nightForest, volume: 0.55)]
        ),
        preset(
            "00000000000F",
            name: "After Rain",
            components: [MixComponent(sound: .nightForest), MixComponent(sound: .roofRain, volume: 0.45)]
        ),
        preset(
            "000000000010",
            name: "Fireside Rain",
            components: [MixComponent(sound: .hearth), MixComponent(sound: .roofRain, volume: 0.5)]
        ),
        preset(
            "000000000011",
            name: "Fireside Window",
            components: [MixComponent(sound: .hearth), MixComponent(sound: .rain, volume: 0.5)]
        ),
        preset(
            "000000000012",
            name: "Old Mill",
            components: [MixComponent(sound: .watermill), MixComponent(sound: .brook, volume: 0.5)]
        ),
        preset(
            "000000000013",
            name: "Mill in the Woods",
            components: [MixComponent(sound: .watermill), MixComponent(sound: .forest, volume: 0.45)]
        ),
        preset(
            "000000000014",
            name: "Tall Grass",
            components: [
                MixComponent(sound: .grassWind),
                MixComponent(sound: .crickets, volume: 0.45),
                MixComponent(sound: .brownNoise, volume: 0.3)
            ]
        ),
        preset(
            "000000000015",
            name: "Deep Rest",
            components: [
                MixComponent(sound: .brownNoise, volume: 0.5),
                MixComponent(sound: .ocean, volume: 0.45),
                MixComponent(sound: .rain, volume: 0.3)
            ]
        ),
        preset(
            "000000000016",
            name: "Sleepy Train",
            components: [MixComponent(sound: .train), MixComponent(sound: .brownNoise, volume: 0.4)]
        ),
        preset(
            "000000000017",
            name: "Windy Field",
            components: [
                MixComponent(sound: .grassWind),
                MixComponent(sound: .wind, volume: 0.4),
                MixComponent(sound: .pinkNoise, volume: 0.25)
            ]
        ),
        preset(
            "000000000018",
            name: "Forest Floor",
            components: [
                MixComponent(sound: .forestStream),
                MixComponent(sound: .forest, volume: 0.5),
                MixComponent(sound: .nightForest, volume: 0.35)
            ]
        )
    ]

    var displayName: String {
        components.count == 1 ? (components.first?.sound.name ?? name) : name
    }
}

enum MixValidationError: Error, Equatable {
    case empty
    case tooManySounds
    case duplicateSound
}

enum MixFactory {
    static let maximumSounds = 3

    static func make(name: String, components: [MixComponent]) throws -> SoundMix {
        guard !components.isEmpty else { throw MixValidationError.empty }
        guard components.count <= maximumSounds else { throw MixValidationError.tooManySounds }
        guard Set(components.map(\.sound)).count == components.count else {
            throw MixValidationError.duplicateSound
        }

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return SoundMix(name: trimmedName.isEmpty ? "My Mix" : trimmedName, components: components)
    }
}

enum MixLibrary {
    static let rainyNightID = "rainy-night"
    static let quietRoomID = "quiet-room"
    static let campfireID = "campfire"

    static func findById(
        _ id: String,
        in preferences: NightfallPreferences = .initial
    ) -> SoundMix? {
        guard !id.isEmpty else { return nil }
        let candidates = preferences.favoriteMixes
            + preferences.recentMixes
            + [preferences.activeMix]
            + SoundMix.starterPresets
        return candidates.first { $0.id.uuidString == id || alias(for: $0) == id }
    }

    private static let shortcutAliases: [String: String] = [
        "00000000-0000-4000-8000-000000000001": rainyNightID,
        "00000000-0000-4000-8000-000000000002": quietRoomID,
        "00000000-0000-4000-8000-000000000003": campfireID,
        "Rainy Night": rainyNightID,
        "Quiet Room": quietRoomID,
        "Campfire": campfireID
    ]

    private static func alias(for mix: SoundMix) -> String? {
        if let alias = shortcutAliases[mix.id.uuidString] ?? shortcutAliases[mix.name] {
            return alias
        }
        guard mix.isStarterPreset else { return nil }
        let slug = mix.name
            .lowercased()
            .replacingOccurrences(of: "&", with: "and")
            .replacingOccurrences(of: " ", with: "-")
        let allowed = slug.filter { $0.isLetter || $0.isNumber || $0 == "-" }
        return allowed.isEmpty ? nil : allowed
    }
}

enum QuickLaunch {
    static let scheme = "nightfall"
    static let mixQueryItem = "mix"

    static func mixID(from url: URL) -> String? {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.scheme?.lowercased() == scheme else { return nil }

        if let queryValue = components.queryItems?
            .first(where: { $0.name == mixQueryItem })?
            .value {
            let queryID = queryValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if !queryID.isEmpty { return queryID }
        }

        let pathID = components.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return pathID.isEmpty ? nil : pathID
    }
}

enum SleepTimerOption: String, Codable, CaseIterable, Identifiable {
    case fifteenMinutes
    case thirtyMinutes
    case fortyFiveMinutes
    case oneHour
    case ninetyMinutes
    case untilMorning

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fifteenMinutes: "15 minutes"
        case .thirtyMinutes: "30 minutes"
        case .fortyFiveMinutes: "45 minutes"
        case .oneHour: "60 minutes"
        case .ninetyMinutes: "90 minutes"
        case .untilMorning: "Until morning"
        }
    }

    func deadline(
        from date: Date,
        calendar: Calendar = .current,
        morningHour: Int = 7
    ) -> Date {
        if self == .untilMorning {
            let hour = min(max(morningHour, 0), 23)
            var components = calendar.dateComponents([.year, .month, .day], from: date)
            components.hour = hour
            components.minute = 0
            components.second = 0
            var nextMorning = calendar.date(from: components) ?? date.addingTimeInterval(8 * 60 * 60)
            if nextMorning <= date {
                nextMorning = calendar.date(byAdding: .day, value: 1, to: nextMorning) ?? nextMorning.addingTimeInterval(24 * 60 * 60)
            }
            return nextMorning
        }

        return date.addingTimeInterval(TimeInterval(minutes * 60))
    }

    var minutes: Int {
        switch self {
        case .fifteenMinutes: 15
        case .thirtyMinutes: 30
        case .fortyFiveMinutes: 45
        case .oneHour: 60
        case .ninetyMinutes: 90
        case .untilMorning: 0
        }
    }
}

struct TimerSnapshot: Equatable {
    var deadline: Date?

    func remaining(at date: Date) -> TimeInterval? {
        guard let deadline else { return nil }
        return max(0, deadline.timeIntervalSince(date))
    }

    func fadeMultiplier(at date: Date, fadeDuration: TimeInterval = 5 * 60) -> Float {
        guard let remaining = remaining(at: date) else { return 1 }
        guard remaining > 0 else { return 0 }
        guard remaining < fadeDuration else { return 1 }
        return Float(remaining / fadeDuration)
    }
}

struct FadeInSchedule: Equatable {
    var duration: TimeInterval = 3

    func multiplier(elapsed: TimeInterval) -> Float {
        guard duration > 0 else { return 1 }
        return Float(min(max(elapsed / duration, 0), 1))
    }
}

struct NightModeSchedule: Codable, Equatable {
    var isEnabled: Bool
    var startHour: Int
    var endHour: Int

    func isActive(at date: Date, calendar: Calendar = .current) -> Bool {
        guard isEnabled else { return false }
        let hour = calendar.component(.hour, from: date)
        if startHour == endHour { return false }
        if startHour < endHour {
            return hour >= startHour && hour < endHour
        }
        return hour >= startHour || hour < endHour
    }
}

struct NightfallPreferences: Codable, Equatable {
    var activeMix: SoundMix
    var masterVolume: Float
    var soundVolumes: [String: Float]
    var favoriteSoundIDs: Set<String>
    var favoriteMixes: [SoundMix]
    var recentMixes: [SoundMix]
    var timerOption: SleepTimerOption
    var timerDeadline: Date?
    var hasSeenOnboarding: Bool
    var nightModeEnabled: Bool
    var morningHour: Int
    var scheduledNightMode: NightModeSchedule

    enum CodingKeys: String, CodingKey {
        case activeMix, masterVolume, soundVolumes, favoriteSoundIDs, favoriteMixes
        case recentMixes, timerOption, timerDeadline, hasSeenOnboarding, nightModeEnabled
        case morningHour, scheduledNightMode
    }

    static let initial = NightfallPreferences(
        activeMix: SoundMix.single(.rain),
        masterVolume: 0.65,
        soundVolumes: [:],
        favoriteSoundIDs: [],
        favoriteMixes: [],
        recentMixes: [],
        timerOption: .thirtyMinutes,
        timerDeadline: nil,
        hasSeenOnboarding: false,
        nightModeEnabled: false,
        morningHour: 7,
        scheduledNightMode: NightModeSchedule(isEnabled: false, startHour: 21, endHour: 7)
    )
}

extension NightfallPreferences {
    /// Keeps 1.0 preferences readable after the sleep-friendly settings were added.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        activeMix = try container.decode(SoundMix.self, forKey: .activeMix)
        masterVolume = try container.decode(Float.self, forKey: .masterVolume)
        soundVolumes = try container.decode([String: Float].self, forKey: .soundVolumes)
        favoriteSoundIDs = try container.decode(Set<String>.self, forKey: .favoriteSoundIDs)
        favoriteMixes = try container.decode([SoundMix].self, forKey: .favoriteMixes)
        recentMixes = try container.decode([SoundMix].self, forKey: .recentMixes)
        timerOption = try container.decode(SleepTimerOption.self, forKey: .timerOption)
        timerDeadline = try container.decodeIfPresent(Date.self, forKey: .timerDeadline)
        hasSeenOnboarding = try container.decodeIfPresent(Bool.self, forKey: .hasSeenOnboarding) ?? false
        nightModeEnabled = try container.decodeIfPresent(Bool.self, forKey: .nightModeEnabled) ?? false
        morningHour = try container.decodeIfPresent(Int.self, forKey: .morningHour) ?? 7
        scheduledNightMode = try container.decodeIfPresent(NightModeSchedule.self, forKey: .scheduledNightMode)
            ?? NightModeSchedule(isEnabled: false, startHour: 21, endHour: 7)
    }
}

enum AudioVolume {
    static func output(master: Float, sound: Float, fade: Float = 1) -> Float {
        min(max(master, 0), 1) * min(max(sound, 0), 1) * min(max(fade, 0), 1)
    }
}
