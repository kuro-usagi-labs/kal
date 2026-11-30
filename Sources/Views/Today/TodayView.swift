import SwiftData
import SwiftUI

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AppRouter.self) private var router

    @Query(sort: \ScheduleItem.scheduledDate, order: .forward)
    private var allSchedules: [ScheduleItem]

    @Query(
        filter: #Predicate<ReminderNote> { $0.isPinned == true },
        sort: \ReminderNote.updatedAt,
        order: .reverse
    )
    private var pinnedNotes: [ReminderNote]

    @Query(sort: \YouTubeSlot.publishDate) private var youtubeSlots: [YouTubeSlot]
    @Query private var channels: [YouTubeChannel]
    @Query(sort: \SavingsGoal.createdAt, order: .reverse) private var savingsGoals: [SavingsGoal]

    @Namespace private var catNamespace
    @State private var referenceDate = Date.now
    @State private var viewModel = TodayViewModel()
    private let notesViewModel = NotesViewModel()
    private let reflectionViewModel = ReflectionViewModel()

    private var overdueItems: [ScheduleItem] { viewModel.overdueItems(from: allSchedules, referenceDate: referenceDate) }
    private var selectedDayItems: [ScheduleItem] { viewModel.itemsForSelectedDate(from: allSchedules) }
    private var completedCount: Int { selectedDayItems.filter(\.isCompleted).count }

    private var nextUpload: YouTubeSlot? {
        let queue = youtubeSlots.filter { !$0.isPublished }
        return queue.first { $0.publishDate >= Date.now } ?? queue.last
    }
    private var currentGoal: SavingsGoal? { savingsGoals.first { !$0.isComplete } }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            AppColors.bgSecondary.ignoresSafeArea()
            List {
                headerSection
                    .listRowInsets(EdgeInsets(top: 12, leading: AppSpacing.pageHorizontal, bottom: 8, trailing: AppSpacing.pageHorizontal))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                WeekDateStripView(
                    selectedDate: $viewModel.selectedDate,
                    scheduledDates: viewModel.scheduledDaySet(from: allSchedules)
                )
                .listRowInsets(EdgeInsets(top: 2, leading: AppSpacing.pageHorizontal, bottom: 8, trailing: AppSpacing.pageHorizontal))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                searchAndFilterBar
                    .listRowInsets(EdgeInsets(top: 2, leading: AppSpacing.pageHorizontal, bottom: 8, trailing: AppSpacing.pageHorizontal))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                if viewModel.shouldShowPermissionBanner {
                    NotificationBannerView(status: viewModel.notificationStatus) {
                        Task { await viewModel.requestNotificationPermission() }
                    }
                    .listRowInsets(EdgeInsets(top: 4, leading: AppSpacing.pageHorizontal, bottom: 8, trailing: AppSpacing.pageHorizontal))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }

                if !pinnedNotes.isEmpty && viewModel.isViewingToday && !viewModel.hasActiveFilters {
                    pinnedNotesSection
                        .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 8, trailing: 0))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                if nextUpload != nil || currentGoal != nil {
                    focusSection
                        .listRowInsets(EdgeInsets(top: 6, leading: AppSpacing.pageHorizontal, bottom: 12, trailing: AppSpacing.pageHorizontal))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                if !overdueItems.isEmpty {
                    Section {
                        ForEach(overdueItems) { item in
                            scheduleRow(item, showDate: true, isOverdue: true)
                        }
                    } header: {
                        Text("Terlewat")
                            .kalaSectionHeader()
                            .foregroundStyle(AppColors.accentYouTube)
                            .padding(.horizontal, AppSpacing.pageHorizontal)
                            .padding(.top, 4)
                    }
                }

                Section {
                    if selectedDayItems.isEmpty {
                        EmptyStateView(
                            systemImage: viewModel.hasActiveFilters ? "magnifyingglass" : "sun.max",
                            title: viewModel.hasActiveFilters ? "Jadwal tidak ditemukan" : "Belum ada jadwal",
                            message: viewModel.hasActiveFilters
                                ? "Coba ubah kata kunci pencarian atau pilih kategori lain."
                                : "Susun rencana untuk tanggal ini agar tidak ada aktivitas penting yang terlewat.",
                            buttonTitle: viewModel.hasActiveFilters ? nil : "Tambah Jadwal"
                        ) {
                            viewModel.isShowingAddSheet = true
                        }
                        .listRowInsets(EdgeInsets(top: 4, leading: AppSpacing.pageHorizontal, bottom: 12, trailing: AppSpacing.pageHorizontal))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    } else {
                        ForEach(selectedDayItems) { item in
                            scheduleRow(item, showDate: false, isOverdue: false)
                        }
                    }
                } header: {
                    Text(viewModel.isViewingToday ? "Timeline Hari Ini" : "Jadwal \(KalaDateFormatters.headerDate.string(from: viewModel.selectedDate).capitalized)")
                        .kalaSectionHeader()
                        .padding(.horizontal, AppSpacing.pageHorizontal)
                        .padding(.top, 4)
                }

                Color.clear
                    .frame(height: 76)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .animation(KalaAnimation.smooth, value: selectedDayItems.map(\.isCompleted))

            fabButton
        }
        .task { await viewModel.refreshNotificationStatus() }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                referenceDate = .now
                Task { await viewModel.refreshNotificationStatus() }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            referenceDate = .now
        }
        .sheet(isPresented: $viewModel.isShowingAddSheet) {
            AddScheduleSheet { title, date, category, repeatRule, notes, offsets in
                viewModel.addSchedule(
                    title: title, scheduledDate: date, category: category,
                    repeatRule: repeatRule, notes: notes, reminderOffsets: offsets, in: modelContext
                )
            }
        }
        .sheet(item: $viewModel.editingItem) { item in
            AddScheduleSheet(
                existingItem: item,
                onSave: { title, date, category, repeatRule, notes, offsets in
                    viewModel.updateSchedule(
                        item, title: title, scheduledDate: date, category: category,
                        repeatRule: repeatRule, notes: notes, reminderOffsets: offsets, in: modelContext
                    )
                },
                onDelete: { viewModel.deleteSchedule(item, in: modelContext) }
            )
        }
        .sheet(item: $viewModel.editingPinnedNote) { note in
            AddNoteSheet(
                existingNote: note,
                onSave: { title, content, isPinned, reminderDate in
                    notesViewModel.updateNote(
                        note, title: title, content: content,
                        isPinned: isPinned, reminderDate: reminderDate, in: modelContext
                    )
                },
                onDelete: { notesViewModel.deleteNote(note, in: modelContext) }
            )
        }
        .sheet(item: $viewModel.focusSession) { session in
            FocusTimerSheet(session: session) {
                if let matched = allSchedules.first(where: { $0.id == session.sourceID }), !matched.isCompleted {
                    viewModel.toggleCompletion(for: matched, in: modelContext)
                }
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

    private func scheduleRow(_ item: ScheduleItem, showDate: Bool, isOverdue: Bool) -> some View {
        ScheduleCardView(
            item: item,
            smartContextNote: showDate ? nil : viewModel.latestFeedbackNote(for: item, in: modelContext),
            showDate: showDate,
            isOverdue: isOverdue,
            onTapCard: { viewModel.editingItem = item },
            onStartFocus: {
                viewModel.focusSession = FocusSessionContext(sourceType: "schedule", sourceID: item.id, title: item.title)
            },
            onToggleComplete: { viewModel.toggleCompletion(for: item, in: modelContext) }
        )
        .listRowInsets(EdgeInsets(top: 6, leading: AppSpacing.pageHorizontal, bottom: 6, trailing: AppSpacing.pageHorizontal))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                viewModel.deleteSchedule(item, in: modelContext)
            } label: { Label("Hapus", systemImage: "trash") }

            Button {
                viewModel.editingItem = item
            } label: { Label("Edit", systemImage: "pencil") }
            .tint(AppColors.accentPrimary)
        }
    }

    private var headerSection: some View {
        let allDone = completedCount == selectedDayItems.count && !selectedDayItems.isEmpty
        return HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(viewModel.isViewingToday ? "Hari Ini" : "Kalender").kalaSectionHeader()
                Text(KalaDateFormatters.headerDate.string(from: viewModel.selectedDate).capitalized)
                    .font(AppTypography.screenTitle)
                    .foregroundStyle(AppColors.textPrimary)
            }

            Spacer()

            HStack(spacing: 5) {
                if allDone {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(AppColors.accentSuccess)
                }
                Text("\(completedCount)/\(selectedDayItems.count)")
                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                    .contentTransition(.numericText())
                    .foregroundStyle(allDone ? AppColors.accentSuccess : AppColors.textPrimary)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 7)
            .background(AppColors.surfaceCard)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(allDone ? AppColors.accentSuccess.opacity(0.45) : AppColors.borderSubtle, lineWidth: 1))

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
            .accessibilityLabel("Pengaturan")
        }
    }

    private var searchAndFilterBar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppColors.textMuted)
                TextField("Cari jadwal...", text: $viewModel.searchText)
                    .font(AppTypography.body)
                    .foregroundStyle(AppColors.textPrimary)
                if !viewModel.searchText.isEmpty {
                    Button {
                        viewModel.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(AppColors.textMuted)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(AppColors.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(AppColors.borderSubtle, lineWidth: 1))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    categoryChip(title: "Semua", category: nil)
                    ForEach(ScheduleCategory.allCases) { cat in
                        categoryChip(title: cat.rawValue, category: cat)
                    }
                }
            }
        }
    }

    private func categoryChip(title: String, category: ScheduleCategory?) -> some View {
        let isSelected = viewModel.selectedCategory == category
        return Button {
            withAnimation(KalaAnimation.snappy) { viewModel.selectedCategory = category }
            HapticService.selection()
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .foregroundStyle(isSelected ? AppColors.bgPrimary : AppColors.textSecondary)
                .background {
                    if isSelected {
                        Capsule().fill(AppColors.accentPrimary).matchedGeometryEffect(id: "todayCat", in: catNamespace)
                    } else {
                        Capsule().fill(AppColors.accentSoftGray)
                    }
                }
        }
        .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.96))
    }

    private var focusSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Dalam Pantauan").kalaSectionHeader()

            if let slot = nextUpload {
                let channelName = channels.first { $0.id == slot.channelID }?.name ?? "Tanpa Channel"
                focusButton(
                    title: slot.videoTitle,
                    subtitle: "\(channelName) · \(KalaDateFormatters.dateTimeShort.string(from: slot.publishDate))",
                    symbol: "play.rectangle.fill",
                    tint: AppColors.accentYouTube
                ) {
                    router.youtubeSlotID = slot.id
                    router.selectedTab = .youtube
                }
            }

            if let goal = currentGoal {
                focusButton(
                    title: goal.title,
                    subtitle: "Sisa tabungan \(Rupiah.formatted(goal.remaining))",
                    symbol: "target",
                    tint: AppColors.accentGoal
                ) {
                    router.savingsGoalID = goal.persistentModelID
                    router.selectedTab = .goals
                }
            }
        }
    }

    private func focusButton(
        title: String, subtitle: String, symbol: String, tint: Color, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .foregroundStyle(tint)
                    .frame(width: 36, height: 36)
                    .background(tint.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.headline).foregroundStyle(AppColors.textPrimary)
                    Text(subtitle).font(.caption).foregroundStyle(AppColors.textSecondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppColors.textSecondary)
                    .accessibilityHidden(true)
            }
            .kalaCard()
        }
        .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.98))
    }

    private var pinnedNotesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Catatan Di-pin").kalaSectionHeader().padding(.horizontal, AppSpacing.pageHorizontal)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(pinnedNotes) { note in
                        Button {
                            HapticService.selection()
                            viewModel.editingPinnedNote = note
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(spacing: 5) {
                                    Image(systemName: "pin.fill").font(.system(size: 10, weight: .semibold)).foregroundStyle(AppColors.accentPrimary)
                                    Text(note.title.isEmpty ? "Pengingat" : note.title).font(.system(size: 12, weight: .semibold)).foregroundStyle(AppColors.textPrimary).lineLimit(1)
                                }
                                Text(note.content).font(AppTypography.caption).foregroundStyle(AppColors.textBody).lineLimit(2).multilineTextAlignment(.leading)
                            }
                            .frame(width: 196, alignment: .leading)
                            .kalaCard(padding: 12)
                        }
                        .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.97))
                    }
                }
                .padding(.horizontal, AppSpacing.pageHorizontal)
            }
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
        .accessibilityLabel("Tambah jadwal baru")
    }
}

#Preview {
    let schema = KalaApp.schema
    let container = try? ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
    Group {
        if let container {
            TodayView()
                .modelContainer(container)
                .environment(AppRouter())
                .environment(AppSettingsStore())
        } else {
            Text("Preview tidak tersedia")
        }
    }
}
