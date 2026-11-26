import SwiftData
import SwiftUI

struct YouTubeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettingsStore.self) private var settings
    @Environment(AppRouter.self) private var router

    @Query(sort: \YouTubeSlot.publishDate, order: .forward)
    private var allSlots: [YouTubeSlot]

    @Namespace private var segmentNamespace
    @State private var viewModel = YouTubeViewModel()
    private let reflectionViewModel = ReflectionViewModel()

    private var displayedSlots: [YouTubeSlot] {
        viewModel.filteredSlots(from: allSlots)
    }

    private var streakDays: Int {
        viewModel.consecutiveUploadDays(from: allSlots)
    }

    var body: some View {
        ZStack {
            ZStack(alignment: .bottomTrailing) {
                AppColors.bgSecondary.ignoresSafeArea()

                List {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .center) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Pengingat Upload").kalaSectionHeader()
                                Text("YouTube").font(AppTypography.screenTitle).foregroundStyle(AppColors.textPrimary)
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

                        YouTubeStreakBannerView(
                            publishedThisWeek: viewModel.publishedThisWeekCount(from: allSlots),
                            weeklyTarget: settings.weeklyYouTubeTarget,
                            streakDays: streakDays,
                            lastSevenDayFlags: viewModel.lastSevenDaysUploadFlags(from: allSlots)
                        ) {
                            viewModel.celebrationStreakDays = max(7, streakDays)
                            viewModel.isShowingCelebration = true
                        }

                        routineCard

                        segmentFilterBar
                    }
                    .listRowInsets(EdgeInsets(top: 12, leading: AppSpacing.pageHorizontal, bottom: 10, trailing: AppSpacing.pageHorizontal))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)

                    if displayedSlots.isEmpty {
                        EmptyStateView(
                            systemImage: "play.rectangle",
                            title: viewModel.selectedSegment == .upcoming
                                ? "Belum ada jadwal upload"
                                : "Belum ada video yang tayang",
                            message: viewModel.selectedSegment == .upcoming
                                ? "Atur jadwal rutin upload atau tambahkan slot manual lengkap dengan ceklis pra-upload dan peringatan H-2 jam."
                                : "Video yang sudah kamu tandai tayang akan tercatat rapi di sini.",
                            buttonTitle: viewModel.selectedSegment == .upcoming ? "Tambah Jadwal Upload" : nil
                        ) {
                            viewModel.isShowingAddSheet = true
                        }
                        .listRowInsets(EdgeInsets(top: 6, leading: AppSpacing.pageHorizontal, bottom: 12, trailing: AppSpacing.pageHorizontal))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    } else {
                        ForEach(displayedSlots) { slot in
                            YouTubeSlotCardView(
                                slot: slot,
                                onTapCard: { viewModel.editingSlot = slot },
                                onStartFocus: {
                                    viewModel.focusSession = FocusSessionContext(
                                        sourceType: "youtube", sourceID: slot.id, title: slot.videoTitle
                                    )
                                },
                                onToggleChecklistItem: { checklistID in
                                    viewModel.toggleChecklistItem(checklistID, on: slot, in: modelContext)
                                },
                                onMarkPublished: {
                                    withAnimation(KalaAnimation.smooth) {
                                        viewModel.markAsPublished(slot, allSlots: allSlots, settings: settings, in: modelContext)
                                    }
                                },
                                onReopen: {
                                    withAnimation(KalaAnimation.smooth) {
                                        viewModel.reopenSlot(slot, in: modelContext)
                                    }
                                }
                            )
                            .listRowInsets(EdgeInsets(top: 6, leading: AppSpacing.pageHorizontal, bottom: 6, trailing: AppSpacing.pageHorizontal))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    viewModel.deleteSlot(slot, in: modelContext)
                                } label: { Label("Hapus", systemImage: "trash") }

                                Button {
                                    viewModel.editingSlot = slot
                                } label: { Label("Edit", systemImage: "pencil") }
                                .tint(AppColors.accentPrimary)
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
                .animation(KalaAnimation.smooth, value: viewModel.selectedSegment)

                fabButton
            }

            if viewModel.isShowingCelebration {
                CelebrationOverlayView(streakDays: viewModel.celebrationStreakDays) {
                    viewModel.isShowingCelebration = false
                }
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .sheet(isPresented: $viewModel.isShowingRoutineSheet) {
            YouTubeRoutineSetupSheet(initialRoutine: settings.youtubeRoutine) { updatedRoutine, shouldGenerate in
                settings.youtubeRoutine = updatedRoutine
                Task {
                    await NotificationService.shared.syncYouTubeRoutineReminders(routine: updatedRoutine)
                }
                if shouldGenerate {
                    viewModel.generateSlotsForNextSevenDays(
                        routine: updatedRoutine,
                        existingSlots: allSlots,
                        in: modelContext
                    )
                }
            }
        }
        .sheet(isPresented: $viewModel.isShowingAddSheet) {
            AddYouTubeSlotSheet { title, format, publishDate, notes, hook, desc, tags, checklist in
                viewModel.addSlot(
                    videoTitle: title, format: format, publishDate: publishDate,
                    notes: notes, hookText: hook, descriptionText: desc, tagsText: tags,
                    checklist: checklist, in: modelContext
                )
            }
        }
        .sheet(item: $viewModel.editingSlot) { slot in
            AddYouTubeSlotSheet(
                existingSlot: slot,
                onSave: { title, format, publishDate, notes, hook, desc, tags, checklist in
                    viewModel.updateSlot(
                        slot, videoTitle: title, format: format, publishDate: publishDate,
                        notes: notes, hookText: hook, descriptionText: desc, tagsText: tags,
                        checklist: checklist, in: modelContext
                    )
                },
                onDelete: { viewModel.deleteSlot(slot, in: modelContext) }
            )
        }
        .sheet(item: $viewModel.focusSession) { session in
            FocusTimerSheet(session: session) {
                viewModel.feedbackPrompt = FeedbackPromptContext(
                    sourceType: "youtube", sourceID: session.sourceID, activityTitle: "Produksi: \(session.title)"
                )
            }
        }
        .sheet(item: $viewModel.feedbackPrompt) { prompt in
            FeedbackSheetView(activityTitle: prompt.activityTitle) { _, rating, note in
                reflectionViewModel.saveFeedback(
                    sourceType: prompt.sourceType, sourceID: prompt.sourceID,
                    activityTitle: prompt.activityTitle, rating: rating, note: note, in: modelContext
                )
            }
        }
    }

    private var routineCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "repeat.circle.fill")
                .font(.system(size: 22))
                .foregroundStyle(settings.youtubeRoutine.isConfigured ? AppColors.accentPrimary : AppColors.accentYouTube)

            VStack(alignment: .leading, spacing: 2) {
                Text(settings.youtubeRoutine.isConfigured ? "Jadwal Rutin Aktif" : "Atur Jadwal Rutin Upload")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)

                Text(
                    settings.youtubeRoutine.isConfigured
                        ? settings.youtubeRoutine.summaryText
                        : "Tentukan frekuensi & jam upload agar diingatkan otomatis"
                )
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
                .lineLimit(2)
            }

            Spacer(minLength: 6)

            Button {
                HapticService.selection()
                viewModel.isShowingRoutineSheet = true
            } label: {
                Text(settings.youtubeRoutine.isConfigured ? "Ubah" : "Atur")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppColors.bgPrimary)
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(AppColors.accentPrimary)
                    .clipShape(Capsule())
            }
            .buttonStyle(KalaTactileButtonStyle())
        }
        .kalaCard(padding: 13)
    }

    private var segmentFilterBar: some View {
        HStack(spacing: 4) {
            ForEach(YouTubeFilterSegment.allCases) { segment in
                let isSelected = viewModel.selectedSegment == segment
                Button {
                    withAnimation(KalaAnimation.snappy) { viewModel.selectedSegment = segment }
                    HapticService.selection()
                } label: {
                    Text(segment.rawValue)
                        .font(.system(size: 13, weight: .semibold))
                        .frame(maxWidth: .infinity).padding(.vertical, 9)
                        .foregroundStyle(isSelected ? AppColors.bgPrimary : AppColors.textSecondary)
                        .background {
                            if isSelected {
                                RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous)
                                    .fill(AppColors.accentPrimary)
                                    .matchedGeometryEffect(id: "ytSegment", in: segmentNamespace)
                            }
                        }
                }
                .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.97))
            }
        }
        .padding(4)
        .background(AppColors.accentSoftGray)
        .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius + 3, style: .continuous))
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
        .accessibilityLabel("Tambah jadwal upload YouTube")
    }
}

#Preview {
    let schema = Schema([ScheduleItem.self, YouTubeSlot.self, ReminderNote.self, ActivityFeedback.self])
    let container = try? ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
    Group {
        if let container {
            YouTubeView().environment(AppSettingsStore()).environment(AppRouter()).modelContainer(container)
        } else { Text("Preview tidak tersedia") }
    }
}
