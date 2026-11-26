import Foundation
import Observation
import SwiftData
import UserNotifications

struct FeedbackPromptContext: Identifiable, Equatable {
    let id = UUID()
    let sourceType: String
    let sourceID: UUID
    let activityTitle: String
}

@MainActor
@Observable
final class TodayViewModel {
    var selectedDate: Date = Calendar.current.startOfDay(for: .now)
    var searchText: String = ""
    var selectedCategory: ScheduleCategory? = nil
    var isShowingAddSheet = false
    var editingItem: ScheduleItem?
    var editingPinnedNote: ReminderNote?
    var focusSession: FocusSessionContext?
    var feedbackPrompt: FeedbackPromptContext?
    var notificationStatus: UNAuthorizationStatus = .notDetermined

    private let notificationService: any NotificationServiceProtocol
    private let feedbackEngine = FeedbackContextEngine()

    init(notificationService: any NotificationServiceProtocol = NotificationService.shared) {
        self.notificationService = notificationService
    }

    var shouldShowPermissionBanner: Bool {
        notificationStatus == .denied || notificationStatus == .notDetermined
    }

    var isViewingToday: Bool {
        Calendar.current.isDateInToday(selectedDate)
    }

    var hasActiveFilters: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || selectedCategory != nil
    }

    func refreshNotificationStatus() async {
        notificationStatus = await notificationService.authorizationStatus()
    }

    func requestNotificationPermission() async {
        _ = await notificationService.requestAuthorization()
        await refreshNotificationStatus()
    }

    func scheduledDaySet(from allItems: [ScheduleItem]) -> Set<Date> {
        let calendar = Calendar.current
        return Set(allItems.filter { !$0.isCompleted }.map { calendar.startOfDay(for: $0.scheduledDate) })
    }

    func overdueItems(from allItems: [ScheduleItem], referenceDate: Date = .now) -> [ScheduleItem] {
        guard isViewingToday else { return [] }
        let startOfDay = Calendar.current.startOfDay(for: referenceDate)
        return applyFilters(to: allItems.filter { $0.scheduledDate < startOfDay && !$0.isCompleted })
            .sorted { $0.scheduledDate < $1.scheduledDate }
    }

    func itemsForSelectedDate(from allItems: [ScheduleItem]) -> [ScheduleItem] {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: selectedDate)
        guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else { return [] }

        let dayMatches = allItems.filter { $0.scheduledDate >= startOfDay && $0.scheduledDate < endOfDay }
        return applyFilters(to: dayMatches).sorted { lhs, rhs in
            if lhs.isCompleted != rhs.isCompleted { return !lhs.isCompleted }
            return lhs.scheduledDate < rhs.scheduledDate
        }
    }

    func latestFeedbackNote(for item: ScheduleItem, in context: ModelContext) -> String? {
        feedbackEngine.latestFeedback(for: item.title, in: context)?.note
    }

    func addSchedule(
        title: String,
        scheduledDate: Date,
        category: ScheduleCategory,
        repeatRule: RepeatRule,
        notes: String,
        reminderOffsets: [Int],
        in context: ModelContext
    ) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            HapticService.warning()
            return
        }

        let item = ScheduleItem(
            title: trimmed, scheduledDate: scheduledDate, category: category,
            repeatRule: repeatRule, notes: notes, reminderOffsets: reminderOffsets
        )
        context.insert(item)
        try? context.save()
        HapticService.success()

        Task { await notificationService.scheduleNotifications(for: item) }
    }

    func updateSchedule(
        _ item: ScheduleItem,
        title: String,
        scheduledDate: Date,
        category: ScheduleCategory,
        repeatRule: RepeatRule,
        notes: String,
        reminderOffsets: [Int],
        in context: ModelContext
    ) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            HapticService.warning()
            return
        }

        item.updateTitle(trimmed)
        item.scheduledDate = scheduledDate
        item.category = category
        item.repeatRule = repeatRule
        item.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        item.reminderOffsets = Array(Set(reminderOffsets)).sorted(by: >)
        try? context.save()
        HapticService.success()

        Task { await notificationService.scheduleNotifications(for: item) }
    }

    func toggleCompletion(for item: ScheduleItem, in context: ModelContext) {
        let becomingCompleted = !item.isCompleted
        item.isCompleted = becomingCompleted
        item.completedAt = becomingCompleted ? .now : nil

        if becomingCompleted {
            notificationService.cancelNotifications(for: item.id)
            HapticService.impactMedium()

            if let nextDate = item.repeatRule.nextDate(after: item.scheduledDate) {
                let nextInstance = ScheduleItem(
                    title: item.title, scheduledDate: nextDate, category: item.category,
                    repeatRule: item.repeatRule, notes: item.notes, reminderOffsets: item.reminderOffsets
                )
                context.insert(nextInstance)
                Task { await notificationService.scheduleNotifications(for: nextInstance) }
            }

            feedbackPrompt = FeedbackPromptContext(
                sourceType: "schedule", sourceID: item.id, activityTitle: item.title
            )
        } else {
            HapticService.selection()
            Task { await notificationService.scheduleNotifications(for: item) }
        }

        try? context.save()
    }

    func deleteSchedule(_ item: ScheduleItem, in context: ModelContext) {
        notificationService.cancelNotifications(for: item.id)
        context.delete(item)
        try? context.save()
        HapticService.warning()
    }

    private func applyFilters(to items: [ScheduleItem]) -> [ScheduleItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return items.filter { item in
            if let selectedCategory, item.category != selectedCategory { return false }
            if !query.isEmpty {
                return item.title.lowercased().contains(query) || item.notes.lowercased().contains(query)
            }
            return true
        }
    }
}
