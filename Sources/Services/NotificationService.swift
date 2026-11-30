import Foundation
import os
import SwiftData
import UserNotifications

@MainActor
protocol NotificationServiceProtocol: AnyObject {
    func requestAuthorization() async -> Bool
    func authorizationStatus() async -> UNAuthorizationStatus
    func registerCategories()
    func scheduleNotifications(for item: ScheduleItem) async
    func cancelNotifications(for itemID: UUID)
    func scheduleYouTubeAlerts(for slot: YouTubeSlot) async
    func cancelYouTubeAlerts(for slotID: UUID)
    func scheduleNoteReminder(for note: ReminderNote) async
    func cancelNoteReminder(for noteID: UUID)
    func scheduleFocusComplete(title: String, finishDate: Date) async
    func cancelFocusComplete()
    func syncDailyBriefings(settings: AppSettingsStore) async
    func syncYouTubeRoutineReminders(routine: YouTubeUploadRoutine) async
}

@MainActor
final class NotificationService: NSObject, NotificationServiceProtocol {
    static let shared = NotificationService()

    static let actionableCategoryID = "KALA_ACTIONABLE"
    static let markDoneActionID = "MARK_DONE"
    static let snooze15MActionID = "SNOOZE_15M"
    private static let youtubePrepCategoryID = "KALA_YOUTUBE_PREP"
    private static let youtubePublishCategoryID = "KALA_YOUTUBE_PUBLISH"
    private static let openYouTubeActionID = "OPEN_YOUTUBE"
    private static let requestedFlagKey = "kala_has_requested_notification_permission"
    private static let focusTimerID = "kala_focus_timer_complete"
    private static let morningBriefingID = "kala_daily_morning_briefing"
    private static let eveningReviewID = "kala_daily_evening_review"
    private static let routinePrefix = "kala_yt_routine_"
    private static let logger = Logger(subsystem: "com.kala.lifeorganizer", category: "Notifications")
    private let center: UNUserNotificationCenter
    private weak var router: AppRouter?
    private var modelContainer: ModelContainer?
    override init() {
        self.center = UNUserNotificationCenter.current()
        super.init()
        self.center.delegate = self
    }
    func configure(modelContainer: ModelContainer, router: AppRouter) {
        self.modelContainer = modelContainer
        self.router = router
        registerCategories()
    }
    func requestAuthorizationIfNeeded() async -> Bool {
        let status = await authorizationStatus()
        if status == .authorized || status == .provisional || status == .ephemeral { return true }
        let defaults = UserDefaults.standard
        if status == .notDetermined && !defaults.bool(forKey: Self.requestedFlagKey) {
            defaults.set(true, forKey: Self.requestedFlagKey)
            return await requestAuthorization()
        }
        return false
    }
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            if granted { registerCategories() }
            return granted
        } catch {
            return false
        }
    }
    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }
    func registerCategories() {
        let doneAction = UNNotificationAction(identifier: Self.markDoneActionID, title: "Selesai", options: [])
        let snoozeAction = UNNotificationAction(identifier: Self.snooze15MActionID, title: "Tunda 15 Menit", options: [])
        let category = UNNotificationCategory(
            identifier: Self.actionableCategoryID, actions: [doneAction, snoozeAction], intentIdentifiers: [], options: []
        )
        let openYouTube = UNNotificationAction(
            identifier: Self.openYouTubeActionID, title: "Buka Jadwal", options: [.foreground]
        )
        let prepCategory = UNNotificationCategory(
            identifier: Self.youtubePrepCategoryID, actions: [openYouTube, snoozeAction],
            intentIdentifiers: [], options: []
        )
        let publishedAction = UNNotificationAction(
            identifier: Self.markDoneActionID, title: "Tandai Tayang", options: []
        )
        let publishCategory = UNNotificationCategory(
            identifier: Self.youtubePublishCategoryID, actions: [publishedAction, snoozeAction],
            intentIdentifiers: [], options: []
        )
        center.setNotificationCategories([category, prepCategory, publishCategory])
    }
    func scheduleNotifications(for item: ScheduleItem) async {
        cancelNotifications(for: item.id)
        guard !item.isCompleted else { return }
        let now = Date.now
        let safeTitle = sanitize(item.title, limit: 80)
        for offsetMinutes in item.reminderOffsets {
            let triggerDate = item.scheduledDate.addingTimeInterval(TimeInterval(-offsetMinutes * 60))
            guard triggerDate > now else { continue }
            let titleText = offsetMinutes == 0 ? "Waktunya: \(safeTitle)" : "\(offsetMinutes) Menit Lagi: \(safeTitle)"
            let bodyText = item.notes.isEmpty
                ? "Jadwal \(item.category.rawValue) pukul \(KalaDateFormatters.shortTime.string(from: item.scheduledDate))."
                : sanitize(item.notes, limit: 200)
            await enqueueNotification(
                identifier: "schedule_\(item.id.uuidString)_offset_\(offsetMinutes)",
                title: titleText, body: bodyText, triggerDate: triggerDate, interruptionLevel: .active,
                userInfo: ["entityType": "schedule", "entityID": item.id.uuidString, "title": safeTitle]
            )
        }
    }
    func cancelNotifications(for itemID: UUID) {
        let prefix = "schedule_\(itemID.uuidString)_offset_"
        let presetIDs = ReminderOffsetPreset.allCases.map { "\(prefix)\($0.rawValue)" }
        center.removePendingNotificationRequests(withIdentifiers: presetIDs)
        center.removeDeliveredNotifications(withIdentifiers: presetIDs)
        let notificationCenter = center
        Task {
            let requests = await notificationCenter.pendingNotificationRequests()
            let matching = requests.map(\.identifier).filter { $0.hasPrefix(prefix) }
            if !matching.isEmpty { notificationCenter.removePendingNotificationRequests(withIdentifiers: matching) }
        }
    }
    func scheduleYouTubeAlerts(for slot: YouTubeSlot) async {
        let id = slot.id
        guard !Task.isCancelled else { return }
        cancelYouTubeAlerts(for: id)
        guard !slot.isPublished else { return }

        let now = Date.now
        let safeTitle = sanitize(slot.videoTitle, limit: 80)
        let userInfo = ["entityType": "youtube", "entityID": id.uuidString, "title": safeTitle]
        let publishDate = slot.publishDate

        let prepDate = publishDate.addingTimeInterval(-7200)
        if !slot.isChecklistComplete && prepDate > now {
            await enqueueNotification(
                identifier: "youtube_\(id.uuidString)_prep_120",
                title: "H-2 Jam Upload YouTube",
                body: sanitize("H-2 Jam Upload: \(safeTitle) belum 100% siap. Cek daftar persiapan sekarang.", limit: 200),
                triggerDate: prepDate,
                interruptionLevel: .timeSensitive,
                userInfo: userInfo,
                categoryID: Self.youtubePrepCategoryID
            )
        }

        if !Task.isCancelled && !slot.isPublished && publishDate > now {
            await enqueueNotification(
                identifier: "youtube_\(id.uuidString)_publish_0",
                title: "Waktunya Upload / Cek Tayang",
                body: sanitize("Waktunya Upload / Cek Tayang: \(safeTitle)", limit: 200),
                triggerDate: publishDate,
                interruptionLevel: .active,
                userInfo: userInfo,
                categoryID: Self.youtubePublishCategoryID
            )
        }
        if Task.isCancelled || slot.isPublished {
            cancelYouTubeAlerts(for: id)
        }
    }

    func cancelYouTubeAlerts(for slotID: UUID) {
        let originalIDs = ["youtube_\(slotID.uuidString)_prep_120", "youtube_\(slotID.uuidString)_publish_0"]
        let ids = originalIDs + originalIDs.map { "snooze_\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)
        center.removeDeliveredNotifications(withIdentifiers: ids)
        let notificationCenter = center
        Task {
            let pending = await notificationCenter.pendingNotificationRequests().map(\.identifier)
            let delivered = await notificationCenter.deliveredNotifications().map(\.request.identifier)
            let legacyIDs = Set(pending + delivered).filter { identifier in
                identifier.hasPrefix("snooze_") && originalIDs.contains { identifier.contains("\($0)_") }
            }
            guard !legacyIDs.isEmpty else { return }
            notificationCenter.removePendingNotificationRequests(withIdentifiers: Array(legacyIDs))
            notificationCenter.removeDeliveredNotifications(withIdentifiers: Array(legacyIDs))
        }
    }

    func syncYouTubeRoutineReminders(routine: YouTubeUploadRoutine) async {
        let existing = await center.pendingNotificationRequests()
        let oldRoutineIDs = existing.map(\.identifier).filter { $0.hasPrefix(Self.routinePrefix) }
        if !oldRoutineIDs.isEmpty { center.removePendingNotificationRequests(withIdentifiers: oldRoutineIDs) }
        guard routine.isConfigured, !routine.uploadTimes.isEmpty else { return }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let now = Date.now

        for dayOffset in 0..<14 {
            guard let day = calendar.date(byAdding: .day, value: dayOffset, to: today) else { continue }
            let matchesDay: Bool
            if let interval = routine.frequency.intervalDays {
                matchesDay = (dayOffset % interval == 0)
            } else {
                let weekday = calendar.component(.weekday, from: day)
                matchesDay = routine.selectedWeekdays.contains(weekday)
            }
            guard matchesDay else { continue }

            for (idx, timeSlot) in routine.uploadTimes.enumerated() {
                let publishDate = timeSlot.asDate(on: day, calendar: calendar)
                let userInfo: [AnyHashable: Any] = ["entityType": "youtube", "entityID": "", "title": "Jadwal Upload YouTube"]
                if routine.enablePrepReminder2H {
                    let prepDate = publishDate.addingTimeInterval(-7200)
                    if prepDate > now {
                        await enqueueNotification(
                            identifier: "\(Self.routinePrefix)prep_\(dayOffset)_\(idx)",
                            title: "Persiapan Upload YouTube (H-2 Jam)",
                            body: "Jadwal rutin \(routine.defaultFormat.rawValue) pukul \(timeSlot.formatted). Pastikan video & thumbnail siap!",
                            triggerDate: prepDate, interruptionLevel: .timeSensitive, userInfo: userInfo
                        )
                    }
                }
                if publishDate > now {
                    await enqueueNotification(
                        identifier: "\(Self.routinePrefix)pub_\(dayOffset)_\(idx)",
                        title: "Waktunya Upload \(routine.defaultFormat.rawValue)",
                        body: "Saatnya tayang sesuai jadwal rutinmu (\(timeSlot.formatted)). Jaga konsistensi streak 7 hari!",
                        triggerDate: publishDate, interruptionLevel: .active, userInfo: userInfo
                    )
                }
            }
        }
    }

    func scheduleNoteReminder(for note: ReminderNote) async {
        cancelNoteReminder(for: note.id)
        guard let reminderDate = note.reminderDate, !note.isReminderDone, reminderDate > .now else { return }
        let safeTitle = note.title.isEmpty ? "Pengingat Catatan" : sanitize(note.title, limit: 80)
        await enqueueNotification(
            identifier: "note_\(note.id.uuidString)_reminder",
            title: safeTitle, body: sanitize(note.content, limit: 200),
            triggerDate: reminderDate, interruptionLevel: .active,
            userInfo: ["entityType": "note", "entityID": note.id.uuidString, "title": safeTitle]
        )
    }

    func cancelNoteReminder(for noteID: UUID) {
        let id = "note_\(noteID.uuidString)_reminder"
        center.removePendingNotificationRequests(withIdentifiers: [id])
        center.removeDeliveredNotifications(withIdentifiers: [id])
    }

    func scheduleFocusComplete(title: String, finishDate: Date) async {
        cancelFocusComplete()
        guard finishDate > .now else { return }
        await enqueueNotification(
            identifier: Self.focusTimerID,
            title: "Sesi Fokus Selesai",
            body: sanitize("Kerja bagus! Sesi fokus untuk \(title) sudah selesai. Waktunya isi evaluasi singkat.", limit: 200),
            triggerDate: finishDate, interruptionLevel: .timeSensitive,
            userInfo: ["entityType": "schedule", "entityID": "", "title": sanitize(title, limit: 80)]
        )
    }

    func cancelFocusComplete() {
        center.removePendingNotificationRequests(withIdentifiers: [Self.focusTimerID])
    }

    func syncDailyBriefings(settings: AppSettingsStore) async {
        center.removePendingNotificationRequests(withIdentifiers: [Self.morningBriefingID, Self.eveningReviewID])
        if settings.morningBriefingEnabled {
            await scheduleRepeatingDaily(
                identifier: Self.morningBriefingID, title: "Briefing Pagi Kala",
                body: "Cek timeline jadwal hari ini dan persiapan upload YouTube agar hari berjalan mulus.",
                time: settings.morningBriefingTime, entityType: "schedule"
            )
        }
        if settings.eveningReviewEnabled {
            await scheduleRepeatingDaily(
                identifier: Self.eveningReviewID, title: "Refleksi Malam Kala",
                body: "Luangkan 1 menit untuk meninjau progres hari ini dan menyiapkan jadwal besok.",
                time: settings.eveningReviewTime, entityType: "reflection"
            )
        }
    }

    private func scheduleRepeatingDaily(identifier: String, title: String, body: String, time: Date, entityType: String) async {
        let content = UNMutableNotificationContent()
        content.title = title; content.body = body; content.sound = .default
        content.userInfo = ["entityType": entityType, "entityID": "", "title": title]
        let comps = Calendar.current.dateComponents([.hour, .minute], from: time)
        try? await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)))
    }

    private func enqueueNotification(
        identifier: String,
        title: String,
        body: String,
        triggerDate: Date,
        interruptionLevel: UNNotificationInterruptionLevel,
        userInfo: [AnyHashable: Any],
        categoryID: String? = nil
    ) async {
        guard triggerDate > .now else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.categoryIdentifier = categoryID ?? Self.actionableCategoryID
        content.interruptionLevel = interruptionLevel
        content.userInfo = userInfo
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: triggerDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        do {
            try await center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
        } catch {
            Self.logger.error("Could not schedule notification: \(error.localizedDescription, privacy: .private)")
        }
    }

    private func scheduleSnooze(
        originalIdentifier: String, title: String, body: String,
        userInfo: [String: String], youtubeSlotID: UUID?, youtubeCategory: String?
    ) async {
        let identifier: String
        if let youtubeSlotID {
            guard let youtubeCategory, canSnoozeYouTubeAlert(for: youtubeSlotID, category: youtubeCategory) else { return }
            let suffix = youtubeCategory == Self.youtubePrepCategoryID ? "prep_120" : "publish_0"
            identifier = "snooze_youtube_\(youtubeSlotID.uuidString)_\(suffix)"
        } else {
            identifier = "snooze_\(originalIdentifier)_\(Int(Date.now.timeIntervalSince1970))"
        }
        await enqueueNotification(
            identifier: identifier,
            title: sanitize(title, limit: 80),
            body: sanitize(body, limit: 200),
            triggerDate: Date.now.addingTimeInterval(15 * 60),
            interruptionLevel: .active,
            userInfo: userInfo,
            categoryID: youtubeCategory
        )
        if let youtubeSlotID, let youtubeCategory, !canSnoozeYouTubeAlert(for: youtubeSlotID, category: youtubeCategory) {
            center.removePendingNotificationRequests(withIdentifiers: [identifier])
        }
    }

    private func canSnoozeYouTubeAlert(for id: UUID, category: String) -> Bool {
        guard let context = modelContainer?.mainContext else { return false }
        let descriptor = FetchDescriptor<YouTubeSlot>(predicate: #Predicate { $0.id == id })
        do {
            guard let slot = try context.fetch(descriptor).first, !slot.isPublished else { return false }
            return category != Self.youtubePrepCategoryID || !slot.isChecklistComplete
        } catch {
            Self.logger.error("Could not read YouTube slot for notification snooze: \(error.localizedDescription, privacy: .private)")
            return false
        }
    }

    private func handleMarkDone(entityType: String, entityIDString: String) async {
        guard let uuid = UUID(uuidString: entityIDString), let container = modelContainer else { return }
        let context = container.mainContext
        switch entityType {
        case "schedule":
            let descriptor = FetchDescriptor<ScheduleItem>(predicate: #Predicate { $0.id == uuid })
            if let item = try? context.fetch(descriptor).first, !item.isCompleted {
                item.isCompleted = true; item.completedAt = .now; cancelNotifications(for: item.id)
                if let nextDate = item.repeatRule.nextDate(after: item.scheduledDate) {
                    let nextItem = ScheduleItem(
                        title: item.title, scheduledDate: nextDate, category: item.category,
                        repeatRule: item.repeatRule, notes: item.notes, reminderOffsets: item.reminderOffsets
                    )
                    context.insert(nextItem); await scheduleNotifications(for: nextItem)
                }
                try? context.save()
            }
        case "youtube":
            let descriptor = FetchDescriptor<YouTubeSlot>(predicate: #Predicate { $0.id == uuid })
            do {
                guard let slot = try context.fetch(descriptor).first, !slot.isPublished else { return }
                let previousStatus = slot.statusRaw
                let previousPublishedAt = slot.publishedAt
                slot.status = .published
                slot.publishedAt = .now
                do {
                    try context.save()
                    cancelYouTubeAlerts(for: slot.id)
                } catch {
                    slot.statusRaw = previousStatus
                    slot.publishedAt = previousPublishedAt
                    throw error
                }
            } catch {
                Self.logger.error("Could not mark YouTube slot as published: \(error.localizedDescription, privacy: .private)")
            }
        case "note":
            let descriptor = FetchDescriptor<ReminderNote>(predicate: #Predicate { $0.id == uuid })
            if let note = try? context.fetch(descriptor).first {
                note.isReminderDone = true; note.updatedAt = .now; cancelNoteReminder(for: note.id); try? context.save()
            }
        default: break
        }
    }

    private func routeToEntity(entityType: String, entityID: String) {
        switch entityType {
        case "schedule": router?.selectedTab = .today
        case "youtube":
            router?.youtubeSlotID = UUID(uuidString: entityID)
            router?.selectedTab = .youtube
        case "note": router?.selectedTab = .notes
        case "reflection": router?.selectedTab = .reflection
        default: router?.selectedTab = .today
        }
    }

    private func handleNotificationAction(
        _ actionID: String, requestID: String, categoryID: String,
        title: String, body: String, userInfo: [String: String]
    ) async {
        let entityType = userInfo["entityType"] ?? "schedule"
        let entityID = userInfo["entityID"] ?? ""
        let youtubeSlotID = entityType == "youtube" ? UUID(uuidString: entityID) : nil
        let youtubeCategory = youtubeSlotID.flatMap {
            youtubeAlertCategory(requestID: requestID, categoryID: categoryID, slotID: $0)
        }

        switch actionID {
        case Self.snooze15MActionID:
            await scheduleSnooze(
                originalIdentifier: requestID, title: title, body: body, userInfo: userInfo,
                youtubeSlotID: youtubeSlotID, youtubeCategory: youtubeCategory
            )
        case Self.markDoneActionID:
            if youtubeSlotID != nil && youtubeCategory != Self.youtubePublishCategoryID {
                routeToEntity(entityType: entityType, entityID: entityID)
            } else {
                await handleMarkDone(entityType: entityType, entityIDString: entityID)
            }
        default:
            routeToEntity(entityType: entityType, entityID: entityID)
        }
    }

    private func youtubeAlertCategory(requestID: String, categoryID: String, slotID: UUID) -> String? {
        var id = requestID
        while id.hasPrefix("snooze_") { id.removeFirst("snooze_".count) }
        let prepID = "youtube_\(slotID.uuidString)_prep_120"
        let publishID = "youtube_\(slotID.uuidString)_publish_0"
        if categoryID == Self.youtubePrepCategoryID || id == prepID || id.hasPrefix("\(prepID)_") {
            return Self.youtubePrepCategoryID
        }
        if categoryID == Self.youtubePublishCategoryID || id == publishID || id.hasPrefix("\(publishID)_") {
            return Self.youtubePublishCategoryID
        }
        return nil
    }

    private func sanitize(_ text: String, limit: Int) -> String {
        let filteredScalars = text.unicodeScalars.filter { !CharacterSet.controlCharacters.contains($0) || $0 == " " }
        let cleaned = String(String.UnicodeScalarView(filteredScalars)).trimmingCharacters(in: .whitespacesAndNewlines)
        guard cleaned.count > limit else { return cleaned }
        return String(cleaned.prefix(max(0, limit - 1))) + "…"
    }
}

extension NotificationService: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .badge]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let content = response.notification.request.content
        let originalID = response.notification.request.identifier
        let entityType = content.userInfo["entityType"] as? String ?? "schedule"
        let entityID = content.userInfo["entityID"] as? String ?? ""
        let title = content.title
        let body = content.body
        let actionID = response.actionIdentifier
        let categoryID = content.categoryIdentifier
        let userInfoCopy: [String: String] = [
            "entityType": entityType,
            "entityID": entityID,
            "title": content.userInfo["title"] as? String ?? title
        ]

        await handleNotificationAction(
            actionID, requestID: originalID, categoryID: categoryID,
            title: title, body: body, userInfo: userInfoCopy
        )
    }
}
