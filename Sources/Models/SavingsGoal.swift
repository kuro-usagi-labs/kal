import Foundation
import SwiftData

@Model
final class SavingsGoal {
    var id: UUID
    var title: String
    var target: Int64
    var deadline: Date?
    var notes: String
    var createdAt: Date
    @Relationship(deleteRule: .cascade, inverse: \SavingsDeposit.goal)
    var deposits: [SavingsDeposit] = []

    init(id: UUID = UUID(), title: String, target: Int64, deadline: Date?, notes: String, createdAt: Date = .now) {
        self.id = id
        self.title = title
        self.target = target
        self.deadline = deadline
        self.notes = notes
        self.createdAt = createdAt
    }

    var saved: Int64 { deposits.reduce(0) { $0 + $1.amount } }
    var isComplete: Bool { saved >= target }
    var remaining: Int64 { max(0, target - saved) }
    var progress: Double { min(1, Double(saved) / Double(max(1, target))) }
}

@Model
final class SavingsDeposit {
    var id: UUID
    var amount: Int64
    var date: Date
    var notes: String
    var goal: SavingsGoal?

    init(id: UUID = UUID(), amount: Int64, date: Date, notes: String) {
        self.id = id
        self.amount = amount
        self.date = date
        self.notes = notes
    }
}
