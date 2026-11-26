import Foundation
import SwiftData

@Model
final class ReminderNote {
    @Attribute(.unique) var id: UUID
    var title: String
    var content: String
    var isPinned: Bool
    var reminderDate: Date?
    var isReminderDone: Bool
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        title: String = "",
        content: String,
        isPinned: Bool = false,
        reminderDate: Date? = nil,
        isReminderDone: Bool = false,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        self.content = content.trimmingCharacters(in: .whitespacesAndNewlines)
        self.isPinned = isPinned
        self.reminderDate = reminderDate
        self.isReminderDone = isReminderDone
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var displayTitle: String {
        if !title.isEmpty {
            return title
        }
        return content
    }

    var hasActiveReminder: Bool {
        guard let reminderDate else { return false }
        return !isReminderDone && reminderDate > .now
    }
}
