import Foundation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct KalaBackupPayload: Codable {
    static let currentVersion = 3

    var version: Int = KalaBackupPayload.currentVersion
    var exportedAt: Date = .now
    var schedules: [ScheduleDTO]
    var youtubeSlots: [YouTubeSlotDTO]
    var notes: [ReminderNoteDTO]
    var feedbacks: [ActivityFeedbackDTO]
    var youtubeChannels: [YouTubeChannelDTO]?
    var savingsGoals: [SavingsGoalDTO]?
    var savingsDeposits: [SavingsDepositDTO]?
    var wishlistItems: [WishlistItemDTO]?

    struct ScheduleDTO: Codable {
        var id: UUID
        var title: String
        var scheduledDate: Date
        var categoryRaw: String
        var repeatRuleRaw: String
        var notes: String
        var reminderOffsets: [Int]
        var isCompleted: Bool
        var completedAt: Date?
        var createdAt: Date
    }

    struct YouTubeSlotDTO: Codable {
        var id: UUID
        var videoTitle: String
        var formatRaw: String
        var publishDate: Date
        var statusRaw: String
        var checklist: [ChecklistItem]
        var notes: String
        var hookText: String?
        var descriptionText: String?
        var tagsText: String?
        var publishedAt: Date?
        var createdAt: Date
        var channelID: UUID?
    }

    struct YouTubeChannelDTO: Codable {
        var id: UUID
        var name: String
        var handle: String
        var notes: String
    }

    struct ReminderNoteDTO: Codable {
        var id: UUID
        var title: String
        var content: String
        var isPinned: Bool
        var reminderDate: Date?
        var isReminderDone: Bool
        var createdAt: Date
        var updatedAt: Date
    }

    struct ActivityFeedbackDTO: Codable {
        var id: UUID
        var sourceType: String
        var sourceID: UUID
        var activityTitle: String
        var ratingRaw: String
        var note: String
        var createdAt: Date
    }

    struct SavingsGoalDTO: Codable {
        var id: UUID
        var title: String
        var target: Int64
        var deadline: Date?
        var notes: String
        var createdAt: Date
    }

    struct SavingsDepositDTO: Codable {
        var id: UUID
        var goalID: UUID?
        var amount: Int64
        var date: Date
        var notes: String
    }

    struct WishlistItemDTO: Codable {
        var id: UUID
        var title: String
        var category: String
        var estimatedCost: Int64?
        var notes: String
        var link: String
        var completedAt: Date?
        var createdAt: Date
    }
}

struct KalaBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data = Data()) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        self.data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct RestoreSummary {
    let schedulesAdded: Int
    let youtubeSlotsAdded: Int
    let notesAdded: Int
    let feedbacksAdded: Int
    let youtubeChannelsAdded: Int
    let savingsGoalsAdded: Int
    let savingsDepositsAdded: Int
    let wishlistItemsAdded: Int

    var totalAdded: Int {
        schedulesAdded + youtubeSlotsAdded + notesAdded + feedbacksAdded
            + youtubeChannelsAdded + savingsGoalsAdded + savingsDepositsAdded + wishlistItemsAdded
    }
}

@MainActor
enum DataExportService {
    private enum RestoreError: Error {
        case invalidSavingsData
    }

