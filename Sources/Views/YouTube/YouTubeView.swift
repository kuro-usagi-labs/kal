import SwiftData
import SwiftUI

private enum ChannelFilter: Hashable {
    case all, unassigned, channel(UUID)
}

struct YouTubeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettingsStore.self) private var settings
    @Environment(AppRouter.self) private var router

    @Query(sort: \YouTubeSlot.publishDate, order: .forward)
    private var allSlots: [YouTubeSlot]
    @Query(sort: \YouTubeChannel.name) private var channels: [YouTubeChannel]

    @Namespace private var segmentNamespace
    @State private var viewModel = YouTubeViewModel()
    @State private var channelFilter: ChannelFilter = .all
    @State private var search = ""
    @State private var showsChannels = false
    @State private var slotToDelete: YouTubeSlot?
    private let reflectionViewModel = ReflectionViewModel()

    private var channelNames: [UUID: String] {
        Dictionary(uniqueKeysWithValues: channels.map { ($0.id, $0.name) })
    }

    private var scopedSlots: [YouTubeSlot] {
        switch channelFilter {
        case .all: allSlots
        case .unassigned: allSlots.filter { $0.channelID == nil }
        case .channel(let id): allSlots.filter { $0.channelID == id }
        }
    }

    private var displayedSlots: [YouTubeSlot] {
        let slots = viewModel.filteredSlots(from: scopedSlots)
        let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return slots }
        let names = channelNames
        return slots.filter { slot in
            slot.videoTitle.localizedStandardContains(term)
                || slot.notes.localizedStandardContains(term)
                || (slot.channelID.flatMap { names[$0] }?.localizedStandardContains(term) ?? false)
        }
    }

    private var selectedChannelID: UUID? {
        if case .channel(let id) = channelFilter { return id }
        return nil
    }

    private var streakDays: Int {
        viewModel.consecutiveUploadDays(from: allSlots)
    }

    var body: some View {
        ZStack {
            uploadScreen

            if viewModel.isShowingCelebration {
                CelebrationOverlayView(streakDays: viewModel.celebrationStreakDays) {
                    viewModel.isShowingCelebration = false
                }
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .sheet(isPresented: $viewModel.isShowingRoutineSheet) {
            YouTubeRoutineSetupSheet(
                initialRoutine: settings.youtubeRoutine,
                generationChannelName: selectedChannelID.flatMap { channelNames[$0] }
            ) { updatedRoutine, shouldGenerate in
                settings.youtubeRoutine = updatedRoutine
                Task {
                    await NotificationService.shared.syncYouTubeRoutineReminders(routine: updatedRoutine)
                }
                if shouldGenerate {
                    let createdCount = viewModel.generateSlotsForNextSevenDays(
                        routine: updatedRoutine,
                        existingSlots: allSlots,
                        channelID: selectedChannelID,
                        in: modelContext
                    )
                    if createdCount > 0 {
                        viewModel.selectedSegment = .upcoming
                        search = ""
                    }
                }
            }
        }
        .sheet(isPresented: $showsChannels) {
            YouTubeChannelsView(slots: allSlots)
        }
        .onChange(of: channels.map(\.id)) { _, ids in
            if let selectedChannelID, !ids.contains(selectedChannelID) {
                channelFilter = .all
            }
        }
        .onChange(of: router.youtubeSlotID, initial: true) { _, id in
            guard let id, let slot = allSlots.first(where: { $0.id == id }) else { return }
            search = ""
            channelFilter = slot.channelID.map(ChannelFilter.channel) ?? .unassigned
            viewModel.selectedSegment = slot.isPublished ? .published : .upcoming
            viewModel.editingSlot = slot
            router.youtubeSlotID = nil
        }
        .alert("Hapus jadwal ini?", isPresented: Binding(
            get: { slotToDelete != nil },
            set: { if !$0 { slotToDelete = nil } }
        ), presenting: slotToDelete) { slot in
            Button("Hapus Jadwal", role: .destructive) { viewModel.deleteSlot(slot, in: modelContext) }
            Button("Batal", role: .cancel) {}
        } message: { slot in
            Text(slot.videoTitle)
        }
        .alert("Jadwal gagal disimpan", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .sheet(isPresented: $viewModel.isShowingAddSheet) {
            AddYouTubeSlotSheet(channels: channels, initialChannelID: selectedChannelID) { draft in
                let saved = viewModel.saveSlot(draft, in: modelContext)
                if saved {
                    viewModel.selectedSegment = .upcoming
                    search = ""
                    if channelFilter != .all {
                        channelFilter = draft.channelID.map(ChannelFilter.channel) ?? .unassigned
                    }
                }
                return saved
            }
        }
        .sheet(item: $viewModel.editingSlot) { slot in
            AddYouTubeSlotSheet(
                existingSlot: slot,
                channels: channels,
                onSave: { viewModel.saveSlot($0, replacing: slot, in: modelContext) },
                onDelete: { viewModel.deleteSlot(slot, in: modelContext, reportsError: false) }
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
                    sourceType: prompt.sourceType,
                    sourceID: prompt.sourceID,
                    activityTitle: prompt.activityTitle,
                    rating: rating,
                    note: note,
                    in: modelContext
                )
            }
        }
    }

    private var uploadScreen: some View {
        ZStack(alignment: .bottomTrailing) {
            AppColors.bgSecondary
                .ignoresSafeArea()

            List {
                listHeader

                if displayedSlots.isEmpty && !search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    ContentUnavailableView.search(text: search)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                } else if displayedSlots.isEmpty {
                    EmptyStateView(
                        systemImage: "play.rectangle",
                        title: viewModel.selectedSegment == .upcoming
                            ? "Belum ada jadwal upload"
                            : "Belum ada video yang tayang",
                        message: viewModel.selectedSegment == .upcoming
                            ? "Catat jadwal upload berikutnya lengkap dengan ceklis pra-upload dan peringatan H-2 jam."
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
                        slotRow(slot)
                    }
                }

                Color.clear
                    .frame(height: 76)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .animation(KalaAnimation.smooth, value: viewModel.selectedSegment)

            fabButton
        }
    }

    private var listHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("YouTube")
                    .font(AppTypography.screenTitle)
                    .foregroundStyle(AppColors.textPrimary)
                Spacer()
                Button {
                    router.isShowingSettings = true
                } label: {
                    Image(systemName: "gearshape")
                        .frame(width: 44, height: 44)
                        .background(AppColors.surfaceCard, in: Circle())
                        .overlay(Circle().strokeBorder(AppColors.borderSubtle))
                }
                .buttonStyle(KalaTactileButtonStyle())
                .accessibilityLabel("Pengaturan")
            }

            channelControls
            uploadSummary

            if channelFilter == .all {
                YouTubeStreakBannerView(
                    publishedThisWeek: viewModel.publishedThisWeekCount(from: allSlots),
                    weeklyTarget: settings.weeklyYouTubeTarget,
                    streakDays: streakDays,
                    lastSevenDayFlags: viewModel.lastSevenDaysUploadFlags(from: allSlots)
                ) {
                    viewModel.celebrationStreakDays = max(7, streakDays)
                    viewModel.isShowingCelebration = true
                }
            }

            routineCard
            segmentFilterBar
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").accessibilityHidden(true)
                TextField("Cari jadwal upload", text: $search)
                    .submitLabel(.search)
                if !search.isEmpty {
                    Button {
                        search = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Hapus pencarian")
                }
            }
            .padding(.leading, 12)
            .frame(minHeight: 44)
            .background(AppColors.surfaceCard, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(AppColors.borderSubtle))
        }
        .listRowInsets(EdgeInsets(top: 12, leading: AppSpacing.pageHorizontal, bottom: 10, trailing: AppSpacing.pageHorizontal))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    private func slotRow(_ slot: YouTubeSlot) -> some View {
        YouTubeSlotCardView(
            slot: slot,
            channelName: slot.channelID.flatMap { channelNames[$0] } ?? "Tanpa Channel",
            onTapCard: {
                viewModel.editingSlot = slot
            },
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
                slotToDelete = slot
            } label: {
                Label("Hapus", systemImage: "trash")
            }

            Button {
                viewModel.editingSlot = slot
            } label: {
                Label("Edit", systemImage: "pencil")
            }
            .tint(AppColors.accentPrimary)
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
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .background(AppColors.accentPrimary)
                    .clipShape(Capsule())
            }
            .buttonStyle(KalaTactileButtonStyle())
        }
        .kalaCard(padding: 13)
    }

    private var channelControls: some View {
        HStack {
            Menu {
                Picker("Filter channel", selection: $channelFilter) {
                    Text("Semua Channel").tag(ChannelFilter.all)
                    Text("Tanpa Channel").tag(ChannelFilter.unassigned)
                    ForEach(channels) { channel in
                        Text(channel.name).tag(ChannelFilter.channel(channel.id))
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(channelFilterTitle)
                        .font(.subheadline.weight(.semibold))
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.semibold))
                }
                .frame(minHeight: 44)
            }
            .accessibilityLabel("Filter channel")
            .accessibilityValue(channelFilterTitle)

            Spacer(minLength: 4)

            Button {
                showsChannels = true
            } label: {
                Label("Kelola", systemImage: "person.crop.rectangle.stack")
                    .frame(minHeight: 44)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Kelola channel")
        }
        .padding(.horizontal, 10)
        .background(AppColors.surfaceCard, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(AppColors.borderSubtle))
    }

    private var channelFilterTitle: String {
        switch channelFilter {
        case .all: "Semua Channel"
        case .unassigned: "Tanpa Channel"
        case .channel(let id): channelNames[id] ?? "Semua Channel"
        }
    }

    private var uploadSummary: some View {
        TimelineView(.periodic(from: .now, by: 30)) { timeline in
            let queue = scopedSlots.filter { !$0.isPublished }
            let ready = queue.filter { $0.isChecklistComplete && $0.publishDate > timeline.date }.count
            let overdue = queue.filter { $0.publishDate <= timeline.date }.count
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) {
                    summaryMetric(queue.count, label: "Antrean")
                    Spacer(minLength: 0)
                    summaryMetric(ready, label: "Siap upload")
                    Spacer(minLength: 0)
                    summaryMetric(overdue, label: "Lewat target")
                }
                .fixedSize(horizontal: true, vertical: false)
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 10) {
                    summaryMetric(queue.count, label: "Antrean")
                    summaryMetric(ready, label: "Siap upload")
                    summaryMetric(overdue, label: "Lewat target")
                }
            }
            .kalaCard()
        }
    }

    private func summaryMetric(_ count: Int, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(count, format: .number).font(.title2.weight(.semibold)).monospacedDigit()
            Text(label).font(.caption).foregroundStyle(AppColors.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var segmentFilterBar: some View {
        HStack(spacing: 4) {
            ForEach(YouTubeFilterSegment.allCases) { segment in
                let isSelected = viewModel.selectedSegment == segment
                Button {
                    withAnimation(KalaAnimation.snappy) {
                        viewModel.selectedSegment = segment
                    }
                    HapticService.selection()
                } label: {
                    Text(segment.rawValue)
                        .font(.system(size: 13, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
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
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(AppColors.bgPrimary)
                .frame(width: 56, height: 56)
                .background(AppColors.accentPrimary)
                .clipShape(Circle())
        }
        .buttonStyle(KalaFABButtonStyle())
        .padding(.trailing, AppSpacing.pageHorizontal)
        .padding(.bottom, 20)
        .accessibilityLabel("Tambah jadwal upload YouTube")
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
            YouTubeView()
                .modelContainer(container)
                .environment(AppRouter())
                .environment(AppSettingsStore())
        } else {
            Text("Preview tidak tersedia")
        }
    }
}
