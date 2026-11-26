import SwiftData
import SwiftUI

struct NotesView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppRouter.self) private var router

    @Query(sort: \ReminderNote.updatedAt, order: .reverse)
    private var allNotes: [ReminderNote]

    @Namespace private var filterNamespace
    @State private var viewModel = NotesViewModel()

    private var displayedNotes: [ReminderNote] {
        viewModel.filteredNotes(from: allNotes)
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            AppColors.bgSecondary.ignoresSafeArea()

            List {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Pengingat Cepat").kalaSectionHeader()
                            Text("Catatan").font(AppTypography.screenTitle).foregroundStyle(AppColors.textPrimary)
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

                    filterPills
                }
                .listRowInsets(EdgeInsets(top: 12, leading: AppSpacing.pageHorizontal, bottom: 10, trailing: AppSpacing.pageHorizontal))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

                if displayedNotes.isEmpty {
                    EmptyStateView(
                        systemImage: "note.text",
                        title: emptyStateTitle,
                        message: "Catat hal penting yang rawan terlupa, lalu pin ke layar Hari Ini atau pasang alarm dalam satu ketukan.",
                        buttonTitle: "Tambah Catatan"
                    ) {
                        viewModel.isShowingAddSheet = true
                    }
                    .listRowInsets(EdgeInsets(top: 6, leading: AppSpacing.pageHorizontal, bottom: 12, trailing: AppSpacing.pageHorizontal))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                } else {
                    ForEach(displayedNotes) { note in
                        NoteCardView(
                            note: note,
                            onTogglePin: { viewModel.togglePin(for: note, in: modelContext) },
                            onTapAlarm: { viewModel.editingNote = note }
                        )
                        .listRowInsets(EdgeInsets(top: 6, leading: AppSpacing.pageHorizontal, bottom: 6, trailing: AppSpacing.pageHorizontal))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            HapticService.selection()
                            viewModel.editingNote = note
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                viewModel.deleteNote(note, in: modelContext)
                            } label: { Label("Hapus", systemImage: "trash") }

                            if note.reminderDate != nil && !note.isReminderDone {
                                Button {
                                    viewModel.clearReminder(for: note, in: modelContext)
                                } label: { Label("Matikan Alarm", systemImage: "bell.slash") }
                                .tint(AppColors.accentWarning)
                            }

                            Button {
                                viewModel.editingNote = note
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
            .animation(KalaAnimation.smooth, value: viewModel.selectedFilter)

            fabButton
        }
        .sheet(isPresented: $viewModel.isShowingAddSheet) {
            AddNoteSheet { title, content, isPinned, reminderDate in
                viewModel.addNote(
                    title: title, content: content, isPinned: isPinned,
                    reminderDate: reminderDate, in: modelContext
                )
            }
        }
        .sheet(item: $viewModel.editingNote) { note in
            AddNoteSheet(
                existingNote: note,
                onSave: { title, content, isPinned, reminderDate in
                    viewModel.updateNote(
                        note, title: title, content: content,
                        isPinned: isPinned, reminderDate: reminderDate, in: modelContext
                    )
                },
                onDelete: { viewModel.deleteNote(note, in: modelContext) }
            )
        }
    }

    private var emptyStateTitle: String {
        switch viewModel.selectedFilter {
        case .all: return "Belum ada catatan"
        case .pinned: return "Belum ada catatan yang di-pin"
        case .withReminder: return "Belum ada catatan berpengingat"
        }
    }

    private var filterPills: some View {
        HStack(spacing: 6) {
            ForEach(NotesFilterOption.allCases) { option in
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
                                Capsule().fill(AppColors.accentPrimary).matchedGeometryEffect(id: "noteFilter", in: filterNamespace)
                            } else {
                                Capsule().fill(AppColors.accentSoftGray)
                            }
                        }
                }
                .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.96))
            }
            Spacer()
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
        .accessibilityLabel("Tambah catatan baru")
    }
}

#Preview {
    let schema = Schema([ScheduleItem.self, YouTubeSlot.self, ReminderNote.self, ActivityFeedback.self])
    let container = try? ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
    Group {
        if let container { NotesView().environment(AppRouter()).modelContainer(container) } else { Text("Preview tidak tersedia") }
    }
}
