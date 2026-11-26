import Foundation
import Observation

@MainActor
@Observable
final class AppSettingsStore {
    private enum Keys {
        static let theme = "kala_theme_preference"
        static let weeklyYouTubeTarget = "kala_weekly_youtube_target"
        static let morningBriefingEnabled = "kala_morning_briefing_enabled"
        static let morningBriefingHour = "kala_morning_briefing_hour"
        static let morningBriefingMinute = "kala_morning_briefing_minute"
        static let eveningReviewEnabled = "kala_evening_review_enabled"
        static let eveningReviewHour = "kala_evening_review_hour"
        static let eveningReviewMinute = "kala_evening_review_minute"
        static let youtubeRoutine = "kala_youtube_upload_routine"
        static let lastCelebratedStreak = "kala_last_celebrated_day_streak"
    }

    private let defaults: UserDefaults

    var themePreference: AppThemePreference {
        didSet { defaults.set(themePreference.rawValue, forKey: Keys.theme) }
    }

    var weeklyYouTubeTarget: Int {
        didSet { defaults.set(weeklyYouTubeTarget, forKey: Keys.weeklyYouTubeTarget) }
    }

    var morningBriefingEnabled: Bool {
        didSet { defaults.set(morningBriefingEnabled, forKey: Keys.morningBriefingEnabled) }
    }

    var morningBriefingTime: Date {
        didSet {
            let comps = Calendar.current.dateComponents([.hour, .minute], from: morningBriefingTime)
            defaults.set(comps.hour ?? 7, forKey: Keys.morningBriefingHour)
            defaults.set(comps.minute ?? 30, forKey: Keys.morningBriefingMinute)
        }
    }

    var eveningReviewEnabled: Bool {
        didSet { defaults.set(eveningReviewEnabled, forKey: Keys.eveningReviewEnabled) }
    }

    var eveningReviewTime: Date {
        didSet {
            let comps = Calendar.current.dateComponents([.hour, .minute], from: eveningReviewTime)
            defaults.set(comps.hour ?? 21, forKey: Keys.eveningReviewHour)
            defaults.set(comps.minute ?? 0, forKey: Keys.eveningReviewMinute)
        }
    }

    var youtubeRoutine: YouTubeUploadRoutine {
        didSet {
            if let encoded = try? JSONEncoder().encode(youtubeRoutine) {
                defaults.set(encoded, forKey: Keys.youtubeRoutine)
            }
        }
    }

    var lastCelebratedDayStreak: Int {
        didSet { defaults.set(lastCelebratedDayStreak, forKey: Keys.lastCelebratedStreak) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let savedThemeRaw = defaults.string(forKey: Keys.theme) ?? AppThemePreference.light.rawValue
        self.themePreference = AppThemePreference(rawValue: savedThemeRaw) ?? .light

        let savedTarget = defaults.integer(forKey: Keys.weeklyYouTubeTarget)
        self.weeklyYouTubeTarget = savedTarget > 0 ? savedTarget : 7

        self.morningBriefingEnabled = defaults.bool(forKey: Keys.morningBriefingEnabled)
        let morningHour = defaults.object(forKey: Keys.morningBriefingHour) as? Int ?? 7
        let morningMinute = defaults.object(forKey: Keys.morningBriefingMinute) as? Int ?? 30
        self.morningBriefingTime = Self.dateFor(hour: morningHour, minute: morningMinute)

        self.eveningReviewEnabled = defaults.bool(forKey: Keys.eveningReviewEnabled)
        let eveningHour = defaults.object(forKey: Keys.eveningReviewHour) as? Int ?? 21
        let eveningMinute = defaults.object(forKey: Keys.eveningReviewMinute) as? Int ?? 0
        self.eveningReviewTime = Self.dateFor(hour: eveningHour, minute: eveningMinute)

        if let data = defaults.data(forKey: Keys.youtubeRoutine),
           let decoded = try? JSONDecoder().decode(YouTubeUploadRoutine.self, from: data) {
            self.youtubeRoutine = decoded
        } else {
            self.youtubeRoutine = YouTubeUploadRoutine()
        }

        self.lastCelebratedDayStreak = defaults.integer(forKey: Keys.lastCelebratedStreak)
    }

    private static func dateFor(hour: Int, minute: Int) -> Date {
        var components = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        components.hour = hour
        components.minute = minute
        return Calendar.current.date(from: components) ?? .now
    }
}
