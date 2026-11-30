import Foundation
import SwiftData
import XCTest
@testable import Kala

final class KalaPersistenceTests: XCTestCase {
    @MainActor
    func testLegacyYouTubeSlotSurvivesUpgradeWithoutChannel() throws {
        let url = try makeStoreURL()
        let id = UUID()
        try writeLegacySlot(id: id, at: url)

        let store = try openStore(schema: KalaApp.schema, at: url)
        let slots = try store.mainContext.fetch(FetchDescriptor<YouTubeSlot>())
        let slot = try XCTUnwrap(slots.first)
        XCTAssertEqual(slots.count, 1)
        XCTAssertEqual(slot.id, id)
        XCTAssertEqual(slot.videoTitle, "Video lama")
        XCTAssertEqual(slot.notes, "Catatan lama")
        XCTAssertEqual(slot.hookText, "Hook lama")
        XCTAssertEqual(slot.checklist.first?.title, "Cek audio")
        XCTAssertNil(slot.channelID)

        let channel = YouTubeChannel(name: "Channel Utama", handle: "@channelutama")
        store.mainContext.insert(channel)
        slot.channelID = channel.id
        try store.mainContext.save()

        let restored = try openStore(schema: KalaApp.schema, at: url)
        XCTAssertEqual(try restored.mainContext.fetch(FetchDescriptor<YouTubeSlot>()).first?.channelID, channel.id)
    }

    @MainActor
    func testSavingsAndWishlistSurviveReopeningStore() throws {
        let url = try makeStoreURL()
        try writeGoals(at: url)

        let store = try openStore(schema: KalaApp.schema, at: url)
        let context = store.mainContext
        let goal = try XCTUnwrap(context.fetch(FetchDescriptor<SavingsGoal>()).first)
        XCTAssertEqual(goal.saved, 350_000)
        XCTAssertEqual(goal.remaining, 150_000)
        XCTAssertEqual(goal.progress, 0.7, accuracy: 0.001)
        XCTAssertFalse(goal.isComplete)
        let wish = try XCTUnwrap(context.fetch(FetchDescriptor<WishlistItem>()).first)
        XCTAssertTrue(wish.isComplete)
        wish.completedAt = nil
        context.delete(goal)
        try context.save()

        let restored = try openStore(schema: KalaApp.schema, at: url)
        XCTAssertTrue(try restored.mainContext.fetch(FetchDescriptor<SavingsDeposit>()).isEmpty)
        XCTAssertEqual(try restored.mainContext.fetch(FetchDescriptor<WishlistItem>()).first?.isComplete, false)
    }

    func testRupiahAcceptsWholeAmountsAndRejectsInvalidGrouping() {
        XCTAssertEqual(Rupiah.amount(from: " 1.250.000 "), 1_250_000)
        XCTAssertEqual(Rupiah.amount(from: "50000"), 50_000)
        for invalid in ["0", "-500", "1.5", "1,5", "5..000", "Rp500", "9223372036854775808"] {
            XCTAssertNil(Rupiah.amount(from: invalid), invalid)
        }
    }

    @MainActor
    func testBackupRestoresChannelAndGoalsWithoutDuplicatingRecords() throws {
        let source = try makeMemoryStore()
        let original = source.mainContext
        let channel = YouTubeChannel(name: "Channel Utama")
        let goal = SavingsGoal(title: "Kamera", target: 500_000, deadline: nil, notes: "")
        let deposit = SavingsDeposit(amount: 150_000, date: .now, notes: "Setoran pertama")
        original.insert(channel)
        original.insert(YouTubeSlot(videoTitle: "Video baru", publishDate: .now, channelID: channel.id))
        original.insert(goal)
        original.insert(deposit)
        goal.deposits.append(deposit)
        original.insert(WishlistItem(
            title: "Trip", category: "Perjalanan", estimatedCost: nil,
            notes: "", link: "", completedAt: .now
        ))
        try original.save()

        let data = try DataExportService.exportJSON(from: original)
        let destination = try makeMemoryStore()
        let restored = destination.mainContext
        XCTAssertEqual(try DataExportService.importJSON(from: data, into: restored).totalAdded, 5)
        XCTAssertEqual(try DataExportService.importJSON(from: data, into: restored).totalAdded, 0)
        XCTAssertEqual(try restored.fetch(FetchDescriptor<YouTubeSlot>()).first?.channelID, channel.id)
        XCTAssertEqual(try restored.fetch(FetchDescriptor<SavingsGoal>()).first?.saved, 150_000)
        XCTAssertEqual(try restored.fetch(FetchDescriptor<WishlistItem>()).first?.isComplete, true)
    }

    @MainActor
    func testBackupVersionTwoDoesNotRequireNewFields() throws {
        let data = Data("""
            {
              "version": 2,
              "exportedAt": "2026-01-01T00:00:00Z",
              "schedules": [],
              "youtubeSlots": [{
                "id": "34C677FE-517C-44C0-8DA6-90CBFB35802C",
                "videoTitle": "Video lama",
                "formatRaw": "Shorts",
                "publishDate": "2026-01-02T00:00:00Z",
                "statusRaw": "Draft",
                "checklist": [],
                "notes": "",
                "createdAt": "2026-01-01T00:00:00Z"
              }],
              "notes": [],
              "feedbacks": []
            }
            """.utf8)
        let store = try makeMemoryStore()
        let context = store.mainContext
        let summary = try DataExportService.importJSON(from: data, into: context)
        let slot = try XCTUnwrap(context.fetch(FetchDescriptor<YouTubeSlot>()).first)
        XCTAssertEqual(summary.totalAdded, 1)
        XCTAssertEqual(slot.videoTitle, "Video lama")
        XCTAssertNil(slot.channelID)
    }

    @MainActor
    private func makeMemoryStore() throws -> ModelContainer {
        let schema = KalaApp.schema
        return try ModelContainer(for: schema, configurations: [
            ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        ])
    }

    private func makeStoreURL() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        addTeardownBlock { try FileManager.default.removeItem(at: folder) }
        return folder.appendingPathComponent("Kala.store")
    }

    private func openStore(schema: Schema, at url: URL) throws -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    @MainActor
    private func writeLegacySlot(id: UUID, at url: URL) throws {
        let schema = Schema([ScheduleItem.self, Legacy.YouTubeSlot.self, ReminderNote.self, ActivityFeedback.self])
        let store = try openStore(schema: schema, at: url)
        store.mainContext.insert(Legacy.YouTubeSlot(id: id))
        try store.mainContext.save()
    }

    @MainActor
    private func writeGoals(at url: URL) throws {
        let store = try openStore(schema: KalaApp.schema, at: url)
        let context = store.mainContext
        let goal = SavingsGoal(title: "Kamera", target: 500_000, deadline: nil, notes: "")
        context.insert(goal)
        let amounts: [Int64] = [200_000, 150_000]
        for amount in amounts {
            let deposit = SavingsDeposit(amount: amount, date: .now, notes: "")
            context.insert(deposit)
            goal.deposits.append(deposit)
        }
        let wish = WishlistItem(title: "Trip", category: "Perjalanan", estimatedCost: nil, notes: "", link: "")
        wish.completedAt = .now
        context.insert(wish)
        try context.save()
    }

    private enum Legacy {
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

            init(id: UUID) {
                self.id = id
                videoTitle = "Video lama"
                formatRaw = "Shorts"
                publishDate = .now
                statusRaw = "Draft"
                checklist = [ChecklistItem(title: "Cek audio")]
                notes = "Catatan lama"
                hookText = "Hook lama"
                createdAt = .now
            }
        }
    }
}
