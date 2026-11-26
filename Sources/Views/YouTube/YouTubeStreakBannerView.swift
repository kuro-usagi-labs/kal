import SwiftUI

struct YouTubeStreakBannerView: View {
    let publishedThisWeek: Int
    let weeklyTarget: Int
    let streakDays: Int
    let lastSevenDayFlags: [Bool]
    let onTapCelebrate: () -> Void

    private var progress: Double {
        guard weeklyTarget > 0 else { return 0 }
        return min(1.0, Double(publishedThisWeek) / Double(weeklyTarget))
    }

    private var targetMet: Bool {
        publishedThisWeek >= weeklyTarget && weeklyTarget > 0
    }

    private var reachedSevenDayStreak: Bool {
        streakDays >= 7
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: reachedSevenDayStreak ? "crown.fill" : (targetMet ? "checkmark.seal.fill" : "flame.fill"))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(reachedSevenDayStreak ? AppColors.accentWarning : (targetMet ? AppColors.accentSuccess : AppColors.accentYouTube))
                    .symbolEffect(.bounce, value: streakDays)

                Text("Konsistensi 7 Hari")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)

                Spacer()

                Button {
                    HapticService.selection()
                    onTapCelebrate()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: reachedSevenDayStreak ? "party.popper.fill" : "bolt.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text("\(streakDays) hari")
                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                            .contentTransition(.numericText())
                    }
                    .foregroundStyle(reachedSevenDayStreak ? AppColors.accentSuccess : (streakDays > 0 ? AppColors.accentWarning : AppColors.textSecondary))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(
                        reachedSevenDayStreak
                            ? AppColors.accentSuccess.opacity(0.14)
                            : (streakDays > 0 ? AppColors.accentWarning.opacity(0.14) : AppColors.accentSoftGray)
                    )
                    .clipShape(Capsule())
                }
                .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.94))
                .accessibilityLabel("Lihat status perayaan streak")
            }

            // 7-Day Visual Dots
            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { index in
                    let isDone = index < lastSevenDayFlags.count && lastSevenDayFlags[index]
                    VStack(spacing: 4) {
                        ZStack {
                            Circle()
                                .fill(isDone ? AppColors.accentSuccess : AppColors.accentSoftGray)
                                .frame(width: 26, height: 26)
                            if isDone {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(AppColors.bgPrimary)
                            } else {
                                Text("H\(index + 1)")
                                    .font(.system(size: 9, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(AppColors.textMuted)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            // Weekly Target Bar
            VStack(alignment: .leading, spacing: 5) {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(AppColors.accentSoftGray).frame(height: 5)
                        Capsule()
                            .fill(targetMet ? AppColors.accentSuccess : AppColors.accentYouTube)
                            .frame(width: max(0, proxy.size.width * progress), height: 5)
                            .animation(KalaAnimation.smooth, value: progress)
                    }
                }
                .frame(height: 5)

                HStack {
                    Text("\(publishedThisWeek) dari \(weeklyTarget) video tayang minggu ini")
                        .font(AppTypography.caption)
                        .contentTransition(.numericText())
                        .foregroundStyle(targetMet ? AppColors.accentSuccess : AppColors.textSecondary)
                    Spacer()
                    if reachedSevenDayStreak {
                        Text("Ketuk badge untuk rayakan")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(AppColors.accentSuccess)
                    }
                }
            }
        }
        .kalaCard(padding: 14)
    }
}

#Preview {
    YouTubeStreakBannerView(
        publishedThisWeek: 5,
        weeklyTarget: 7,
        streakDays: 7,
        lastSevenDayFlags: [true, true, true, true, true, true, true],
        onTapCelebrate: {}
    )
    .padding(20)
    .background(AppColors.bgSecondary)
}
