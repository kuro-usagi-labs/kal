import SwiftUI

struct AddYouTubeSlotSheet: View {
    let existingSlot: YouTubeSlot?
    let channels: [YouTubeChannel]
    let onSave: (YouTubeSlotDraft) -> Bool
    var onDelete: (() -> Bool)? = nil

    @Environment(\.dismiss) private var dismiss
    @Namespace private var formatNamespace

    @State private var videoTitle: String
    @State private var format: VideoFormat
    @State private var publishDate: Date
    @State private var notes: String
    @State private var hookText: String
    @State private var descriptionText: String
    @State private var tagsText: String
    @State private var checklist: [ChecklistItem]
    @State private var hasEditedChecklist = false
    @State private var newChecklistTitle = ""
    @State private var channelID: UUID?
    @State private var confirmsDeletion = false
    @State private var showsSaveError = false

    init(
        existingSlot: YouTubeSlot? = nil,
        channels: [YouTubeChannel],
        initialChannelID: UUID? = nil,
        onSave: @escaping (YouTubeSlotDraft) -> Bool,
        onDelete: (() -> Bool)? = nil
    ) {
        self.existingSlot = existingSlot
        self.onSave = onSave
        self.onDelete = onDelete
        let initialFormat = existingSlot?.format ?? .shorts
        self.channels = channels
        _channelID = State(initialValue: existingSlot == nil ? initialChannelID : existingSlot?.channelID)
        _videoTitle = State(initialValue: existingSlot?.videoTitle ?? "")
        _format = State(initialValue: initialFormat)
        _publishDate = State(initialValue: existingSlot?.publishDate ?? Date.now.addingTimeInterval(14400))
        _notes = State(initialValue: existingSlot?.notes ?? "")
        _hookText = State(initialValue: existingSlot?.hookText ?? "")
        _descriptionText = State(initialValue: existingSlot?.descriptionText ?? "")
        _tagsText = State(initialValue: existingSlot?.tagsText ?? "")
        _checklist = State(initialValue: existingSlot?.checklist ?? ChecklistItem.defaultYouTubeChecklist(for: initialFormat))
    }

