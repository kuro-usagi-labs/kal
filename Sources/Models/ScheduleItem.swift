import Foundation
import SwiftData

@Model
final class ScheduleItem {
    @Attribute(.unique) var id: UUID
    var title: String
    var normalizedTitle: String
    var scheduledDate: Date
    var categoryRaw: String
    var repeatRuleRaw: String
    var notes: String
    var reminderOffsets: [Int]
    var isCompleted: Bool
    var completedAt: Date?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        scheduledDate: Date,
        category: ScheduleCategory = .routine,
        repeatRule: RepeatRule = .none,
        notes: String = "",
        reminderOffsets: [Int] = [0],
        isCompleted: Bool = false,
        completedAt: Date? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        self.normalizedTitle = Self.normalize(title)
        self.scheduledDate = scheduledDate
        self.categoryRaw = category.rawValue
        self.repeatRuleRaw = repeatRule.rawValue
        self.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        self.reminderOffsets = Array(Set(reminderOffsets)).sorted(by: >)
        self.isCompleted = isCompleted
        self.completedAt = completedAt
        self.createdAt = createdAt
    }

    var category: ScheduleCategory {
        get { ScheduleCategory(rawValue: categoryRaw) ?? .routine }
        set { categoryRaw = newValue.rawValue }
    }

    var repeatRule: RepeatRule {
        get { RepeatRule(rawValue: repeatRuleRaw) ?? .none }
        set { repeatRuleRaw = newValue.rawValue }
    }

    func updateTitle(_ newTitle: String) {
        let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        self.title = trimmed
        self.normalizedTitle = Self.normalize(trimmed)
    }

    static func normalize(_ raw: String) -> String {
        raw.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
