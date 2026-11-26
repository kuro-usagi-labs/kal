import SwiftUI

struct FeedbackSheetView: View {
    let headerTitle: String
    let activityTitle: String
    let initialRating: FeedbackRating
    let initialNote: String
    let showSkipButton: Bool
    let allowEditingTitle: Bool
    let onSave: (String, FeedbackRating, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @Namespace private var ratingNamespace
    @State private var editableTitle: String
    @State private var selectedRating: FeedbackRating
    @State private var noteText: String

    init(
        headerTitle: String = "Aktivitas Selesai",
        activityTitle: String,
        initialRating: FeedbackRating = .smooth,
        initialNote: String = "",
        showSkipButton: Bool = true,
        allowEditingTitle: Bool = false,
        onSave: @escaping (String, FeedbackRating, String) -> Void
    ) {
        self.headerTitle = headerTitle
        self.activityTitle = activityTitle
        self.initialRating = initialRating
        self.initialNote = initialNote
        self.showSkipButton = showSkipButton
        self.allowEditingTitle = allowEditingTitle
        self.onSave = onSave
        _editableTitle = State(initialValue: activityTitle)
        _selectedRating = State(initialValue: initialRating)
        _noteText = State(initialValue: initialNote)
    }

    private var canSave: Bool {
        !editableTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Image(systemName: selectedRating.systemImage)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(selectedRating.accentColor)
                        .contentTransition(.symbolEffect(.replace))

                    Text(headerTitle)
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(AppColors.textPrimary)
                }

                if allowEditingTitle {
                    TextField("Nama aktivitas yang dievaluasi...", text: $editableTitle)
                        .font(AppTypography.body)
                        .foregroundStyle(AppColors.textPrimary)
                        .padding(11)
                        .background(AppColors.bgSecondary)
                        .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous)
                                .stroke(AppColors.borderSubtle, lineWidth: 1)
                        )
                } else {
                    Text(activityTitle)
                        .font(AppTypography.body)
                        .foregroundStyle(AppColors.textSecondary)
                        .lineLimit(2)
                }
            }
            .padding(.top, 6)

            HStack(spacing: 6) {
                ForEach(FeedbackRating.allCases) { rating in
                    let isSelected = selectedRating == rating
                    Button {
                        withAnimation(KalaAnimation.snappy) {
                            selectedRating = rating
                        }
                        HapticService.selection()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: rating.systemImage)
                                .font(.system(size: 13, weight: .semibold))
                                .symbolEffect(.bounce, value: isSelected)
                            Text(rating.rawValue)
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .foregroundStyle(isSelected ? AppColors.bgPrimary : AppColors.textPrimary)
                        .background {
                            if isSelected {
                                RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous)
                                    .fill(rating.accentColor)
                                    .matchedGeometryEffect(id: "ratingPill", in: ratingNamespace)
                            }
                        }
                    }
                    .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.96))
                }
            }
            .padding(4)
            .background(AppColors.accentSoftGray)
            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius + 3, style: .continuous))

            TextField(
                "Ada kendala atau catatan buat nanti?",
                text: $noteText,
                axis: .vertical
            )
            .lineLimit(3...4)
            .font(AppTypography.body)
            .foregroundStyle(AppColors.textPrimary)
            .padding(12)
            .background(AppColors.bgSecondary)
            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous)
                    .stroke(AppColors.borderSubtle, lineWidth: 1)
            )

            HStack(spacing: 12) {
                if showSkipButton {
                    Button {
                        HapticService.selection()
                        dismiss()
                    } label: {
                        Text("Lewati")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(AppColors.textSecondary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(KalaTactileButtonStyle())
                }

                Button {
                    onSave(editableTitle, selectedRating, noteText)
                    dismiss()
                } label: {
                    Text(showSkipButton ? "Simpan Feedback" : "Simpan Refleksi")
                }
                .buttonStyle(KalaPrimaryButtonStyle(isDisabled: !canSave))
                .disabled(!canSave)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, AppSpacing.pageHorizontal)
        .padding(.top, 18)
        .padding(.bottom, 16)
        .background(AppColors.bgPrimary)
        .presentationDetents([allowEditingTitle ? .medium : .fraction(0.46), .medium])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(24)
    }
}

#Preview {
    Color.clear
        .sheet(isPresented: .constant(true)) {
            FeedbackSheetView(
                activityTitle: "Edit & Render YouTube Shorts",
                onSave: { _, _, _ in }
            )
        }
}