    private var canSave: Bool {
        !videoTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    formSection(title: "Judul Video") {
                        styledTextField("Contoh: Shorts Tutorial Cepat #12", text: $videoTitle)
                    }

                    if !channels.isEmpty {
                        formSection(title: "Channel") {
                            Picker("Channel", selection: $channelID) {
                                Text("Tanpa Channel").tag(nil as UUID?)
                                ForEach(channels) { channel in
                                    Text(channel.name).tag(Optional(channel.id))
                                }
                            }
                            .tint(AppColors.textPrimary)
                        }
                    }

                    formSection(title: "Format Video") {
                        HStack(spacing: 6) {
                            ForEach(VideoFormat.allCases) { itemFormat in
                                let isSelected = format == itemFormat
                                Button {
                                    withAnimation(KalaAnimation.snappy) {
                                        format = itemFormat
                                        if existingSlot == nil && !hasEditedChecklist {
                                            checklist = ChecklistItem.defaultYouTubeChecklist(for: itemFormat)
                                        }
                                    }
                                    HapticService.selection()
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: itemFormat == .shorts ? "bolt.fill" : "film.fill")
                                            .font(.system(size: 12, weight: .semibold))
                                        Text(itemFormat.rawValue).font(.system(size: 14, weight: .semibold))
                                    }
                                    .frame(maxWidth: .infinity).padding(.vertical, 11)
                                    .foregroundStyle(isSelected ? AppColors.bgPrimary : AppColors.textPrimary)
                                    .background {
                                        if isSelected {
                                            RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous)
                                                .fill(AppColors.accentPrimary)
                                                .matchedGeometryEffect(id: "formatPill", in: formatNamespace)
                                        }
                                    }
                                }
                                .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.96))
                            }
                        }
                        .padding(4)
                        .background(AppColors.accentSoftGray)
                        .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius + 3, style: .continuous))
                    }

                    formSection(title: "Target Tanggal & Jam Tayang") {
                        VStack(alignment: .leading, spacing: 6) {
                            DatePicker("Jadwal tayang", selection: $publishDate, displayedComponents: [.date, .hourAndMinute])
                                .environment(\.locale, KalaDateFormatters.indonesianLocale)
                                .labelsHidden()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(AppColors.bgSecondary)
                                .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous).stroke(AppColors.borderSubtle, lineWidth: 1))

                            HStack(spacing: 5) {
                                Image(systemName: "bell.badge.fill").font(.system(size: 11))
                                Text("Pengingat H-2 jam otomatis aktif jika ceklis persiapan belum 100%.").font(AppTypography.caption)
                            }
                            .foregroundStyle(AppColors.textSecondary)
                        }
                    }

                    formSection(title: "Aset Siap Salin (Opsional)") {
                        VStack(spacing: 10) {
                            styledTextField("Hook 3 detik pertama...", text: $hookText, lines: 1...3)
                            styledTextField("Deskripsi video...", text: $descriptionText, lines: 2...4)
                            styledTextField("Tag / hashtag (contoh: #shorts #tutorial)", text: $tagsText, lines: 1...2)
                        }
                    }

                    formSection(title: "Mini-Checklist Pra-Upload (\(format.rawValue))") {
                        VStack(spacing: 8) {
                            ForEach(checklist) { item in
                                HStack {
                                    Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 14))
                                        .foregroundStyle(item.isDone ? AppColors.accentSuccess : AppColors.textMuted)
                                    Text(item.title).font(AppTypography.body).foregroundStyle(AppColors.textPrimary)
                                    Spacer()
                                    Button {
                                        withAnimation(KalaAnimation.snappy) {
                                            checklist.removeAll { $0.id == item.id }
                                            hasEditedChecklist = true
                                        }
                                        HapticService.selection()
                                    } label: {
                                        Image(systemName: "xmark.circle.fill").foregroundStyle(AppColors.textMuted)
                                    }
                                    .buttonStyle(KalaTactileButtonStyle())
                                }
                                .padding(.horizontal, 12).padding(.vertical, 10)
                                .background(AppColors.bgSecondary)
                                .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous).stroke(AppColors.borderSubtle, lineWidth: 1))
                            }

                            HStack(spacing: 8) {
                                TextField("Tambah item ceklis...", text: $newChecklistTitle)
                                    .font(AppTypography.body)
                                    .submitLabel(.done)
                                    .onSubmit { appendChecklistItem() }
                                    .padding(11)
                                    .background(AppColors.bgSecondary)
                                    .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous).stroke(AppColors.borderSubtle, lineWidth: 1))

                                Button(action: appendChecklistItem) {
                                    Image(systemName: "plus")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundStyle(AppColors.bgPrimary)
                                        .frame(width: 42, height: 42)
                                        .background(AppColors.accentPrimary)
                                        .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                                }
                                .buttonStyle(KalaTactileButtonStyle())
                            }
                        }
                    }

                    formSection(title: "Catatan Produksi (Opsional)") {
                        styledTextField("Catatan tambahan atau referensi...", text: $notes, lines: 2...4)
                    }

                    Button {
                        let saved = onSave(YouTubeSlotDraft(
                            title: videoTitle, format: format, publishDate: publishDate, notes: notes,
                            hook: hookText, description: descriptionText, tags: tagsText,
                            checklist: checklist, channelID: channelID
                        ))
                        if saved { dismiss() } else { showsSaveError = true }
                    } label: {
                        Text(existingSlot == nil ? "Simpan Jadwal Upload" : "Perbarui Slot Upload")
                    }
                    .buttonStyle(KalaPrimaryButtonStyle(isDisabled: !canSave))
                    .disabled(!canSave)
                    .padding(.top, 4)

                    if onDelete != nil {
                        Button(role: .destructive) {
                            confirmsDeletion = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "trash").font(.system(size: 14, weight: .semibold))
                                Text("Hapus Slot Upload").font(.system(size: 14, weight: .semibold))
                            }
                            .foregroundStyle(AppColors.accentYouTube)
                            .frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(AppColors.accentYouTube.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                        }
                        .buttonStyle(KalaTactileButtonStyle())
                    }
                }
                .padding(AppSpacing.pageHorizontal)
            }
            .background(AppColors.bgPrimary)
            .navigationTitle(existingSlot == nil ? "Jadwal Upload Baru" : "Edit Slot Upload")
            .navigationBarTitleDisplayMode(.inline)
            .confirmationDialog("Hapus jadwal ini?", isPresented: $confirmsDeletion, titleVisibility: .visible) {
                Button("Hapus Jadwal", role: .destructive) {
                    if onDelete?() == true { dismiss() } else { showsSaveError = true }
                }
            }
            .alert("Perubahan gagal disimpan", isPresented: $showsSaveError) {
                Button("OK", role: .cancel) {}
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Batal") { dismiss() }.foregroundStyle(AppColors.textSecondary)
                }
            }
        }
    }

    private func styledTextField(_ placeholder: String, text: Binding<String>, lines: ClosedRange<Int> = 1...1) -> some View {
        TextField(placeholder, text: text, axis: lines.upperBound > 1 ? .vertical : .horizontal)
            .lineLimit(lines)
            .font(AppTypography.body)
            .padding(13)
            .background(AppColors.bgSecondary)
            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous).stroke(AppColors.borderSubtle, lineWidth: 1))
    }

    private func appendChecklistItem() {
        let trimmed = newChecklistTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        withAnimation(KalaAnimation.snappy) {
            checklist.append(ChecklistItem(title: trimmed))
            hasEditedChecklist = true
        }
        newChecklistTitle = ""
        HapticService.selection()
    }

    private func formSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).kalaSectionHeader()
            content()
        }
    }
}

#Preview {
    AddYouTubeSlotSheet(channels: []) { _ in true }
}
