import Observation
import SwiftData
import SwiftUI

@MainActor
@Observable
final class AppRouter {
    var selectedTab: KalaTab = .today
    var isShowingSettings = false
    var youtubeSlotID: UUID?
    var savingsGoalID: PersistentIdentifier?
}

struct RootTabView: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var bindableRouter = router

        TabView(selection: $bindableRouter.selectedTab) {
            TodayView()
                .tabItem {
                    Label(
                        "Hari Ini",
                        systemImage: router.selectedTab == .today ? "sun.max.fill" : "sun.max"
                    )
                }
                .tag(KalaTab.today)

            YouTubeView()
                .tabItem {
                    Label(
                        "YouTube",
                        systemImage: router.selectedTab == .youtube ? "play.rectangle.fill" : "play.rectangle"
                    )
                }
                .tag(KalaTab.youtube)

            NotesView()
                .tabItem {
                    Label("Catatan", systemImage: "note.text")
                }
                .tag(KalaTab.notes)

            ReflectionView()
                .tabItem {
                    Label("Refleksi", systemImage: "chart.bar.doc.horizontal")
                }
                .tag(KalaTab.reflection)

            GoalsView()
                .tabItem {
                    Label("Tujuan", systemImage: "target")
                }
                .tag(KalaTab.goals)
        }
        .tint(AppColors.accentPrimary)
        .onChange(of: router.selectedTab) { _, _ in
            HapticService.selection()
        }
        .sheet(isPresented: $bindableRouter.isShowingSettings) {
            SettingsView()
        }
    }
}

#Preview {
    let schema = KalaApp.schema
    let container = try? ModelContainer(
        for: schema,
        configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]
    )

    Group {
        if let container {
            RootTabView()
                .environment(AppRouter())
                .environment(AppSettingsStore())
                .modelContainer(container)
        } else {
            Text("Preview tidak tersedia")
        }
    }
}
