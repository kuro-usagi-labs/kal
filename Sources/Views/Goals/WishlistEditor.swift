import SwiftData
import SwiftUI

struct WishlistEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    let item: WishlistItem?

    @State private var title: String
    @State private var category: String
    @State private var cost: String
    @State private var link: String
    @State private var notes: String
    @State private var confirmsDeletion = false
    @State private var showsError = false

    init(item: WishlistItem?) {
        self.item = item
        _title = State(initialValue: item?.title ?? "")
        _category = State(initialValue: item?.category ?? "")
        _cost = State(initialValue: item?.estimatedCost.map { String($0) } ?? "")
        _link = State(initialValue: item?.link ?? "")
        _notes = State(initialValue: item?.notes ?? "")
    }

    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedLink: String { link.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var amount: Int64? { Rupiah.amount(from: cost) }
    private var validURL: URL? {
        guard let components = URLComponents(string: trimmedLink),
              let scheme = components.scheme?.lowercased(),
              scheme == "https" || scheme == "http",
              let host = components.host, !host.isEmpty,
              components.user == nil, components.password == nil
        else { return nil }
        return components.url
    }
    private var canSave: Bool {
        !trimmedTitle.isEmpty
            && (cost.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || amount != nil)
            && (trimmedLink.isEmpty || validURL != nil)
    }

    var body: some View {
        Form {
            Section("Keinginan") {
                TextField("Nama item", text: $title)
                TextField("Kategori (opsional)", text: $category)
                RupiahField(title: "Perkiraan biaya (Rp, opsional)", value: $cost)
            }
            Section("Referensi") {
                TextField("Tautan (opsional)", text: $link)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                if !trimmedLink.isEmpty && validURL == nil {
                    Text("Masukkan tautan lengkap yang diawali https:// atau http://.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if let validURL {
                    Link(destination: validURL) {
                        Label("Buka Tautan", systemImage: "arrow.up.right.square")
                    }
                }
                TextField("Catatan (opsional)", text: $notes, axis: .vertical).lineLimit(2...5)
            }
            if let item {
                Section {
                    if let date = item.completedAt {
                        Label("Tercapai \(KalaDateFormatters.headerDate.string(from: date))", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(AppColors.accentGoal)
                    }
                    Button("Hapus Item", role: .destructive) { confirmsDeletion = true }
                }
            }
        }
        .navigationTitle(item == nil ? "Wishlist Baru" : "Edit Wishlist")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if item == nil {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Batal") { dismiss() }
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Simpan", action: save).disabled(!canSave)
            }
        }
        .confirmationDialog("Hapus item ini?", isPresented: $confirmsDeletion, titleVisibility: .visible) {
            Button("Hapus Item", role: .destructive) {
                guard let item else { return }
                context.delete(item)
                commit()
            }
        }
        .alert("Perubahan wishlist gagal disimpan", isPresented: $showsError) {
            Button("OK", role: .cancel) {}
        }
    }

    private func save() {
        guard canSave else { return }
        let trimmedCategory = category.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        let confirmedLink = validURL?.absoluteString ?? ""
        if let item {
            item.title = trimmedTitle
            item.category = trimmedCategory
            item.estimatedCost = amount
            item.notes = trimmedNotes
            item.link = confirmedLink
        } else {
            context.insert(WishlistItem(
                title: trimmedTitle, category: trimmedCategory, estimatedCost: amount,
                notes: trimmedNotes, link: confirmedLink
            ))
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
