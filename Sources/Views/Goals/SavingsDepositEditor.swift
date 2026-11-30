import SwiftData
import SwiftUI

struct SavingsDepositEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    let goal: SavingsGoal
    let deposit: SavingsDeposit?

    @State private var nominal: String
    @State private var date: Date
    @State private var notes: String
    @State private var confirmsDeletion = false
    @State private var showsError = false

    init(goal: SavingsGoal, deposit: SavingsDeposit?) {
        self.goal = goal
        self.deposit = deposit
        _nominal = State(initialValue: deposit.map { String($0.amount) } ?? "")
        _date = State(initialValue: deposit?.date ?? .now)
        _notes = State(initialValue: deposit?.notes ?? "")
    }

    private var amount: Int64? { Rupiah.amount(from: nominal) }
    private var exceedsLimit: Bool {
        guard let amount else { return false }
        let savedWithoutDeposit = goal.saved - (deposit?.amount ?? 0)
        return savedWithoutDeposit.addingReportingOverflow(amount).overflow
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(goal.title) {
                    RupiahField(title: "Setoran (Rp)", value: $nominal)
                    if exceedsLimit {
                        Text("Setoran ini melebihi batas nominal tabungan.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    DatePicker("Tanggal setoran", selection: $date, in: ...Date.now, displayedComponents: .date)
                        .environment(\.locale, KalaDateFormatters.indonesianLocale)
                    TextField("Catatan (opsional)", text: $notes, axis: .vertical).lineLimit(2...5)
                }

                if deposit != nil {
                    Section {
                        Button("Hapus Setoran", role: .destructive) { confirmsDeletion = true }
                    }
                }
            }
            .navigationTitle(deposit == nil ? "Setoran Baru" : "Edit Setoran")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Batal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Simpan", action: save).disabled(amount == nil || exceedsLimit)
                }
            }
            .confirmationDialog("Hapus setoran ini?", isPresented: $confirmsDeletion, titleVisibility: .visible) {
                Button("Hapus Setoran", role: .destructive) {
                    guard let deposit else { return }
                    goal.deposits.removeAll { $0.persistentModelID == deposit.persistentModelID }
                    context.delete(deposit)
                    commit()
                }
            }
            .alert("Perubahan setoran gagal disimpan", isPresented: $showsError) {
                Button("OK", role: .cancel) {}
            }
        }
    }

    private func save() {
        guard let amount, !exceedsLimit else { return }
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if let deposit {
            deposit.amount = amount
            deposit.date = date
            deposit.notes = trimmedNotes
        } else {
            let entry = SavingsDeposit(amount: amount, date: date, notes: trimmedNotes)
            context.insert(entry)
            goal.deposits.append(entry)
        }
        commit()
    }

    private func commit() {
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
