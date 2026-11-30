import Foundation
import SwiftData

@Model
final class WishlistItem {
    var id: UUID
    var title: String
    var category: String
    var estimatedCost: Int64?
    var notes: String
    var link: String
    var completedAt: Date?
    var createdAt: Date

    init(
        id: UUID = UUID(), title: String, category: String, estimatedCost: Int64?, notes: String,
        link: String, completedAt: Date? = nil, createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.category = category
        self.estimatedCost = estimatedCost
        self.notes = notes
        self.link = link
        self.completedAt = completedAt
        self.createdAt = createdAt
    }

    var isComplete: Bool { completedAt != nil }
}
