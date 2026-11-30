import SwiftData
import SwiftUI

struct YouTubeChannelsView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \YouTubeChannel.name) private var channels: [YouTubeChannel]
    @State private var search = ""
    let slots: [YouTubeSlot]

    private var shownChannels: [YouTubeChannel] {
        let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return channels }
        return channels.filter { $0.name.localizedStandardContains(term) || $0.handle.localizedStandardContains(term) }
    }

    var body: some View {
        NavigationStack {
            List {
                if channels.isEmpty {
                    ContentUnavailableView(
                        "Belum ada channel",
                        systemImage: "person.crop.rectangle.stack",
                        description: Text("Tambahkan channel untuk mengelompokkan jadwal upload.")
                    )
                }

                ForEach(shownChannels) { channel in
                    NavigationLink {
                        YouTubeChannelEditor(channel: channel, slots: slots)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(channel.name).font(.headline)
                            if !channel.handle.isEmpty {
                                Text(channel.handle).foregroundStyle(.secondary)
                            }
                            let uploads = slots.filter { $0.channelID == channel.id }
                            Text("\(uploads.filter { !$0.isPublished }.count) antrean · \(uploads.filter(\.isPublished).count) tayang")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if !search.isEmpty && shownChannels.isEmpty && !channels.isEmpty {
                    ContentUnavailableView.search(text: search)
                }
            }
            .searchable(text: $search, prompt: "Cari nama atau handle")
            .navigationTitle("Kelola Channel")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Tutup") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink {
                        YouTubeChannelEditor(channel: nil, slots: slots)
                    } label: {
                        Label("Tambah Channel", systemImage: "plus")
                    }
                }
            }
        }
    }
}

private struct YouTubeChannelEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var channels: [YouTubeChannel]

    let channel: YouTubeChannel?
    let slots: [YouTubeSlot]
    @State private var name: String
    @State private var handle: String
    @State private var notes: String
    @State private var confirmsDeletion = false
    @State private var showsError = false

    init(channel: YouTubeChannel?, slots: [YouTubeSlot]) {
        self.channel = channel
        self.slots = slots
        _name = State(initialValue: channel?.name ?? "")
        _handle = State(initialValue: channel?.handle ?? "")
        _notes = State(initialValue: channel?.notes ?? "")
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var handleBody: String {
        let trimmed = handle.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.hasPrefix("@") ? String(trimmed.dropFirst()) : trimmed
    }
    private var normalizedHandle: String { handleBody.isEmpty ? "" : "@\(handleBody)" }
    private var isHandleValid: Bool {
        if handle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return true }
        return (3...30).contains(handleBody.count) && handleBody.unicodeScalars.allSatisfy {
            CharacterSet.alphanumerics.contains($0) || CharacterSet(charactersIn: "_.-").contains($0)
        }
    }
    private var isDuplicate: Bool {
        channels.contains {
            $0.id != channel?.id && !normalizedHandle.isEmpty
                && $0.handle.caseInsensitiveCompare(normalizedHandle) == .orderedSame
        }
    }

    var body: some View {
        Form {
            Section("Profil") {
                TextField("Nama channel", text: $name)
                TextField("@handle (opsional)", text: $handle)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                if !isHandleValid {
                    Text("Masukkan handle YouTube yang valid, misalnya @namachannel.")
                        .foregroundStyle(.secondary)
                } else if isDuplicate {
                    Text("Handle ini sudah dipakai oleh channel lain.")
                        .foregroundStyle(.secondary)
                }
            }
            Section("Catatan") {
                TextField("Topik, format, atau strategi konten", text: $notes, axis: .vertical)
                    .lineLimit(2...5)
            }
            if let channel {
                Section {
                    if let url = channel.channelURL {
                        Link(destination: url) {
                            Label("Buka Channel di YouTube", systemImage: "arrow.up.right.square")
                        }
                    }
                    Button("Hapus Channel", role: .destructive) { confirmsDeletion = true }
                }
            }
        }
        .navigationTitle(channel == nil ? "Channel Baru" : "Edit Channel")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Simpan", action: save)
                    .disabled(trimmedName.isEmpty || !isHandleValid || isDuplicate)
            }
        }
        .confirmationDialog("Hapus channel ini?", isPresented: $confirmsDeletion, titleVisibility: .visible) {
            Button("Hapus Channel", role: .destructive) { deleteChannel() }
        } message: {
            Text("Video dan jadwalnya akan dipindahkan ke Tanpa Channel.")
        }
        .alert("Perubahan gagal disimpan", isPresented: $showsError) {
            Button("OK", role: .cancel) {}
        }
    }

    private func save() {
        let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if let channel {
            channel.name = trimmedName
            channel.handle = normalizedHandle
            channel.notes = trimmedNotes
        } else {
            context.insert(YouTubeChannel(name: trimmedName, handle: normalizedHandle, notes: trimmedNotes))
        }
        commit()
    }

    private func deleteChannel() {
        guard let channel else { return }
        for slot in slots where slot.channelID == channel.id {
            slot.channelID = nil
        }
        context.delete(channel)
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
