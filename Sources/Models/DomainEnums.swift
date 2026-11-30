import SwiftUI

enum ScheduleCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case youtube = "YouTube"
    case routine = "Rutin"
    case personal = "Pribadi"

    var id: String { rawValue }

    var indicatorColor: Color {
        switch self {
        case .youtube: return AppColors.accentYouTube
        case .routine: return AppColors.accentPrimary
        case .personal: return AppColors.textSecondary
        }
    }

    var systemImage: String {
        switch self {
        case .youtube: return "play.rectangle.fill"
        case .routine: return "repeat"
        case .personal: return "person.fill"
        }
    }
}

enum RepeatRule: String, Codable, CaseIterable, Identifiable, Sendable {
    case none = "Sekali"
    case daily = "Harian"
    case weekly = "Mingguan"

    var id: String { rawValue }

    func nextDate(after date: Date, calendar: Calendar = .current) -> Date? {
        switch self {
        case .none: return nil
        case .daily: return calendar.date(byAdding: .day, value: 1, to: date)
        case .weekly: return calendar.date(byAdding: .day, value: 7, to: date)
        }
    }
}

enum VideoFormat: String, Codable, CaseIterable, Identifiable, Sendable {
    case shorts = "Shorts"
    case longForm = "Long Video"

    var id: String { rawValue }

    var badgeText: String {
        switch self {
        case .shorts: return "SHORTS"
        case .longForm: return "LONG"
        }
    }
}

enum UploadStatus: String, Codable, CaseIterable, Identifiable, Sendable {
    case draft = "Draft"
    case inProgress = "Proses"
    case ready = "Siap Upload"
    case published = "Sudah Tayang"

    var id: String { rawValue }

    var tintColor: Color {
        switch self {
        case .draft: return AppColors.textSecondary
        case .inProgress: return AppColors.accentWarning
        case .ready: return AppColors.accentSuccess
        case .published: return AppColors.accentPrimary
        }
    }
}

enum FeedbackRating: String, Codable, CaseIterable, Identifiable, Sendable {
    case smooth = "Lancar"
    case okay = "Cukup"
    case struggled = "Keteteran"

    var id: String { rawValue }

    var accentColor: Color {
        switch self {
        case .smooth: return AppColors.accentSuccess
        case .okay: return AppColors.accentWarning
        case .struggled: return AppColors.accentYouTube
        }
    }

    var systemImage: String {
        switch self {
        case .smooth: return "checkmark.circle.fill"
        case .okay: return "minus.circle.fill"
        case .struggled: return "exclamationmark.circle.fill"
        }
    }
}

enum ReminderOffsetPreset: Int, CaseIterable, Identifiable, Sendable {
    case onTime = 0
    case fifteenMinutes = 15
    case thirtyMinutes = 30
    case oneHour = 60

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .onTime: return "Tepat waktu"
        case .fifteenMinutes: return "15 menit sebelumnya"
        case .thirtyMinutes: return "30 menit sebelumnya"
        case .oneHour: return "1 jam sebelumnya"
        }
    }
}

enum AppThemePreference: String, Codable, CaseIterable, Identifiable, Sendable {
    case light = "Terang"
    case dark = "Gelap"
    case system = "Sistem"

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .light: return .light
        case .dark: return .dark
        case .system: return nil
        }
    }

    var systemImage: String {
        switch self {
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        case .system: return "circle.lefthalf.filled"
        }
    }
}

enum FocusDurationPreset: Int, CaseIterable, Identifiable, Sendable {
    case quick = 15
    case pomodoro = 25
    case deep = 45
    case hour = 60

    var id: Int { rawValue }
    var label: String { "\(rawValue) mnt" }
    var seconds: Int { rawValue * 60 }
}

enum ReflectionTimeRange: Int, CaseIterable, Identifiable, Sendable {
    case sevenDays = 7
    case thirtyDays = 30

    var id: Int { rawValue }
    var label: String { "\(rawValue) Hari" }
}

enum YouTubeUploadFrequency: String, Codable, CaseIterable, Identifiable, Sendable {
    case everyDay = "Setiap Hari"
    case everyTwoDays = "2 Hari Sekali"
    case everyThreeDays = "3 Hari Sekali"
    case specificWeekdays = "Pilih Hari"

    var id: String { rawValue }

    var intervalDays: Int? {
        switch self {
        case .everyDay: return 1
        case .everyTwoDays: return 2
        case .everyThreeDays: return 3
        case .specificWeekdays: return nil
        }
    }
}

enum WeekdayOption: Int, Codable, CaseIterable, Identifiable, Sendable {
    case monday = 2
    case tuesday = 3
    case wednesday = 4
    case thursday = 5
    case friday = 6
    case saturday = 7
    case sunday = 1

    var id: Int { rawValue }

    var shortLabel: String {
        switch self {
        case .monday: return "Sen"
        case .tuesday: return "Sel"
        case .wednesday: return "Rab"
        case .thursday: return "Kam"
        case .friday: return "Jum"
        case .saturday: return "Sab"
        case .sunday: return "Min"
        }
    }
}

struct UploadTimeSlot: Codable, Identifiable, Hashable, Sendable {
    var id: UUID = UUID()
    var hour: Int
    var minute: Int

    var formatted: String {
        String(format: "%02d:%02d", hour, minute)
    }

    func asDate(on day: Date = .now, calendar: Calendar = .current) -> Date {
        var comps = calendar.dateComponents([.year, .month, .day], from: day)
        comps.hour = hour
        comps.minute = minute
        comps.second = 0
        return calendar.date(from: comps) ?? day
    }
}

struct YouTubeUploadRoutine: Codable, Equatable, Sendable {
    var isConfigured: Bool = false
    var defaultFormat: VideoFormat = .shorts
    var frequency: YouTubeUploadFrequency = .everyDay
    var selectedWeekdays: [Int] = [2, 4, 6]
    var uploadTimes: [UploadTimeSlot] = [UploadTimeSlot(hour: 18, minute: 0)]
    var enablePrepReminder2H: Bool = true

    var summaryText: String {
        let freqText: String
        if frequency == .specificWeekdays {
            let labels = WeekdayOption.allCases
                .filter { selectedWeekdays.contains($0.rawValue) }
                .map(\.shortLabel)
            freqText = labels.isEmpty ? "Hari tertentu" : labels.joined(separator: ", ")
        } else {
            freqText = frequency.rawValue
        }
        let timesText = uploadTimes.map(\.formatted).joined(separator: ", ")
        return "\(freqText) • \(timesText.isEmpty ? "Belum ada jam" : timesText)"
    }
}

enum KalaTab: Int, Hashable, CaseIterable, Sendable {
    case today = 0
    case youtube = 1
    case notes = 2
    case reflection = 3
    case goals = 4
}
