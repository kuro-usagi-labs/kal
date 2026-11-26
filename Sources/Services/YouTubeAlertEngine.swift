import Foundation

@MainActor
struct YouTubeAlertEngine {
    private let notificationService: any NotificationServiceProtocol

    init(notificationService: any NotificationServiceProtocol = NotificationService.shared) {
        self.notificationService = notificationService
    }

    func syncStatusAndAlerts(for slot: YouTubeSlot) async {
        if slot.isPublished {
            notificationService.cancelYouTubeAlerts(for: slot.id)
            return
        }

        if slot.isChecklistComplete {
            slot.status = .ready
            notificationService.cancelYouTubePrepAlert(for: slot.id)
            await notificationService.scheduleYouTubeAlerts(for: slot)
            return
        }

        if slot.completedChecklistCount > 0 {
            slot.status = .inProgress
        } else if slot.status == .ready || slot.status == .inProgress {
            slot.status = .draft
        }

        await notificationService.scheduleYouTubeAlerts(for: slot)
    }

    func cancelAllAlerts(for slotID: UUID) {
        notificationService.cancelYouTubeAlerts(for: slotID)
    }
}
