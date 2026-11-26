import Foundation
import Observation
import SwiftData

enum NotesFilterOption: String, CaseIterable, Identifiable {
    case all = "Semua"
    case pinned = "Di-pin"
    case withReminder = "Ada Pengingat"

    var id: String { rawValue }
}

@MainActor
@Observable
final class NotesViewModel {
    var selectedFilter: NotesFilterOption = .all
    var isShowingAddSheet = false
    var editingNote: ReminderNote?

    private let notificationService: any NotificationServiceProtocol

    init(notificationService: any NotificationServiceProtocol = NotificationService.shared) {
        self.notificationService = notificationService
    }

    func filteredNotes(from allNotes: [ReminderNote]) -> [ReminderNote] {
        let base: [ReminderNote]
        switch selectedFilter {
        case .all:
            base = allNotes
        case .pinned:
            base = allNotes.filter(\.isPinned)
        case .withReminder:
            base = allNotes.filter { $0.reminderDate != nil && !$0.isReminderDone }
        }

        return base.sorted { lhs, rhs in
            if lhs.isPinned != rhs.isPinned {
                return lhs.isPinned
            }
            return lhs.updatedAt > rhs.updatedAt
        }
    }

    func addNote(
        title: String,
        content: String,
        isPinned: Bool,
        reminderDate: Date?,
        in context: ModelContext
    ) {
        let trimmedContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedContent.isEmpty else {
            HapticService.warning()
            return
        }

        let note = ReminderNote(
            title: title,
            content: trimmedContent,
            isPinned: isPinned,
            reminderDate: reminderDate
        )
        context.insert(note)
        try? context.save()
        HapticService.success()

        Task {
            await notificationService.scheduleNoteReminder(for: note)
        }
    }

    func updateNote(
        _ note: ReminderNote,
        title: String,
        content: String,
        isPinned: Bool,
        reminderDate: Date?,
        in context: ModelContext
    ) {
        let trimmedContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedContent.isEmpty else {
            HapticService.warning()
            return
        }

        note.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        note.content = trimmedContent
        note.isPinned = isPinned
        note.reminderDate = reminderDate
        note.isReminderDone = false
        note.updatedAt = .now
        try? context.save()
        HapticService.success()

        Task {
            await notificationService.scheduleNoteReminder(for: note)
        }
    }

    func togglePin(for note: ReminderNote, in context: ModelContext) {
        note.isPinned.toggle()
        note.updatedAt = .now
        try? context.save()
        HapticService.selection()
    }

    func clearReminder(for note: ReminderNote, in context: ModelContext) {
        note.reminderDate = nil
        note.isReminderDone = false
        note.updatedAt = .now
        notificationService.cancelNoteReminder(for: note.id)
        try? context.save()
        HapticService.selection()
    }

    func deleteNote(_ note: ReminderNote, in context: ModelContext) {
        notificationService.cancelNoteReminder(for: note.id)
        context.delete(note)
        try? context.save()
        HapticService.warning()
    }
}
