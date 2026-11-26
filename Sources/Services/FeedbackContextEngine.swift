import Foundation
import SwiftData

@MainActor
struct FeedbackContextEngine {
    func latestFeedback(for rawTitle: String, in context: ModelContext) -> ActivityFeedback? {
        let normalizedInput = ScheduleItem.normalize(rawTitle)
        guard !normalizedInput.isEmpty else { return nil }

        let descriptor = FetchDescriptor<ActivityFeedback>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        guard let allFeedbacks = try? context.fetch(descriptor) else {
            return nil
        }

        let nonEmptyFeedbacks = allFeedbacks.filter { !$0.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        if let exactMatch = nonEmptyFeedbacks.first(where: { $0.normalizedActivityTitle == normalizedInput }) {
            return exactMatch
        }

        let inputKeywords = meaningfulKeywords(from: normalizedInput)
        guard !inputKeywords.isEmpty else { return nil }

        return nonEmptyFeedbacks.first { feedback in
            let feedbackKeywords = meaningfulKeywords(from: feedback.normalizedActivityTitle)
            return !inputKeywords.isDisjoint(with: feedbackKeywords)
        }
    }

    private func meaningfulKeywords(from normalizedText: String) -> Set<String> {
        let tokens = normalizedText
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count > 3 }
        return Set(tokens)
    }
}
