import SwiftData
import SwiftUI

@main
struct KalaApp: App {
    private let sharedModelContainer: ModelContainer
    @State private var router = AppRouter()
    @State private var settings = AppSettingsStore()

    init() {
        let schema = Schema([
            ScheduleItem.self,
            YouTubeSlot.self,
            ReminderNote.self,
            ActivityFeedback.self
        ])

        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        if let container = try? ModelContainer(for: schema, configurations: [configuration]) {
            self.sharedModelContainer = container
        } else if let fallback = try? ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)]
        ) {
            self.sharedModelContainer = fallback
        } else {
            preconditionFailure("Gagal menginisialisasi SwiftData ModelContainer untuk Kala.")
        }

        _ = NotificationService.shared
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(router)
                .environment(settings)
                .preferredColorScheme(settings.themePreference.colorScheme)
                .task {
                    NotificationService.shared.configure(
                        modelContainer: sharedModelContainer,
                        router: router
                    )
                    _ = await NotificationService.shared.requestAuthorizationIfNeeded()
                    await NotificationService.shared.syncDailyBriefings(settings: settings)
                    await NotificationService.shared.syncYouTubeRoutineReminders(routine: settings.youtubeRoutine)
                }
        }
        .modelContainer(sharedModelContainer)
    }
}
