import Foundation
import SwiftData

@Model
final class YouTubeSlot {
    @Attribute(.unique) var id: UUID
    var videoTitle: String
    var formatRaw: String
    var publishDate: Date
    var statusRaw: String
    var checklist: [ChecklistItem]
    var notes: String
    var hookText: String = ""
    var descriptionText: String = ""
    var tagsText: String = ""
    var publishedAt: Date?
    var createdAt: Date
    var channelID: UUID?

    init(
        id: UUID = UUID(),
        videoTitle: String,
        format: VideoFormat = .shorts,
        publishDate: Date,
        status: UploadStatus = .draft,
        checklist: [ChecklistItem]? = nil,
        notes: String = "",
        hookText: String = "",
        descriptionText: String = "",
        tagsText: String = "",
        publishedAt: Date? = nil,
        createdAt: Date = .now,
        channelID: UUID? = nil
    ) {
        self.id = id
        self.videoTitle = videoTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        self.formatRaw = format.rawValue
        self.publishDate = publishDate
        self.statusRaw = status.rawValue
        self.checklist = checklist ?? ChecklistItem.defaultYouTubeChecklist(for: format)
        self.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        self.hookText = hookText.trimmingCharacters(in: .whitespacesAndNewlines)
        self.descriptionText = descriptionText.trimmingCharacters(in: .whitespacesAndNewlines)
        self.tagsText = tagsText.trimmingCharacters(in: .whitespacesAndNewlines)
        self.publishedAt = publishedAt
        self.createdAt = createdAt
        self.channelID = channelID
    }

    var format: VideoFormat {
        get { VideoFormat(rawValue: formatRaw) ?? .shorts }
        set { formatRaw = newValue.rawValue }
    }

    var status: UploadStatus {
        get { UploadStatus(rawValue: statusRaw) ?? .draft }
        set { statusRaw = newValue.rawValue }
    }

    var completedChecklistCount: Int {
        checklist.filter(\.isDone).count
    }

    var checklistProgress: Double {
        guard !checklist.isEmpty else { return 1 }
        return Double(completedChecklistCount) / Double(checklist.count)
    }

    var isChecklistComplete: Bool {
        completedChecklistCount == checklist.count
    }

    var isPublished: Bool {
        status == .published
    }

    func refreshChecklistStatus() {
        guard !isPublished else { return }
        status = isChecklistComplete ? .ready : (completedChecklistCount > 0 ? .inProgress : .draft)
    }

    var isPublishedOnTime: Bool {
        guard let publishedAt, isPublished else { return false }
        return publishedAt <= publishDate.addingTimeInterval(300)
    }

    var hasCopyableMetadata: Bool {
        !hookText.isEmpty || !descriptionText.isEmpty || !tagsText.isEmpty
    }

    func isInCriticalWindow(referenceDate: Date = .now) -> Bool {
        guard !isPublished && !isChecklistComplete else { return false }
        let remaining = publishDate.timeIntervalSince(referenceDate)
        return remaining > 0 && remaining <= 7200
    }
}
