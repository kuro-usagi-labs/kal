import SwiftData
import SwiftUI

private enum GoalSection: String, CaseIterable, Identifiable {
    case savings = "Tabungan"
    case wishlist = "Wishlist"

    var id: Self { self }
}

struct GoalsView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppRouter.self) private var router
    @Query(sort: \SavingsGoal.createdAt, order: .reverse) private var goals: [SavingsGoal]
    @Query(sort: \WishlistItem.createdAt, order: .reverse) private var wishes: [WishlistItem]

    @State private var section = GoalSection.savings
    @State private var showsCompleted = false
    @State private var search = ""
    @State private var showsNewItem = false
    @State private var showsError = false
    @State private var routedGoal: SavingsGoal?

    private var displayedWishes: [WishlistItem] {
        let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return wishes.filter { item in
            item.isComplete == showsCompleted && (
                term.isEmpty || item.title.localizedStandardContains(term)
                    || item.category.localizedStandardContains(term)
            )
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Picker("Jenis tujuan", selection: $section) {
                    ForEach(GoalSection.allCases) { entry in
                        Text(entry.rawValue).tag(entry)
                    }
                }
                .pickerStyle(.segmented)
                .listRowInsets(EdgeInsets(top: 8, leading: 20, bottom: 8, trailing: 20))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

                switch section {
                case .savings:
                    savingsContent
                case .wishlist:
                    wishlistContent
                }
            }
            .listStyle(.insetGrouped)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Tujuan")
            .navigationDestination(item: $routedGoal) { goal in
                SavingsGoalDetail(goal: goal)
            }
            .onChange(of: router.savingsGoalID, initial: true) { _, id in
                guard let id else { return }
                section = .savings
                routedGoal = goals.first { $0.persistentModelID == id }
                router.savingsGoalID = nil
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showsNewItem = true
                    } label: {
                        Label(
                            section == .savings ? "Tambah Target Tabungan" : "Tambah Wishlist",
                            systemImage: "plus"
                        )
                    }
                }
            }
            .sheet(isPresented: $showsNewItem) {
                NavigationStack {
                    if section == .savings {
                        SavingsGoalEditor(goal: nil)
                    } else {
                        WishlistEditor(item: nil)
                    }
                }
            }
            .alert("Checklist gagal disimpan", isPresented: $showsError) {
                Button("OK", role: .cancel) {}
            }
        }
    }

    @ViewBuilder
    private var savingsContent: some View {
        if goals.isEmpty {
            ContentUnavailableView {
                Label("Mulai menabung", systemImage: "target")
            } description: {
                Text("Buat target, catat setiap setoran, dan lihat sisa yang perlu ditabung.")
            } actions: {
                Button("Tambah Target") { showsNewItem = true }
                    .buttonStyle(.borderedProminent)
            }
            .listRowBackground(Color.clear)
        } else {
            let active = goals.filter { !$0.isComplete }
            let completed = goals.filter(\.isComplete)
            if !active.isEmpty { savingsSection("Sedang Ditabung", goals: active) }
            if !completed.isEmpty { savingsSection("Tercapai", goals: completed) }
        }
    }

    private func savingsSection(_ title: String, goals: [SavingsGoal]) -> some View {
        Section("\(title) · \(goals.count)") {
            ForEach(goals) { goal in
                NavigationLink {
                    SavingsGoalDetail(goal: goal)
                } label: {
                    SavingsProgressView(goal: goal)
                        .padding(.vertical, 6)
                }
            }
        }
    }

    @ViewBuilder
    private var wishlistContent: some View {
        let completed = wishes.filter(\.isComplete).count
        Section {
            Picker("Status wishlist", selection: $showsCompleted) {
                Text("Diinginkan (\(wishes.count - completed))").tag(false)
                Text("Tercapai (\(completed))").tag(true)
            }
            .pickerStyle(.segmented)

            TextField("Cari nama atau kategori", text: $search)
                .submitLabel(.search)
        }

        if displayedWishes.isEmpty {
            if !search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                ContentUnavailableView.search(text: search)
                    .listRowBackground(Color.clear)
            } else {
                ContentUnavailableView(
                    showsCompleted ? "Belum ada wishlist tercapai" : "Daftar keinginan kosong",
                    systemImage: showsCompleted ? "checkmark.circle" : "checklist",
                    description: Text(showsCompleted
                        ? "Item yang dicentang akan muncul di sini."
                        : "Tambahkan hal yang ingin kamu miliki atau lakukan.")
                )
                .listRowBackground(Color.clear)
            }
        }

        ForEach(displayedWishes) { item in
            HStack(spacing: 8) {
                Button {
                    toggle(item)
                } label: {
                    Image(systemName: item.isComplete ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .foregroundStyle(item.isComplete ? AppColors.accentGoal : AppColors.textSecondary)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(item.isComplete ? "Buka kembali \(item.title)" : "Centang \(item.title)")

                NavigationLink {
                    WishlistEditor(item: item)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title)
                            .font(.headline)
                            .strikethrough(item.isComplete)
                        if !item.category.isEmpty {
                            Text(item.category).font(.subheadline).foregroundStyle(.secondary)
                        }
                        if let estimatedCost = item.estimatedCost {
                            Text(Rupiah.formatted(estimatedCost)).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }

    private func toggle(_ item: WishlistItem) {
        item.completedAt = item.isComplete ? nil : .now
        do {
            try context.save()
            HapticService.selection()
        } catch {
            context.rollback()
            showsError = true
        }
    }
}

struct SavingsProgressView: View {
    let goal: SavingsGoal

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(goal.title).font(.headline).foregroundStyle(AppColors.textPrimary)

            Text("\(Rupiah.formatted(goal.saved)) dari \(Rupiah.formatted(goal.target))")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AppColors.accentGoal)
                .monospacedDigit()

            ProgressView(value: goal.progress)
                .tint(AppColors.accentGoal)
                .accessibilityLabel("Progres tabungan")
                .accessibilityValue(goal.progress.formatted(.percent.precision(.fractionLength(0))))

            if goal.isComplete {
                Label("Target tercapai", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(AppColors.accentGoal)
                    .font(.subheadline)
            } else {
                Text("Sisa \(Rupiah.formatted(goal.remaining))")
                    .font(.subheadline)
                    .foregroundStyle(AppColors.textSecondary)
            }

            if let deadline = goal.deadline {
                let isLate = !goal.isComplete && deadline < Calendar.current.startOfDay(for: .now)
                Label(
                    "\(isLate ? "Lewat tenggat" : "Tenggat") · \(KalaDateFormatters.headerDate.string(from: deadline))",
                    systemImage: isLate ? "exclamationmark.circle" : "calendar"
                )
                .font(.caption)
                .foregroundStyle(AppColors.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