    static func exportJSON(from context: ModelContext) throws -> Data {
        let schedules = try context.fetch(FetchDescriptor<ScheduleItem>())
        let slots = try context.fetch(FetchDescriptor<YouTubeSlot>())
        let notes = try context.fetch(FetchDescriptor<ReminderNote>())
        let feedbacks = try context.fetch(FetchDescriptor<ActivityFeedback>())
        let channels = try context.fetch(FetchDescriptor<YouTubeChannel>())
        let goals = try context.fetch(FetchDescriptor<SavingsGoal>())
        let deposits = try context.fetch(FetchDescriptor<SavingsDeposit>())
        let wishlist = try context.fetch(FetchDescriptor<WishlistItem>())

        let payload = KalaBackupPayload(
            schedules: schedules.map {
                .init(
                    id: $0.id, title: $0.title, scheduledDate: $0.scheduledDate,
                    categoryRaw: $0.categoryRaw, repeatRuleRaw: $0.repeatRuleRaw,
                    notes: $0.notes, reminderOffsets: $0.reminderOffsets,
                    isCompleted: $0.isCompleted, completedAt: $0.completedAt, createdAt: $0.createdAt
                )
            },
            youtubeSlots: slots.map {
                .init(
                    id: $0.id, videoTitle: $0.videoTitle, formatRaw: $0.formatRaw,
                    publishDate: $0.publishDate, statusRaw: $0.statusRaw, checklist: $0.checklist,
                    notes: $0.notes, hookText: $0.hookText, descriptionText: $0.descriptionText,
                    tagsText: $0.tagsText, publishedAt: $0.publishedAt, createdAt: $0.createdAt,
                    channelID: $0.channelID
                )
            },
            notes: notes.map {
                .init(
                    id: $0.id, title: $0.title, content: $0.content, isPinned: $0.isPinned,
                    reminderDate: $0.reminderDate, isReminderDone: $0.isReminderDone,
                    createdAt: $0.createdAt, updatedAt: $0.updatedAt
                )
            },
            feedbacks: feedbacks.map {
                .init(
                    id: $0.id, sourceType: $0.sourceType, sourceID: $0.sourceID,
                    activityTitle: $0.activityTitle, ratingRaw: $0.ratingRaw,
                    note: $0.note, createdAt: $0.createdAt
                )
            },
            youtubeChannels: channels.map {
                .init(id: $0.id, name: $0.name, handle: $0.handle, notes: $0.notes)
            },
            savingsGoals: goals.map {
                .init(
                    id: $0.id, title: $0.title, target: $0.target, deadline: $0.deadline,
                    notes: $0.notes, createdAt: $0.createdAt
                )
            },
            savingsDeposits: deposits.map {
                .init(id: $0.id, goalID: $0.goal?.id, amount: $0.amount, date: $0.date, notes: $0.notes)
            },
            wishlistItems: wishlist.map {
                .init(
                    id: $0.id, title: $0.title, category: $0.category, estimatedCost: $0.estimatedCost,
                    notes: $0.notes, link: $0.link, completedAt: $0.completedAt, createdAt: $0.createdAt
                )
            }
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(payload)
    }

    static func importJSON(from data: Data, into context: ModelContext) throws -> RestoreSummary {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let payload = try decoder.decode(KalaBackupPayload.self, from: data)

        var existingScheduleIDs = Set(try context.fetch(FetchDescriptor<ScheduleItem>()).map(\.id))
        var existingSlotIDs = Set(try context.fetch(FetchDescriptor<YouTubeSlot>()).map(\.id))
        var existingNoteIDs = Set(try context.fetch(FetchDescriptor<ReminderNote>()).map(\.id))
        var existingFeedbackIDs = Set(try context.fetch(FetchDescriptor<ActivityFeedback>()).map(\.id))
        var existingChannelIDs = Set(try context.fetch(FetchDescriptor<YouTubeChannel>()).map(\.id))
        var existingDepositIDs = Set(try context.fetch(FetchDescriptor<SavingsDeposit>()).map(\.id))
        var existingWishlistIDs = Set(try context.fetch(FetchDescriptor<WishlistItem>()).map(\.id))
        let existingGoals = try context.fetch(FetchDescriptor<SavingsGoal>())
        var goalsByID = Dictionary(existingGoals.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var existingGoalIDs = Set(goalsByID.keys)

        let goalsToRestore = (payload.savingsGoals ?? []).filter { existingGoalIDs.insert($0.id).inserted }
        let depositsToRestore = (payload.savingsDeposits ?? []).filter { existingDepositIDs.insert($0.id).inserted }
        try validateSavings(goalsToRestore, deposits: depositsToRestore, existingGoals: goalsByID)

        var channelsAdded = 0
        for dto in payload.youtubeChannels ?? [] where existingChannelIDs.insert(dto.id).inserted {
            let channel = YouTubeChannel(name: dto.name, handle: dto.handle, notes: dto.notes)
            channel.id = dto.id
            context.insert(channel)
            channelsAdded += 1
        }

        var sCount = 0
        for dto in payload.schedules where existingScheduleIDs.insert(dto.id).inserted {
            let item = ScheduleItem(
                id: dto.id, title: dto.title, scheduledDate: dto.scheduledDate,
                category: ScheduleCategory(rawValue: dto.categoryRaw) ?? .routine,
                repeatRule: RepeatRule(rawValue: dto.repeatRuleRaw) ?? .none,
                notes: dto.notes, reminderOffsets: dto.reminderOffsets,
                isCompleted: dto.isCompleted, completedAt: dto.completedAt, createdAt: dto.createdAt
            )
            context.insert(item)
            sCount += 1
        }

        var yCount = 0
        for dto in payload.youtubeSlots where existingSlotIDs.insert(dto.id).inserted {
            let slot = YouTubeSlot(
                id: dto.id, videoTitle: dto.videoTitle,
                format: VideoFormat(rawValue: dto.formatRaw) ?? .shorts,
                publishDate: dto.publishDate,
                status: UploadStatus(rawValue: dto.statusRaw) ?? .draft,
                checklist: dto.checklist, notes: dto.notes,
                hookText: dto.hookText ?? "", descriptionText: dto.descriptionText ?? "",
                tagsText: dto.tagsText ?? "", publishedAt: dto.publishedAt, createdAt: dto.createdAt,
                channelID: dto.channelID.flatMap { existingChannelIDs.contains($0) ? $0 : nil }
            )
            context.insert(slot)
            yCount += 1
        }

        var nCount = 0
        for dto in payload.notes where existingNoteIDs.insert(dto.id).inserted {
            let note = ReminderNote(
                id: dto.id, title: dto.title, content: dto.content,
                isPinned: dto.isPinned, reminderDate: dto.reminderDate,
                isReminderDone: dto.isReminderDone, createdAt: dto.createdAt, updatedAt: dto.updatedAt
            )
            context.insert(note)
            nCount += 1
        }

        var fCount = 0
        for dto in payload.feedbacks where existingFeedbackIDs.insert(dto.id).inserted {
            let fb = ActivityFeedback(
                id: dto.id, sourceType: dto.sourceType, sourceID: dto.sourceID,
                activityTitle: dto.activityTitle,
                rating: FeedbackRating(rawValue: dto.ratingRaw) ?? .okay,
                note: dto.note, createdAt: dto.createdAt
            )
            context.insert(fb)
            fCount += 1
        }

        for dto in goalsToRestore {
            let goal = SavingsGoal(
                id: dto.id, title: dto.title, target: dto.target, deadline: dto.deadline,
                notes: dto.notes, createdAt: dto.createdAt
            )
            context.insert(goal)
            goalsByID[dto.id] = goal
        }

        for dto in depositsToRestore {
            let deposit = SavingsDeposit(id: dto.id, amount: dto.amount, date: dto.date, notes: dto.notes)
            context.insert(deposit)
            deposit.goal = dto.goalID.flatMap { goalsByID[$0] }
        }

        var wishlistItemsAdded = 0
        for dto in payload.wishlistItems ?? [] where existingWishlistIDs.insert(dto.id).inserted {
            let item = WishlistItem(
                id: dto.id, title: dto.title, category: dto.category, estimatedCost: dto.estimatedCost,
                notes: dto.notes, link: dto.link, completedAt: dto.completedAt, createdAt: dto.createdAt
            )
            context.insert(item)
            wishlistItemsAdded += 1
        }

        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        return RestoreSummary(
            schedulesAdded: sCount, youtubeSlotsAdded: yCount, notesAdded: nCount, feedbacksAdded: fCount,
            youtubeChannelsAdded: channelsAdded, savingsGoalsAdded: goalsToRestore.count,
            savingsDepositsAdded: depositsToRestore.count, wishlistItemsAdded: wishlistItemsAdded
        )
    }

    private static func validateSavings(
        _ newGoals: [KalaBackupPayload.SavingsGoalDTO],
        deposits: [KalaBackupPayload.SavingsDepositDTO],
        existingGoals: [UUID: SavingsGoal]
    ) throws {
        guard newGoals.allSatisfy({ $0.target > 0 }) else { throw RestoreError.invalidSavingsData }
        var totals = Dictionary(uniqueKeysWithValues: newGoals.map { ($0.id, Int64(0)) })
        for deposit in deposits {
            guard deposit.amount > 0, let goalID = deposit.goalID,
                  let saved = totals[goalID] ?? existingGoals[goalID]?.saved else {
                throw RestoreError.invalidSavingsData
            }
            let (total, overflow) = saved.addingReportingOverflow(deposit.amount)
            guard !overflow else { throw RestoreError.invalidSavingsData }
            totals[goalID] = total
        }
    }
}
