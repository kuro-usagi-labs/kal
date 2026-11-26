import SwiftData
import SwiftUI

struct ReflectionView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppRouter.self) private var router

    @Query(sort: \ActivityFeedback.createdAt, order: .reverse)
    private var feedbacks: [ActivityFeedback]

    @Query private var schedules: [ScheduleItem]
    @Query private var youtubeSlots: [YouTubeSlot]

    @Namespace private var filterNamespace
    @State private var viewModel = ReflectionViewModel()

    private var metrics: WeeklyReflectionMetrics {
        viewModel.weeklyMetrics(feedbacks: feedbacks, schedules: schedules, youtubeSlots: youtubeSlots)
    }

    private var sections: [ReflectionDaySection] {
        viewModel.groupedSections(from: feedbacks)
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            AppColors.bgSecondary.ignoresSafeArea()

            List {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Evaluasi & Pembelajaran").kalaSectionHeader()
                        Text("Refleksi").font(AppTypography.screenTitle).foregroundStyle(AppColors.textPrimary)
                    }
                    Spacer()
                    Button {
                        HapticService.selection()
                        router.isShowingSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(AppColors.textPrimary)
                            .frame(width: 34, height: 34)
                            .background(AppColors.surfaceCard)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(AppColors.borderSubtle, lineWidth: 1))
                    }
                    .buttonStyle(KalaTactileButtonStyle())
                }
                .listRowInsets(EdgeInsets(top: 12, leading: AppSpacing.pageHorizontal, bottom: 8, trailing: AppSpacing.pageHorizontal))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

                WeeklySummaryCard(metrics: metrics)
                    .listRowInsets(EdgeInsets(top: 4, leading: AppSpacing.pageHorizontal, bottom: 8, trailing: AppSpacing.pageHorizontal))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)

                ReflectionChartsCard(
                    selectedRange: $viewModel.selectedRange,
                    dailyPoints: viewModel.dailyActivityPoints(feedbacks: feedbacks, schedules: schedules, youtubeSlots: youtubeSlots),
                    ratingBreakdown: viewModel.ratingBreakdown(from: feedbacks),
                    activeStreakDays: viewModel.activeStreakDays(feedbacks: feedbacks, schedules: schedules, youtubeSlots: youtubeSlots)
                )
                .listRowInsets(EdgeInsets(top: 2, leading: AppSpacing.pageHorizontal, bottom: 10, trailing: AppSpacing.pageHorizontal))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

                filterBar
                    .listRowInsets(EdgeInsets(top: 2, leading: AppSpacing.pageHorizontal, bottom: 10, trailing: AppSpacing.pageHorizontal))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)

                if sections.isEmpty {
                    EmptyStateView(
                        systemImage: "chart.bar.doc.horizontal",
                        title: viewModel.selectedFilter == .all
                            ? "Belum ada catatan refleksi"
                            : "Belum ada refleksi \(viewModel.selectedFilter.rawValue)",
                        message: "Setelah menyelesaikan jadwal atau upload YouTube, isi evaluasi singkat 5 detik agar kamu bisa belajar dari pola kerja sendiri.",
                        buttonTitle: viewModel.selectedFilter == .all ? "Tulis Refleksi" : nil
                    ) {
                        viewModel.isShowingAddSheet = true
                    }
                    .listRowInsets(EdgeInsets(top: 4, leading: AppSpacing.pageHorizontal, bottom: 12, trailing: AppSpacing.pageHorizontal))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                } else {
                    ForEach(sections) { section in
                        Section {
                            ForEach(section.items) { entry in
                                feedbackRow(entry)
                                    .listRowInsets(EdgeInsets(top: 6, leading: AppSpacing.pageHorizontal, bottom: 6, trailing: AppSpacing.pageHorizontal))
                                    .listRowBackground(Color.clear)
                                    .listRowSeparator(.hidden)
                                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                        Button(role: .destructive) {
                                            viewModel.deleteFeedback(entry, in: modelContext)
                                        } label: { Label("Hapus", systemImage: "trash") }

                                        Button {
                                            viewModel.editingFeedback = entry
                                        } label: { Label("Edit", systemImage: "pencil") }
                                        .tint(AppColors.accentPrimary)
                                    }
                            }
                        } header: {
                            Text(section.title)
                                .kalaSectionHeader()
                                .padding(.horizontal, AppSpacing.pageHorizontal)
                                .padding(.top, 4)
                        }
                    }
                }

                Color.clear
                    .frame(height: 76)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .animation(KalaAnimation.smooth, value: viewModel.selectedFilter)

            fabButton
        }
        .sheet(isPresented: $viewModel.isShowingAddSheet) {
            FeedbackSheetView(
                headerTitle: "Refleksi Baru",
                activityTitle: "",
                showSkipButton: false,
                allowEditingTitle: true
            ) { title, rating, note in
                viewModel.saveFeedback(
                    sourceType: "manual", sourceID: UUID(), activityTitle: title,
                    rating: rating, note: note, in: modelContext
                )
            }
        }
        .sheet(item: $viewModel.editingFeedback) { entry in
            FeedbackSheetView(
                headerTitle: "Edit Refleksi",
                activityTitle: entry.activityTitle,
                initialRating: entry.rating,
                initialNote: entry.note,
                showSkipButton: false
            ) { _, rating, note in
                viewModel.updateFeedback(entry, rating: rating, note: note, in: modelContext)
            }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(ReflectionFilterOption.allCases) { option in
                    let isSelected = viewModel.selectedFilter == option
                    Button {
                        withAnimation(KalaAnimation.snappy) { viewModel.selectedFilter = option }
                        HapticService.selection()
                    } label: {
                        Text(option.rawValue)
                            .font(.system(size: 13, weight: .semibold))
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .foregroundStyle(isSelected ? AppColors.bgPrimary : AppColors.textSecondary)
                            .background {
                                if isSelected {
                                    Capsule().fill(AppColors.accentPrimary).matchedGeometryEffect(id: "reflectionFilter", in: filterNamespace)
                                } else {
                                    Capsule().fill(AppColors.accentSoftGray)
                                }
                            }
                    }
                    .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.96))
                }
            }
        }
    }

    private func feedbackRow(_ entry: ActivityFeedback) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.activityTitle).font(AppTypography.cardTitle).foregroundStyle(AppColors.textPrimary)
                    Text(KalaDateFormatters.shortTime.string(from: entry.createdAt)).font(AppTypography.caption).foregroundStyle(AppColors.textMuted)
                }
                Spacer(minLength: 8)
                HStack(spacing: 4) {
                    Image(systemName: entry.rating.systemImage).font(.system(size: 11, weight: .semibold))
                    Text(entry.rating.rawValue).font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(entry.rating.accentColor)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(entry.rating.accentColor.opacity(0.12))
                .clipShape(Capsule())
            }

            if !entry.note.isEmpty {
                Text(entry.note).font(AppTypography.body).foregroundStyle(AppColors.textBody).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
            }
        }
        .kalaCard()
        .contentShape(Rectangle())
        .onTapGesture {
            HapticService.selection()
            viewModel.editingFeedback = entry
        }
    }

    private var fabButton: some View {
        Button {
            HapticService.selection()
            viewModel.isShowingAddSheet = true
        } label: {
            Image(systemName: "plus").font(.system(size: 22, weight: .semibold)).foregroundStyle(AppColors.bgPrimary)
                .frame(width: 56, height: 56).background(AppColors.accentPrimary).clipShape(Circle())
        }
        .buttonStyle(KalaFABButtonStyle())
        .padding(.trailing, AppSpacing.pageHorizontal).padding(.bottom, 20)
        .accessibilityLabel("Tulis refleksi baru")
    }
}

#Preview {
    let schema = Schema([ScheduleItem.self, YouTubeSlot.self, ReminderNote.self, ActivityFeedback.self])
    let container = try? ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
    Group {
        if let container { ReflectionView().environment(AppRouter()).modelContainer(container) } else { Text("Preview tidak tersedia") }
    }
}
