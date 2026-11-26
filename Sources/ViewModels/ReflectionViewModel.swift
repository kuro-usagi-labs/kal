import Foundation
import Observation
import SwiftData

enum ReflectionFilterOption: String, CaseIterable, Identifiable {
    case all = "Semua"
    case smooth = "Lancar"
    case okay = "Cukup"
    case struggled = "Keteteran"

    var id: String { rawValue }
}

struct WeeklyReflectionMetrics {
    let totalCompleted: Int
    let smoothCount: Int
    let smoothPercentage: Int
    let onTimeYouTubeUploads: Int
}

struct ReflectionDaySection: Identifiable {
    let id: Date
    let title: String
    let items: [ActivityFeedback]
}

@MainActor
@Observable
final class ReflectionViewModel {
    var selectedFilter: ReflectionFilterOption = .all
    var selectedRange: ReflectionTimeRange = .sevenDays
    var isShowingAddSheet = false
    var editingFeedback: ActivityFeedback?

    func weeklyMetrics(
        feedbacks: [ActivityFeedback],
        schedules: [ScheduleItem],
        youtubeSlots: [YouTubeSlot],
        referenceDate: Date = .now
    ) -> WeeklyReflectionMetrics {
        let calendar = Calendar.current
        let cutoff = calendar.date(byAdding: .day, value: -selectedRange.rawValue, to: referenceDate) ?? referenceDate

        let recentFeedbacks = feedbacks.filter { $0.createdAt >= cutoff }
        let completedSchedules = schedules.filter { item in
            guard item.isCompleted, let completedAt = item.completedAt else { return false }
            return completedAt >= cutoff
        }.count

        let publishedSlots = youtubeSlots.filter { slot in
            guard slot.isPublished, let publishedAt = slot.publishedAt else { return false }
            return publishedAt >= cutoff
        }

        let totalCompleted = max(recentFeedbacks.count, completedSchedules + publishedSlots.count)
        let smoothCount = recentFeedbacks.filter { $0.rating == .smooth }.count
        let smoothPercentage = recentFeedbacks.isEmpty
            ? 0
            : Int((Double(smoothCount) / Double(recentFeedbacks.count) * 100).rounded())
        let onTimeUploads = publishedSlots.filter(\.isPublishedOnTime).count

        return WeeklyReflectionMetrics(
            totalCompleted: totalCompleted, smoothCount: smoothCount,
            smoothPercentage: smoothPercentage, onTimeYouTubeUploads: onTimeUploads
        )
    }

    func dailyActivityPoints(
        feedbacks: [ActivityFeedback],
        schedules: [ScheduleItem],
        youtubeSlots: [YouTubeSlot],
        referenceDate: Date = .now
    ) -> [DailyActivityPoint] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: referenceDate)
        let days = selectedRange.rawValue

        var countsByDay: [Date: Int] = [:]
        for item in schedules where item.isCompleted {
            if let date = item.completedAt {
                countsByDay[calendar.startOfDay(for: date), default: 0] += 1
            }
        }
        for slot in youtubeSlots where slot.isPublished {
            if let date = slot.publishedAt {
                countsByDay[calendar.startOfDay(for: date), default: 0] += 1
            }
        }
        for fb in feedbacks where fb.sourceType == "manual" {
            countsByDay[calendar.startOfDay(for: fb.createdAt), default: 0] += 1
        }

        return (0..<days).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            return DailyActivityPoint(id: day, date: day, label: "", count: countsByDay[day] ?? 0)
        }
    }

    func ratingBreakdown(from feedbacks: [ActivityFeedback], referenceDate: Date = .now) -> [RatingBreakdownPoint] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -selectedRange.rawValue, to: referenceDate) ?? referenceDate
        let recent = feedbacks.filter { $0.createdAt >= cutoff }
        return FeedbackRating.allCases.map { rating in
            RatingBreakdownPoint(id: rating, rating: rating, count: recent.filter { $0.rating == rating }.count)
        }
    }

    func activeStreakDays(
        feedbacks: [ActivityFeedback],
        schedules: [ScheduleItem],
        youtubeSlots: [YouTubeSlot],
        referenceDate: Date = .now
    ) -> Int {
        let calendar = Calendar.current
        var activeDays = Set<Date>()
        for item in schedules where item.isCompleted {
            if let d = item.completedAt { activeDays.insert(calendar.startOfDay(for: d)) }
        }
        for slot in youtubeSlots where slot.isPublished {
            if let d = slot.publishedAt { activeDays.insert(calendar.startOfDay(for: d)) }
        }
        for fb in feedbacks {
            activeDays.insert(calendar.startOfDay(for: fb.createdAt))
        }

        let today = calendar.startOfDay(for: referenceDate)
        var streak = 0
        for offset in 0..<365 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { break }
            if activeDays.contains(day) {
                streak += 1
            } else if offset == 0 {
                continue
            } else {
                break
            }
        }
        return streak
    }

    func groupedSections(from feedbacks: [ActivityFeedback]) -> [ReflectionDaySection] {
        let filtered: [ActivityFeedback]
        switch selectedFilter {
        case .all: filtered = feedbacks
        case .smooth: filtered = feedbacks.filter { $0.rating == .smooth }
        case .okay: filtered = feedbacks.filter { $0.rating == .okay }
        case .struggled: filtered = feedbacks.filter { $0.rating == .struggled }
        }

        let calendar = Calendar.current
        let sorted = filtered.sorted { $0.createdAt > $1.createdAt }
        let grouped = Dictionary(grouping: sorted) { calendar.startOfDay(for: $0.createdAt) }

        return grouped.keys.sorted(by: >).map { day in
            ReflectionDaySection(
                id: day,
                title: KalaDateFormatters.friendlySectionDate(for: day, calendar: calendar),
                items: grouped[day] ?? []
            )
        }
    }

    func saveFeedback(
        sourceType: String, sourceID: UUID, activityTitle: String,
        rating: FeedbackRating, note: String, in context: ModelContext
    ) {
        let entry = ActivityFeedback(
            sourceType: sourceType, sourceID: sourceID,
            activityTitle: activityTitle, rating: rating, note: note
        )
        context.insert(entry)
        try? context.save()
        HapticService.success()
    }

    func updateFeedback(_ feedback: ActivityFeedback, rating: FeedbackRating, note: String, in context: ModelContext) {
        feedback.rating = rating
        feedback.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        try? context.save()
        HapticService.success()
    }

    func deleteFeedback(_ feedback: ActivityFeedback, in context: ModelContext) {
        context.delete(feedback)
        try? context.save()
        HapticService.warning()
    }
}
