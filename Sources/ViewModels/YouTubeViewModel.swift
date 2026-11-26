import Foundation
import Observation
import SwiftData

enum YouTubeFilterSegment: String, CaseIterable, Identifiable {
    case upcoming = "Mendatang"
    case published = "Sudah Tayang"

    var id: String { rawValue }
}

@MainActor
@Observable
final class YouTubeViewModel {
    var selectedSegment: YouTubeFilterSegment = .upcoming
    var isShowingAddSheet = false
    var isShowingRoutineSheet = false
    var isShowingCelebration = false
    var celebrationStreakDays = 7
    var editingSlot: YouTubeSlot?
    var focusSession: FocusSessionContext?
    var feedbackPrompt: FeedbackPromptContext?

    private let alertEngine: YouTubeAlertEngine

    init(notificationService: any NotificationServiceProtocol = NotificationService.shared) {
        self.alertEngine = YouTubeAlertEngine(notificationService: notificationService)
    }

    func filteredSlots(from allSlots: [YouTubeSlot]) -> [YouTubeSlot] {
        switch selectedSegment {
        case .upcoming:
            return allSlots.filter { !$0.isPublished }.sorted { $0.publishDate < $1.publishDate }
        case .published:
            return allSlots.filter { $0.isPublished }.sorted { ($0.publishedAt ?? $0.publishDate) > ($1.publishedAt ?? $1.publishDate) }
        }
    }

    func publishedThisWeekCount(from allSlots: [YouTubeSlot], referenceDate: Date = .now) -> Int {
        let calendar = Calendar.current
        guard let weekInterval = calendar.dateInterval(of: .weekOfYear, for: referenceDate) else { return 0 }
        return allSlots.filter { slot in
            guard slot.isPublished, let publishedAt = slot.publishedAt else { return false }
            return weekInterval.contains(publishedAt)
        }.count
    }

