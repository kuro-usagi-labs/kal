import SwiftData
import SwiftUI

@main
struct KalaApp: App {
    static var schema: Schema {
        Schema([
            ScheduleItem.self, YouTubeSlot.self, ReminderNote.self, ActivityFeedback.self,
            YouTubeChannel.self, SavingsGoal.self, SavingsDeposit.self, WishlistItem.self
        ])
    }

    @State private var sharedModelContainer: ModelContainer?
    @State private var router: AppRouter
    @State private var settings = AppSettingsStore()

    init() {
        let router = AppRouter()
        let store = Self.openStore()
        _router = State(initialValue: router)
        _sharedModelContainer = State(initialValue: store)
        if let store {
            NotificationService.shared.configure(modelContainer: store, router: router)
        }
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if let sharedModelContainer {
                    RootTabView()
                        .environment(router)
                        .environment(settings)
                        .modelContainer(sharedModelContainer)
                        .task {
                            NotificationService.shared.configure(
                                modelContainer: sharedModelContainer,
                                router: router
                            )
                            _ = await NotificationService.shared.requestAuthorizationIfNeeded()
                            await NotificationService.shared.syncDailyBriefings(settings: settings)
                            await NotificationService.shared.syncYouTubeRoutineReminders(routine: settings.youtubeRoutine)
                        }
                } else {
                    ContentUnavailableView {
                        Label("Data Kala belum bisa dibuka", systemImage: "externaldrive.badge.exclamationmark")
                    } description: {
                        Text("Coba buka kembali penyimpanan Kala.")
                    } actions: {
                        Button("Coba Lagi") { sharedModelContainer = Self.openStore() }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
            .preferredColorScheme(settings.themePreference.colorScheme)
        }
    }

    private static func openStore() -> ModelContainer? {
        let schema = Self.schema
        return try? ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema)])
    }
}
