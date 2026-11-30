import Foundation
import Observation
import SwiftData

enum YouTubeFilterSegment: String, CaseIterable, Identifiable {
    case upcoming = "Antrean"
    case published = "Sudah Tayang"

    var id: String { rawValue }
}

struct YouTubeSlotDraft {
    let title: String
    let format: VideoFormat
    let publishDate: Date
    let notes: String
    let hook: String
    let description: String
    let tags: String
    let checklist: [ChecklistItem]
    let channelID: UUID?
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

    var errorMessage: String?
    private var pendingAlertUpdates: [UUID: Task<Void, Never>] = [:]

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
        channelID: UUID?,
        in context: ModelContext
    ) -> Int {
        guard routine.isConfigured, !routine.uploadTimes.isEmpty else { return 0 }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let now = Date.now
        var createdSlots: [YouTubeSlot] = []
        var usedDates = existingSlots.filter { $0.channelID == channelID }.map(\.publishDate)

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
                let alreadyExists = usedDates.contains { abs($0.timeIntervalSince(publishDate)) < 300 }
                guard !alreadyExists else { continue }

                let dayLabel = KalaDateFormatters.headerDate.string(from: day).capitalized
                let slot = YouTubeSlot(
                    videoTitle: "\(routine.defaultFormat.rawValue) — \(dayLabel) (\(timeSlot.formatted))",
                    format: routine.defaultFormat,
                    publishDate: publishDate,
                    status: .draft,
                    checklist: ChecklistItem.defaultYouTubeChecklist(for: routine.defaultFormat),
                    channelID: channelID
                )
                context.insert(slot)
                createdSlots.append(slot)
                usedDates.append(publishDate)
            }
        }

        guard !createdSlots.isEmpty, save(in: context) else { return 0 }
        HapticService.success()
        createdSlots.forEach { refreshAlerts(for: $0) }
        return createdSlots.count
    }

    func saveSlot(_ draft: YouTubeSlotDraft, replacing slot: YouTubeSlot? = nil, in context: ModelContext) -> Bool {
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return false }

        let entry = slot ?? YouTubeSlot(videoTitle: title, publishDate: draft.publishDate, checklist: [])
        entry.videoTitle = title
        entry.format = draft.format
        entry.publishDate = draft.publishDate
        entry.notes = draft.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.hookText = draft.hook.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.descriptionText = draft.description.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.tagsText = draft.tags.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.checklist = draft.checklist
        entry.channelID = draft.channelID
        entry.refreshChecklistStatus()
        if slot == nil { context.insert(entry) }

        guard save(in: context, reportsError: false) else { return false }
        HapticService.success()
        refreshAlerts(for: entry)
        return true
    }

    func toggleChecklistItem(_ checklistItemID: UUID, on slot: YouTubeSlot, in context: ModelContext) {
        guard let index = slot.checklist.firstIndex(where: { $0.id == checklistItemID }) else { return }
        var updated = slot.checklist
        updated[index].isDone.toggle()
        slot.checklist = updated
        slot.refreshChecklistStatus()
        guard save(in: context) else { return }
        HapticService.impactMedium()
        refreshAlerts(for: slot)
    }

    func markAsPublished(
        _ slot: YouTubeSlot,
        allSlots: [YouTubeSlot],
        settings: AppSettingsStore,
        in context: ModelContext
    ) {
        guard !slot.isPublished else { return }
        slot.status = .published
        slot.publishedAt = .now
        guard save(in: context) else { return }
        cancelAlerts(for: slot.id)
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
        slot.status = .draft
        slot.refreshChecklistStatus()
        guard save(in: context) else { return }
        HapticService.selection()
        refreshAlerts(for: slot)
    }

    @discardableResult
    func deleteSlot(_ slot: YouTubeSlot, in context: ModelContext, reportsError: Bool = true) -> Bool {
        let id = slot.id
        context.delete(slot)
        guard save(in: context, reportsError: reportsError) else { return false }
        cancelAlerts(for: id)
        HapticService.warning()
        return true
    }

    private func save(in context: ModelContext, reportsError: Bool = true) -> Bool {
        do {
            try context.save()
            return true
        } catch {
            context.rollback()
            if reportsError {
                errorMessage = "Perubahan jadwal gagal disimpan. Coba lagi."
            }
            return false
        }
    }

    private func refreshAlerts(for slot: YouTubeSlot) {
        let id = slot.id
        let previous = pendingAlertUpdates[id]
        previous?.cancel()
        pendingAlertUpdates[id] = Task { [weak self] in
            await previous?.value
            guard !Task.isCancelled, let self else { return }
            await alertEngine.syncAlerts(for: slot)
            if !Task.isCancelled {
                pendingAlertUpdates[id] = nil
            }
        }
    }

    private func cancelAlerts(for id: UUID) {
        let previous = pendingAlertUpdates[id]
        previous?.cancel()
        pendingAlertUpdates[id] = Task { [weak self] in
            await previous?.value
            guard !Task.isCancelled, let self else { return }
            alertEngine.cancelAllAlerts(for: id)
            pendingAlertUpdates[id] = nil
        }
    }
}