    func consecutiveUploadDays(from allSlots: [YouTubeSlot], referenceDate: Date = .now) -> Int {
        let calendar = Calendar.current
        let publishedDays = Set(
            allSlots.compactMap { $0.isPublished ? calendar.startOfDay(for: $0.publishedAt ?? $0.publishDate) : nil }
        )
        guard !publishedDays.isEmpty else { return 0 }

        let today = calendar.startOfDay(for: referenceDate)
        var streak = 0
        for offset in 0..<365 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { break }
            if publishedDays.contains(day) {
                streak += 1
            } else if offset == 0 {
                continue
            } else {
                break
            }
        }
        return streak
    }

    func lastSevenDaysUploadFlags(from allSlots: [YouTubeSlot], referenceDate: Date = .now) -> [Bool] {
        let calendar = Calendar.current
        let publishedDays = Set(
            allSlots.compactMap { $0.isPublished ? calendar.startOfDay(for: $0.publishedAt ?? $0.publishDate) : nil }
        )
        let today = calendar.startOfDay(for: referenceDate)
        return (0..<7).reversed().map { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return false }
            return publishedDays.contains(day)
        }
    }

    @discardableResult
    func generateSlotsForNextSevenDays(
        routine: YouTubeUploadRoutine,
        existingSlots: [YouTubeSlot],
        in context: ModelContext
    ) -> Int {
        guard routine.isConfigured, !routine.uploadTimes.isEmpty else { return 0 }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let now = Date.now
        var createdCount = 0

        for dayOffset in 0..<7 {
            guard let day = calendar.date(byAdding: .day, value: dayOffset, to: today) else { continue }
            let matchesDay: Bool
            if let interval = routine.frequency.intervalDays {
                matchesDay = (dayOffset % interval == 0)
            } else {
                matchesDay = routine.selectedWeekdays.contains(calendar.component(.weekday, from: day))
            }
            guard matchesDay else { continue }

            for timeSlot in routine.uploadTimes {
                let publishDate = timeSlot.asDate(on: day, calendar: calendar)
                guard publishDate > now else { continue }
                let alreadyExists = existingSlots.contains { abs($0.publishDate.timeIntervalSince(publishDate)) < 300 }
                guard !alreadyExists else { continue }

                let dayLabel = KalaDateFormatters.headerDate.string(from: day).capitalized
                let slot = YouTubeSlot(
                    videoTitle: "\(routine.defaultFormat.rawValue) — \(dayLabel) (\(timeSlot.formatted))",
                    format: routine.defaultFormat,
                    publishDate: publishDate,
                    status: .draft,
                    checklist: ChecklistItem.defaultYouTubeChecklist(for: routine.defaultFormat)
                )
                context.insert(slot)
                createdCount += 1
                Task { await alertEngine.syncStatusAndAlerts(for: slot) }
            }
        }

        if createdCount > 0 {
            try? context.save()
            HapticService.success()
        }
        return createdCount
    }

    func addSlot(
        videoTitle: String, format: VideoFormat, publishDate: Date, notes: String,
        hookText: String, descriptionText: String, tagsText: String,
        checklist: [ChecklistItem], in context: ModelContext
    ) {
        let trimmed = videoTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { HapticService.warning(); return }

        let validChecklist = checklist.isEmpty ? ChecklistItem.defaultYouTubeChecklist(for: format) : checklist
        let slot = YouTubeSlot(
            videoTitle: trimmed, format: format, publishDate: publishDate, status: .draft,
            checklist: validChecklist, notes: notes, hookText: hookText,
            descriptionText: descriptionText, tagsText: tagsText
        )
        context.insert(slot)
        try? context.save()
        HapticService.success()
        Task { await alertEngine.syncStatusAndAlerts(for: slot); try? context.save() }
    }

    func updateSlot(
        _ slot: YouTubeSlot, videoTitle: String, format: VideoFormat, publishDate: Date,
        notes: String, hookText: String, descriptionText: String, tagsText: String,
        checklist: [ChecklistItem], in context: ModelContext
    ) {
        let trimmed = videoTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { HapticService.warning(); return }

        slot.videoTitle = trimmed
        slot.format = format
        slot.publishDate = publishDate
        slot.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        slot.hookText = hookText.trimmingCharacters(in: .whitespacesAndNewlines)
        slot.descriptionText = descriptionText.trimmingCharacters(in: .whitespacesAndNewlines)
        slot.tagsText = tagsText.trimmingCharacters(in: .whitespacesAndNewlines)
        slot.checklist = checklist
        try? context.save()
        HapticService.success()
        Task { await alertEngine.syncStatusAndAlerts(for: slot); try? context.save() }
    }

    func toggleChecklistItem(_ checklistItemID: UUID, on slot: YouTubeSlot, in context: ModelContext) {
        guard let index = slot.checklist.firstIndex(where: { $0.id == checklistItemID }) else { return }
        var updated = slot.checklist
        updated[index].isDone.toggle()
        slot.checklist = updated
        HapticService.impactMedium()
        Task { await alertEngine.syncStatusAndAlerts(for: slot); try? context.save() }
    }

    func markAsPublished(
        _ slot: YouTubeSlot,
        allSlots: [YouTubeSlot],
        settings: AppSettingsStore,
        in context: ModelContext
    ) {
        slot.status = .published
        slot.publishedAt = .now
        alertEngine.cancelAllAlerts(for: slot.id)
        try? context.save()
        HapticService.success()

        let currentStreak = consecutiveUploadDays(from: allSlots)
        if currentStreak >= 7 && currentStreak % 7 == 0 && currentStreak > settings.lastCelebratedDayStreak {
            settings.lastCelebratedDayStreak = currentStreak
            celebrationStreakDays = currentStreak
            isShowingCelebration = true
        } else {
            feedbackPrompt = FeedbackPromptContext(
                sourceType: "youtube", sourceID: slot.id, activityTitle: "Upload YouTube: \(slot.videoTitle)"
            )
        }
    }

    func reopenSlot(_ slot: YouTubeSlot, in context: ModelContext) {
        slot.publishedAt = nil
        slot.status = slot.isChecklistComplete ? .ready : (slot.completedChecklistCount > 0 ? .inProgress : .draft)
        try? context.save()
        HapticService.selection()
        Task { await alertEngine.syncStatusAndAlerts(for: slot); try? context.save() }
    }

    func deleteSlot(_ slot: YouTubeSlot, in context: ModelContext) {
        alertEngine.cancelAllAlerts(for: slot.id)
        context.delete(slot)
        try? context.save()
        HapticService.warning()
    }
}
