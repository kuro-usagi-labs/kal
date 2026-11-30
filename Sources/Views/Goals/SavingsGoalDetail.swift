import SwiftData
import SwiftUI

struct SavingsGoalDetail: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    let goal: SavingsGoal

    @State private var addsDeposit = false
    @State private var editingDeposit: SavingsDeposit?
    @State private var confirmsDeletion = false
    @State private var showsError = false

    var body: some View {
        List {
            Section {
                SavingsProgressView(goal: goal)
                    .padding(.vertical, 8)
                if !goal.notes.isEmpty {
                    Text(goal.notes)
                }
                Button {
                    addsDeposit = true
                } label: {
                    Label("Catat Setoran", systemImage: "plus.circle.fill")
                }
                .foregroundStyle(AppColors.accentGoal)
            }

            Section("Riwayat Setoran") {
                if goal.deposits.isEmpty {
                    Text("Belum ada setoran. Catat setoran pertama untuk mulai memantau progres.")
                        .foregroundStyle(.secondary)
                }
                ForEach(goal.deposits.sorted { $0.date > $1.date }) { deposit in
                    Button {
                        editingDeposit = deposit
                    } label: {
                        HStack(alignment: .top, spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(Rupiah.formatted(deposit.amount))
                                    .font(.headline)
                                    .monospacedDigit()
                                Text(KalaDateFormatters.headerDate.string(from: deposit.date))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                if !deposit.notes.isEmpty {
                                    Text(deposit.notes).foregroundStyle(.secondary)
                                }
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "pencil")
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Edit setoran")
                }
            }

            Section {
                NavigationLink("Edit Target") {
                    SavingsGoalEditor(goal: goal)
                }
                Button("Hapus Target", role: .destructive) { confirmsDeletion = true }
            }
        }
        .navigationTitle("Target Tabungan")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $addsDeposit) {
            SavingsDepositEditor(goal: goal, deposit: nil)
        }
        .sheet(item: $editingDeposit) { deposit in
            SavingsDepositEditor(goal: goal, deposit: deposit)
        }
        .confirmationDialog("Hapus target ini?", isPresented: $confirmsDeletion, titleVisibility: .visible) {
            Button("Hapus Target", role: .destructive) { deleteGoal() }
        } message: {
            Text("Semua setoran pada target ini juga akan dihapus.")
        }
        .alert("Target gagal dihapus", isPresented: $showsError) {
            Button("OK", role: .cancel) {}
        }
    }

    private func deleteGoal() {
        context.delete(goal)
        do {
            try context.save()
            dismiss()
        } catch {
            context.rollback()
            showsError = true
        }
    }
}

struct SavingsGoalEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    let goal: SavingsGoal?

    @State private var title: String
    @State private var target: String
    @State private var hasDeadline: Bool
    @State private var deadline: Date
    @State private var notes: String
    @State private var showsError = false

    init(goal: SavingsGoal?) {
        self.goal = goal
        _title = State(initialValue: goal?.title ?? "")
        _target = State(initialValue: goal.map { String($0.target) } ?? "")
        _hasDeadline = State(initialValue: goal?.deadline != nil)
        _deadline = State(initialValue: goal?.deadline ?? .now)
        _notes = State(initialValue: goal?.notes ?? "")
    }

    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var amount: Int64? { Rupiah.amount(from: target) }

    var body: some View {
        Form {
            Section("Target") {
                TextField("Nama target", text: $title)
                RupiahField(title: "Target (Rp)", value: $target)
            }

            Section("Rencana") {
                Toggle("Pakai tenggat", isOn: $hasDeadline)
                if hasDeadline {
                    DatePicker("Tenggat", selection: $deadline, displayedComponents: .date)
                        .environment(\.locale, KalaDateFormatters.indonesianLocale)
                }
                TextField("Catatan (opsional)", text: $notes, axis: .vertical).lineLimit(2...5)
            }
        }
        .navigationTitle(goal == nil ? "Target Baru" : "Edit Target")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if goal == nil {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Batal") { dismiss() }
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Simpan", action: save).disabled(trimmedTitle.isEmpty || amount == nil)
            }
        }
        .alert("Target gagal disimpan", isPresented: $showsError) {
            Button("OK", role: .cancel) {}
        }
    }

    private func save() {
        guard !trimmedTitle.isEmpty, let amount else { return }
        let dueDate = hasDeadline ? Calendar.current.startOfDay(for: deadline) : nil
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if let goal {
            goal.title = trimmedTitle
            goal.target = amount
            goal.deadline = dueDate
            goal.notes = trimmedNotes
        } else {
            context.insert(SavingsGoal(title: trimmedTitle, target: amount, deadline: dueDate, notes: trimmedNotes))
        }
        do {
            try context.save()
            HapticService.success()
            dismiss()
        } catch {
            context.rollback()
            showsError = true
        }
    }
}

struct RupiahField: View {
    let title: String
    @Binding var value: String

    var body: some View {
        TextField(title, text: $value)
            .keyboardType(.numberPad)
        if !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && Rupiah.amount(from: value) == nil {
            Text("Masukkan nominal rupiah utuh di atas nol, misalnya 50000.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}
