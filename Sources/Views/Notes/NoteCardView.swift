import SwiftUI

struct NoteCardView: View {
    let note: ReminderNote
    let onTogglePin: () -> Void
    let onTapAlarm: () -> Void

    private var hasReminder: Bool {
        note.reminderDate != nil && !note.isReminderDone
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    if !note.title.isEmpty {
                        Text(note.title)
                            .font(AppTypography.cardTitle)
                            .foregroundStyle(AppColors.textPrimary)
                    }

                    Text(note.content)
                        .font(AppTypography.body)
                        .foregroundStyle(note.title.isEmpty ? AppColors.textPrimary : AppColors.textBody)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                HStack(spacing: 6) {
                    Button {
                        withAnimation(KalaAnimation.bouncy) {
                            onTogglePin()
                        }
                    } label: {
                        Image(systemName: note.isPinned ? "pin.fill" : "pin")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(note.isPinned ? AppColors.accentPrimary : AppColors.textMuted)
                            .frame(width: 32, height: 32)
                            .background(note.isPinned ? AppColors.accentSoftGray : Color.clear)
                            .clipShape(Circle())
                            .symbolEffect(.bounce, value: note.isPinned)
                    }
                    .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.88))
                    .accessibilityLabel(note.isPinned ? "Lepas pin catatan" : "Pin catatan")

                    Button {
                        HapticService.selection()
                        onTapAlarm()
                    } label: {
                        Image(systemName: hasReminder ? "bell.fill" : "bell")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(hasReminder ? AppColors.accentPrimary : AppColors.textMuted)
                            .frame(width: 32, height: 32)
                            .background(hasReminder ? AppColors.accentSoftGray : Color.clear)
                            .clipShape(Circle())
                            .symbolEffect(.bounce, value: hasReminder)
                    }
                    .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.88))
                    .accessibilityLabel("Atur pengingat catatan")
                }
            }

            if let reminderDate = note.reminderDate, !note.isReminderDone {
                HStack(spacing: 5) {
                    Image(systemName: "bell.badge.fill")
                        .font(.system(size: 11))
                    Text(KalaDateFormatters.friendlyReminderString(for: reminderDate))
                        .font(AppTypography.caption)
                }
                .foregroundStyle(reminderDate < .now ? AppColors.accentYouTube : AppColors.textPrimary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(AppColors.bgSecondary)
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .stroke(AppColors.borderSubtle, lineWidth: 1)
                )
            }
        }
        .kalaCard()
    }
}

#Preview {
    let note = ReminderNote(
        title: "Checklist Audio",
        content: "Cek level volume voiceover sebelum ekspor final agar konsisten.",
        isPinned: true,
        reminderDate: Date.now.addingTimeInterval(3600)
    )

    NoteCardView(note: note, onTogglePin: {}, onTapAlarm: {})
        .padding(20)
        .background(AppColors.bgSecondary)
}
