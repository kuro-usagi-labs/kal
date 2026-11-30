import Foundation

@MainActor
struct YouTubeAlertEngine {
    private let notificationService: any NotificationServiceProtocol

    init(notificationService: any NotificationServiceProtocol = NotificationService.shared) {
        self.notificationService = notificationService
    }

    func syncAlerts(for slot: YouTubeSlot) async {
        await notificationService.scheduleYouTubeAlerts(for: slot)
    }

    func cancelAllAlerts(for slotID: UUID) {
        notificationService.cancelYouTubeAlerts(for: slotID)
    }
}
