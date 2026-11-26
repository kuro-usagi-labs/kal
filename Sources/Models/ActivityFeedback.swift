import Foundation
import SwiftData

@Model
final class ActivityFeedback {
    @Attribute(.unique) var id: UUID
    var sourceType: String
    var sourceID: UUID
    var activityTitle: String
    var normalizedActivityTitle: String
    var ratingRaw: String
    var note: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        sourceType: String,
        sourceID: UUID,
        activityTitle: String,
        rating: FeedbackRating,
        note: String = "",
        createdAt: Date = .now
    ) {
        let trimmedTitle = activityTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        self.id = id
        self.sourceType = sourceType
        self.sourceID = sourceID
        self.activityTitle = trimmedTitle
        self.normalizedActivityTitle = ScheduleItem.normalize(trimmedTitle)
        self.ratingRaw = rating.rawValue
        self.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        self.createdAt = createdAt
    }

    var rating: FeedbackRating {
        get { FeedbackRating(rawValue: ratingRaw) ?? .okay }
        set { ratingRaw = newValue.rawValue }
    }
}
