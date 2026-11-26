import SwiftData
import SwiftUI

struct ScheduleCardView: View {
    let item: ScheduleItem
    let smartContextNote: String?
    var showDate: Bool = false
    var isOverdue: Bool = false
    let onTapCard: () -> Void
    let onStartFocus: () -> Void
    let onToggleComplete: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(item.isCompleted ? AppColors.borderSubtle : item.category.indicatorColor)
                .frame(width: 3)
                .padding(.vertical, 2)
                .animation(KalaAnimation.smooth, value: item.isCompleted)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(
                        showDate
                            ? KalaDateFormatters.friendlyReminderString(for: item.scheduledDate)
                            : KalaDateFormatters.shortTime.string(from: item.scheduledDate)
                    )
                    .font(AppTypography.timeDisplay)
                    .foregroundStyle(
                        item.isCompleted
                            ? AppColors.textMuted
                            : (isOverdue ? AppColors.accentYouTube : AppColors.textPrimary)
                    )

                    HStack(spacing: 4) {
                        Image(systemName: item.category.systemImage)
                            .font(.system(size: 9, weight: .semibold))
                        Text(item.category.rawValue)
                            .font(AppTypography.caption)
                    }
                    .foregroundStyle(item.isCompleted ? AppColors.textMuted : AppColors.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(AppColors.accentSoftGray)
                    .clipShape(Capsule())

                    if item.repeatRule != .none {
                        HStack(spacing: 3) {
                            Image(systemName: "repeat")
                                .font(.system(size: 10, weight: .semibold))
                            Text(item.repeatRule.rawValue)
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundStyle(AppColors.textSecondary)
                    }

                    if !item.reminderOffsets.isEmpty && !item.isCompleted {
                        Image(systemName: "bell.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(AppColors.textSecondary)
                    }
                }

                Text(item.title)
                    .font(AppTypography.cardTitle)
                    .foregroundStyle(item.isCompleted ? AppColors.textMuted : AppColors.textPrimary)
                    .strikethrough(item.isCompleted, color: AppColors.textMuted)
                    .fixedSize(horizontal: false, vertical: true)

                if !item.notes.isEmpty {
                    Text(item.notes)
                        .font(AppTypography.body)
                        .foregroundStyle(item.isCompleted ? AppColors.textMuted : AppColors.textBody)
                        .lineLimit(2)
                        .lineSpacing(2)
                }

                if let smartContextNote, !smartContextNote.isEmpty, !item.isCompleted {
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(AppColors.textSecondary)
                            .padding(.top, 2)

                        Text("Feedback terakhir: \(smartContextNote)")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                            .lineLimit(2)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppColors.bgSecondary)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(AppColors.borderSubtle, lineWidth: 0.75)
                    )
                    .padding(.top, 2)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                HapticService.selection()
                onTapCard()
            }

            Spacer(minLength: 6)

            VStack(spacing: 10) {
                Button {
                    withAnimation(KalaAnimation.bouncy) {
                        onToggleComplete()
                    }
                } label: {
                    KalaCompletionRingView(isCompleted: item.isCompleted)
                        .contentShape(Rectangle())
                        .padding(4)
                }
                .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.88))
                .accessibilityLabel(item.isCompleted ? "Tandai belum selesai" : "Tandai selesai")

                if !item.isCompleted {
                    Button {
                        HapticService.selection()
                        onStartFocus()
                    } label: {
                        Image(systemName: "timer")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(AppColors.textSecondary)
                            .frame(width: 28, height: 28)
                            .background(AppColors.accentSoftGray)
                            .clipShape(Circle())
                    }
                    .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.88))
                    .accessibilityLabel("Mulai timer fokus")
                }
            }
        }
        .kalaCard()
        .opacity(item.isCompleted ? 0.82 : 1.0)
        .animation(KalaAnimation.smooth, value: item.isCompleted)
    }
}

#Preview {
    let sample = ScheduleItem(
        title: "Render & Upload Video Shorts",
        scheduledDate: .now,
        category: .youtube,
        repeatRule: .daily,
        notes: "Pastikan audio voiceover sudah dicek",
        reminderOffsets: [30, 0]
    )

    ScheduleCardView(
        item: sample,
        smartContextNote: "Siapkan thumbnail lebih awal biar tidak mepet.",
        onTapCard: {},
        onStartFocus: {},
        onToggleComplete: {}
    )
    .padding(20)
    .background(AppColors.bgSecondary)
}
