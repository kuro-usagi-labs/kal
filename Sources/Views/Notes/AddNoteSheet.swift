import SwiftUI

struct AddNoteSheet: View {
    let existingNote: ReminderNote?
    let onSave: (String, String, Bool, Date?) -> Void
    var onDelete: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @State private var title: String
    @State private var content: String
    @State private var isPinned: Bool
    @State private var hasReminder: Bool
    @State private var reminderDate: Date

    init(
        existingNote: ReminderNote? = nil,
        onSave: @escaping (String, String, Bool, Date?) -> Void,
        onDelete: (() -> Void)? = nil
    ) {
        self.existingNote = existingNote
        self.onSave = onSave
        self.onDelete = onDelete
        _title = State(initialValue: existingNote?.title ?? "")
        _content = State(initialValue: existingNote?.content ?? "")
        _isPinned = State(initialValue: existingNote?.isPinned ?? false)
        _hasReminder = State(initialValue: existingNote?.reminderDate != nil && !(existingNote?.isReminderDone ?? false))
        _reminderDate = State(initialValue: existingNote?.reminderDate ?? Date.now.addingTimeInterval(3600))
    }

    private var canSave: Bool {
        !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Judul (Opsional)")
                            .kalaSectionHeader()

                        TextField("Judul singkat catatan...", text: $title)
                            .font(AppTypography.body)
                            .padding(13)
                            .background(AppColors.bgSecondary)
                            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous)
                                    .stroke(AppColors.borderSubtle, lineWidth: 1)
                            )
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Isi Catatan")
                            .kalaSectionHeader()

                        TextField("Tulis hal penting yang rawan terlupa...", text: $content, axis: .vertical)
                            .lineLimit(4...8)
                            .font(AppTypography.body)
                            .padding(13)
                            .background(AppColors.bgSecondary)
                            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous)
                                    .stroke(AppColors.borderSubtle, lineWidth: 1)
                            )
                    }

                    VStack(spacing: 12) {
                        Toggle(isOn: $isPinned) {
                            HStack(spacing: 10) {
                                Image(systemName: isPinned ? "pin.fill" : "pin")
                                    .font(.system(size: 14))
                                    .foregroundStyle(AppColors.accentPrimary)
                                    .symbolEffect(.bounce, value: isPinned)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Pin ke Hari Ini")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(AppColors.textPrimary)
                                    Text("Tampilkan di bagian atas layar Hari Ini")
                                        .font(AppTypography.caption)
                                        .foregroundStyle(AppColors.textSecondary)
                                }
                            }
                        }
                        .tint(AppColors.accentPrimary)

                        Divider()
                            .overlay(AppColors.borderSubtle)

                        Toggle(isOn: $hasReminder.animation(KalaAnimation.smooth)) {
                            HStack(spacing: 10) {
                                Image(systemName: hasReminder ? "bell.badge.fill" : "bell")
                                    .font(.system(size: 14))
                                    .foregroundStyle(AppColors.accentPrimary)
                                    .symbolEffect(.bounce, value: hasReminder)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Pasang Pengingat")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(AppColors.textPrimary)
                                    Text("Kirim notifikasi lokal di jam yang ditentukan")
                                        .font(AppTypography.caption)
                                        .foregroundStyle(AppColors.textSecondary)
                                }
                            }
                        }
                        .tint(AppColors.accentPrimary)

                        if hasReminder {
                            DatePicker(
                                "Waktu pengingat",
                                selection: $reminderDate,
                                displayedComponents: [.date, .hourAndMinute]
                            )
                            .environment(\.locale, KalaDateFormatters.indonesianLocale)
                            .labelsHidden()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 4)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                    .kalaCard()

                    Button {
                        onSave(
                            title,
                            content,
                            isPinned,
                            hasReminder ? reminderDate : nil
                        )
                        dismiss()
                    } label: {
                        Text(existingNote == nil ? "Simpan Catatan" : "Perbarui Catatan")
                    }
                    .buttonStyle(KalaPrimaryButtonStyle(isDisabled: !canSave))
                    .disabled(!canSave)
                    .padding(.top, 4)

                    if let onDelete, existingNote != nil {
                        Button(role: .destructive) {
                            onDelete()
                            dismiss()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "trash")
                                    .font(.system(size: 14, weight: .semibold))
                                Text("Hapus Catatan")
                                    .font(.system(size: 14, weight: .semibold))
                            }
                            .foregroundStyle(AppColors.accentYouTube)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(AppColors.accentYouTube.opacity(0.08))
                            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                        }
                        .buttonStyle(KalaTactileButtonStyle())
                    }
                }
                .padding(AppSpacing.pageHorizontal)
            }
            .background(AppColors.bgPrimary)
            .navigationTitle(existingNote == nil ? "Catatan Baru" : "Edit Catatan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Batal") {
                        dismiss()
                    }
                    .foregroundStyle(AppColors.textSecondary)
                }
            }
        }
    }
}

#Preview {
    AddNoteSheet { _, _, _, _ in }
}
