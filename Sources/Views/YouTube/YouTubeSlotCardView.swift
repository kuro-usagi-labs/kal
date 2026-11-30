import SwiftUI
import UIKit

struct YouTubeSlotCardView: View {
    let slot: YouTubeSlot
    let channelName: String
    let onTapCard: () -> Void
    let onStartFocus: () -> Void
    let onToggleChecklistItem: (UUID) -> Void
    let onMarkPublished: () -> Void
    let onReopen: () -> Void

    @State private var copiedLabel: String?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let now = context.date
            let isCritical = slot.isInCriticalWindow(referenceDate: now)
            let isOverdue = !slot.isPublished && slot.publishDate <= now

            VStack(alignment: .leading, spacing: 14) {
                // Header
                HStack(spacing: 8) {
                    HStack(spacing: 4) {
                        Image(systemName: slot.format == .shorts ? "bolt.fill" : "film.fill")
                            .font(.system(size: 9, weight: .bold))
                        Text(slot.format.badgeText)
                            .font(.system(size: 11, weight: .bold))
                            .tracking(0.6)
                    }
                    .foregroundStyle(AppColors.accentYouTube)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppColors.accentYouTube.opacity(0.1))
                    .clipShape(Capsule())

                    Text(slot.status.rawValue)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(slot.status.tintColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(slot.status.tintColor.opacity(0.12))
                        .clipShape(Capsule())
                        .animation(KalaAnimation.snappy, value: slot.statusRaw)

                    Spacer(minLength: 6)

                    if slot.isPublished {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(AppColors.accentSuccess)
                            Text(KalaDateFormatters.dateTimeShort.string(from: slot.publishedAt ?? slot.publishDate))
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textSecondary)
                        }
                    } else {
                        HStack(spacing: 4) {
                            Image(systemName: isCritical || isOverdue ? "exclamationmark.triangle.fill" : "clock.fill")
                                .font(.system(size: 11))
                                .symbolEffect(.pulse, isActive: isCritical)
                            Text(KalaDateFormatters.countdownText(until: slot.publishDate, now: now))
                                .font(.system(size: 12, weight: isCritical ? .semibold : .medium).monospacedDigit())
                                .contentTransition(.numericText())
                        }
                        .foregroundStyle(isCritical || isOverdue ? AppColors.accentYouTube : AppColors.textSecondary)
                    }
                }
                HStack(alignment: .top, spacing: 8) {
                    Button(action: onTapCard) {
                        HStack(alignment: .top, spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(channelName)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(AppColors.textSecondary)
                                Text(slot.videoTitle)
                                    .font(AppTypography.youtubeCardTitle)
                                    .foregroundStyle(AppColors.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Label(
                                    "Target tayang \(KalaDateFormatters.dateTimeShort.string(from: slot.publishDate))",
                                    systemImage: "calendar.badge.clock"
                                )
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textSecondary)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(AppColors.textSecondary)
                                .accessibilityHidden(true)
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Edit jadwal upload")

                    if !slot.isPublished {
                        Button {
                            HapticService.selection()
                            onStartFocus()
                        } label: {
                            Image(systemName: "timer")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(AppColors.textSecondary)
                                .frame(width: 44, height: 44)
                                .background(AppColors.accentSoftGray)
                                .clipShape(Circle())
                        }
                        .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.88))
                        .accessibilityLabel("Mulai fokus produksi video")
                    }
                }

                // One-Tap Copy Metadata Chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        copyChip(label: "Judul", value: slot.videoTitle)
                        if !slot.hookText.isEmpty { copyChip(label: "Hook", value: slot.hookText) }
                        if !slot.descriptionText.isEmpty { copyChip(label: "Deskripsi", value: slot.descriptionText) }
                        if !slot.tagsText.isEmpty { copyChip(label: "Tag", value: slot.tagsText) }
                    }
                }

                // Progress Bar
                VStack(alignment: .leading, spacing: 6) {
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(AppColors.accentSoftGray).frame(height: 5)
                            Capsule()
                                .fill(slot.isChecklistComplete ? AppColors.accentSuccess : AppColors.accentPrimary)
                                .frame(width: max(0, proxy.size.width * slot.checklistProgress), height: 5)
                                .animation(KalaAnimation.smooth, value: slot.checklistProgress)
                        }
                    }
                    .frame(height: 5)

                    HStack(spacing: 5) {
                        if slot.isChecklistComplete {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(AppColors.accentSuccess)
                        }
                        Text(slot.checklist.isEmpty
                            ? "Tanpa checklist persiapan"
                            : "\(slot.completedChecklistCount)/\(slot.checklist.count) persiapan selesai")
                            .font(AppTypography.caption)
                            .contentTransition(.numericText())
                            .foregroundStyle(slot.isChecklistComplete ? AppColors.accentSuccess : AppColors.textSecondary)
                    }
                }

                // Inline Mini-Checklist
                if !slot.checklist.isEmpty && !slot.isPublished {
                    VStack(alignment: .leading, spacing: 9) {
                        ForEach(slot.checklist) { item in
                            Button {
                                withAnimation(KalaAnimation.bouncy) { onToggleChecklistItem(item.id) }
                            } label: {
                                HStack(spacing: 10) {
                                    KalaCompletionRingView(isCompleted: item.isDone, size: 20)
                                    Text(item.title)
                                        .font(AppTypography.body)
                                        .foregroundStyle(item.isDone ? AppColors.textMuted : AppColors.textPrimary)
                                        .strikethrough(item.isDone, color: AppColors.textMuted)
                                        .multilineTextAlignment(.leading)
                                    Spacer()
                                }
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.98))
                        }
                    }
                    .padding(.top, 2)
                }

                if !slot.notes.isEmpty {
                    Text(slot.notes).font(AppTypography.caption).foregroundStyle(AppColors.textSecondary).lineLimit(2)
                }

                // Action Button
                if slot.isPublished {
                    Button(action: onReopen) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.uturn.backward")
                                .font(.system(size: 12, weight: .semibold))
                            Text("Kembalikan ke Antrean")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundStyle(AppColors.textSecondary)
                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                        .background(AppColors.accentSoftGray)
                        .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                    }
                    .buttonStyle(KalaTactileButtonStyle())
                } else {
                    Button(action: onMarkPublished) {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 14))
                                .symbolEffect(.bounce, value: slot.isChecklistComplete)
                            Text("Tandai Sudah Tayang").font(.system(size: 14, weight: .semibold))
                        }
                        .foregroundStyle(slot.isChecklistComplete ? AppColors.bgPrimary : AppColors.textPrimary)
                        .frame(maxWidth: .infinity).padding(.vertical, 11)
                        .background(slot.isChecklistComplete ? AppColors.accentPrimary : AppColors.accentSoftGray)
                        .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                        .animation(KalaAnimation.smooth, value: slot.isChecklistComplete)
                    }
                    .buttonStyle(KalaTactileButtonStyle())
                }
            }
            .kalaCard()
        }
    }

    private func copyChip(label: String, value: String) -> some View {
        let isCopied = copiedLabel == label
        return Button {
            UIPasteboard.general.string = value
            HapticService.success()
            withAnimation(KalaAnimation.snappy) { copiedLabel = label }
            Task {
                try? await Task.sleep(for: .seconds(1.5))
                withAnimation(KalaAnimation.snappy) {
                    if copiedLabel == label { copiedLabel = nil }
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                    .font(.system(size: 10, weight: .semibold))
                Text(isCopied ? "Tersalin" : "Salin \(label)")
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundStyle(isCopied ? AppColors.accentSuccess : AppColors.textSecondary)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(isCopied ? AppColors.accentSuccess.opacity(0.12) : AppColors.bgSecondary)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(isCopied ? AppColors.accentSuccess.opacity(0.4) : AppColors.borderSubtle, lineWidth: 1))
        }
        .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.94))
    }
}

#Preview {
    let slot = YouTubeSlot(
        videoTitle: "Drama Roblox Episode 12: Rahasia Kota Tua",
        format: .shorts,
        publishDate: Date.now.addingTimeInterval(5400),
        notes: "Gunakan hook 3 detik pertama",
        hookText: "Jangan pernah buka pintu merah di menit ke-3!",
        tagsText: "#roblox #shorts #drama"
    )

    YouTubeSlotCardView(
        slot: slot,
        channelName: "Kala",
        onTapCard: {},
        onStartFocus: {},
        onToggleChecklistItem: { _ in },
        onMarkPublished: {},
        onReopen: {}
    )
    .padding(20)
    .background(AppColors.bgSecondary)
}
