import Foundation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct KalaBackupPayload: Codable {
    var version: Int = 2
    var exportedAt: Date = .now
    var schedules: [ScheduleDTO]
    var youtubeSlots: [YouTubeSlotDTO]
    var notes: [ReminderNoteDTO]
    var feedbacks: [ActivityFeedbackDTO]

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

    var totalAdded: Int {
        schedulesAdded + youtubeSlotsAdded + notesAdded + feedbacksAdded
    }
}

@MainActor
enum DataExportService {
    static func exportJSON(from context: ModelContext) throws -> Data {
        let schedules = (try? context.fetch(FetchDescriptor<ScheduleItem>())) ?? []
        let slots = (try? context.fetch(FetchDescriptor<YouTubeSlot>())) ?? []
        let notes = (try? context.fetch(FetchDescriptor<ReminderNote>())) ?? []
        let feedbacks = (try? context.fetch(FetchDescriptor<ActivityFeedback>())) ?? []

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
                    tagsText: $0.tagsText, publishedAt: $0.publishedAt, createdAt: $0.createdAt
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

        let existingScheduleIDs = Set(((try? context.fetch(FetchDescriptor<ScheduleItem>())) ?? []).map(\.id))
        let existingSlotIDs = Set(((try? context.fetch(FetchDescriptor<YouTubeSlot>())) ?? []).map(\.id))
        let existingNoteIDs = Set(((try? context.fetch(FetchDescriptor<ReminderNote>())) ?? []).map(\.id))
        let existingFeedbackIDs = Set(((try? context.fetch(FetchDescriptor<ActivityFeedback>())) ?? []).map(\.id))

        var sCount = 0
        for dto in payload.schedules where !existingScheduleIDs.contains(dto.id) {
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
        for dto in payload.youtubeSlots where !existingSlotIDs.contains(dto.id) {
            let slot = YouTubeSlot(
                id: dto.id, videoTitle: dto.videoTitle,
                format: VideoFormat(rawValue: dto.formatRaw) ?? .shorts,
                publishDate: dto.publishDate,
                status: UploadStatus(rawValue: dto.statusRaw) ?? .draft,
                checklist: dto.checklist, notes: dto.notes,
                hookText: dto.hookText ?? "", descriptionText: dto.descriptionText ?? "",
                tagsText: dto.tagsText ?? "", publishedAt: dto.publishedAt, createdAt: dto.createdAt
            )
            context.insert(slot)
            yCount += 1
        }

        var nCount = 0
        for dto in payload.notes where !existingNoteIDs.contains(dto.id) {
            let note = ReminderNote(
                id: dto.id, title: dto.title, content: dto.content,
                isPinned: dto.isPinned, reminderDate: dto.reminderDate,
                isReminderDone: dto.isReminderDone, createdAt: dto.createdAt, updatedAt: dto.updatedAt
            )
            context.insert(note)
            nCount += 1
        }

        var fCount = 0
        for dto in payload.feedbacks where !existingFeedbackIDs.contains(dto.id) {
            let fb = ActivityFeedback(
                id: dto.id, sourceType: dto.sourceType, sourceID: dto.sourceID,
                activityTitle: dto.activityTitle,
                rating: FeedbackRating(rawValue: dto.ratingRaw) ?? .okay,
                note: dto.note, createdAt: dto.createdAt
            )
            context.insert(fb)
            fCount += 1
        }

        try context.save()
        return RestoreSummary(schedulesAdded: sCount, youtubeSlotsAdded: yCount, notesAdded: nCount, feedbacksAdded: fCount)
    }
}
