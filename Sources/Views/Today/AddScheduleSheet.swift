import SwiftUI

struct AddScheduleSheet: View {
    let existingItem: ScheduleItem?
    let onSave: (String, Date, ScheduleCategory, RepeatRule, String, [Int]) -> Void
    var onDelete: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @Namespace private var categoryNamespace
    @Namespace private var repeatNamespace

    @State private var title: String
    @State private var scheduledDate: Date
    @State private var category: ScheduleCategory
    @State private var repeatRule: RepeatRule
    @State private var notes: String
    @State private var selectedOffsets: Set<Int>

    init(
        existingItem: ScheduleItem? = nil,
        onSave: @escaping (String, Date, ScheduleCategory, RepeatRule, String, [Int]) -> Void,
        onDelete: (() -> Void)? = nil
    ) {
        self.existingItem = existingItem
        self.onSave = onSave
        self.onDelete = onDelete
        _title = State(initialValue: existingItem?.title ?? "")
        _scheduledDate = State(initialValue: existingItem?.scheduledDate ?? Date.now.addingTimeInterval(1800))
        _category = State(initialValue: existingItem?.category ?? .routine)
        _repeatRule = State(initialValue: existingItem?.repeatRule ?? .none)
        _notes = State(initialValue: existingItem?.notes ?? "")
        _selectedOffsets = State(initialValue: Set(existingItem?.reminderOffsets ?? [0, 15]))
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    formSection(title: "Judul Aktivitas") {
                        TextField("Contoh: Olahraga pagi, Edit video...", text: $title)
                            .font(AppTypography.body)
                            .padding(13)
                            .background(AppColors.bgSecondary)
                            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous)
                                    .stroke(AppColors.borderSubtle, lineWidth: 1)
                            )
                    }

                    formSection(title: "Tanggal & Jam") {
                        DatePicker(
                            "Waktu pelaksanaan",
                            selection: $scheduledDate,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                        .environment(\.locale, KalaDateFormatters.indonesianLocale)
                        .labelsHidden()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(AppColors.bgSecondary)
                        .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous)
                                .stroke(AppColors.borderSubtle, lineWidth: 1)
                        )
                    }

                    formSection(title: "Kategori") {
                        HStack(spacing: 6) {
                            ForEach(ScheduleCategory.allCases) { itemCategory in
                                let isSelected = category == itemCategory
                                Button {
                                    withAnimation(KalaAnimation.snappy) {
                                        category = itemCategory
                                    }
                                    HapticService.selection()
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: itemCategory.systemImage)
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(isSelected ? AppColors.bgPrimary : itemCategory.indicatorColor)
                                        Text(itemCategory.rawValue)
                                            .font(.system(size: 13, weight: .semibold))
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .foregroundStyle(isSelected ? AppColors.bgPrimary : AppColors.textPrimary)
                                    .background {
                                        if isSelected {
                                            RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous)
                                                .fill(AppColors.accentPrimary)
                                                .matchedGeometryEffect(id: "categoryPill", in: categoryNamespace)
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

                    formSection(title: "Pengulangan") {
                        HStack(spacing: 6) {
                            ForEach(RepeatRule.allCases) { rule in
                                let isSelected = repeatRule == rule
                                Button {
                                    withAnimation(KalaAnimation.snappy) {
                                        repeatRule = rule
                                    }
                                    HapticService.selection()
                                } label: {
                                    Text(rule.rawValue)
                                        .font(.system(size: 13, weight: .semibold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .foregroundStyle(isSelected ? AppColors.bgPrimary : AppColors.textPrimary)
                                        .background {
                                            if isSelected {
                                                RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous)
                                                    .fill(AppColors.accentPrimary)
                                                    .matchedGeometryEffect(id: "repeatPill", in: repeatNamespace)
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

                    formSection(title: "Pengingat Notifikasi") {
                        VStack(spacing: 8) {
                            ForEach(ReminderOffsetPreset.allCases) { preset in
                                let isSelected = selectedOffsets.contains(preset.rawValue)
                                Button {
                                    withAnimation(KalaAnimation.snappy) {
                                        if isSelected {
                                            selectedOffsets.remove(preset.rawValue)
                                        } else {
                                            selectedOffsets.insert(preset.rawValue)
                                        }
                                    }
                                    HapticService.selection()
                                } label: {
                                    HStack {
                                        Image(systemName: isSelected ? "bell.fill" : "bell")
                                            .font(.system(size: 13))
                                            .foregroundStyle(isSelected ? AppColors.accentPrimary : AppColors.textMuted)
                                        Text(preset.label)
                                            .font(AppTypography.body)
                                            .foregroundStyle(AppColors.textPrimary)
                                        Spacer()
                                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                            .foregroundStyle(isSelected ? AppColors.accentPrimary : AppColors.textMuted)
                                            .symbolEffect(.bounce, value: isSelected)
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 11)
                                    .background(AppColors.bgSecondary)
                                    .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous)
                                            .stroke(isSelected ? AppColors.accentPrimary : AppColors.borderSubtle, lineWidth: 1)
                                    )
                                }
                                .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.98))
                            }
                        }
                    }

                    formSection(title: "Catatan (Opsional)") {
                        TextField("Detail tambahan...", text: $notes, axis: .vertical)
                            .lineLimit(2...4)
                            .font(AppTypography.body)
                            .padding(13)
                            .background(AppColors.bgSecondary)
                            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous)
                                    .stroke(AppColors.borderSubtle, lineWidth: 1)
                            )
                    }

                    Button {
                        onSave(
                            title,
                            scheduledDate,
                            category,
                            repeatRule,
                            notes,
                            Array(selectedOffsets).sorted(by: >)
                        )
                        dismiss()
                    } label: {
                        Text(existingItem == nil ? "Simpan Jadwal" : "Perbarui Jadwal")
                    }
                    .buttonStyle(KalaPrimaryButtonStyle(isDisabled: !canSave))
                    .disabled(!canSave)
                    .padding(.top, 4)

                    if let onDelete, existingItem != nil {
                        Button(role: .destructive) {
                            onDelete()
                            dismiss()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "trash")
                                    .font(.system(size: 14, weight: .semibold))
                                Text("Hapus Jadwal")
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
            .navigationTitle(existingItem == nil ? "Jadwal Baru" : "Edit Jadwal")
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

    private func formSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .kalaSectionHeader()
            content()
        }
    }
}

#Preview {
    AddScheduleSheet { _, _, _, _, _, _ in }
}
