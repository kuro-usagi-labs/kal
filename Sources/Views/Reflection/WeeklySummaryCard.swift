import SwiftUI

struct WeeklySummaryCard: View {
    let metrics: WeeklyReflectionMetrics

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 6) {
                Image(systemName: "chart.bar.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(AppColors.textSecondary)
                Text("Ringkasan 7 Hari Terakhir")
                    .kalaSectionHeader()
            }

            HStack(spacing: 0) {
                metricColumn(
                    icon: "checkmark.circle.fill",
                    value: "\(metrics.totalCompleted)",
                    label: "Selesai",
                    valueColor: AppColors.textPrimary
                )

                Divider()
                    .frame(height: 44)
                    .overlay(AppColors.borderSubtle)

                metricColumn(
                    icon: "sparkles",
                    value: "\(metrics.smoothPercentage)%",
                    label: "Lancar",
                    valueColor: AppColors.accentSuccess
                )

                Divider()
                    .frame(height: 44)
                    .overlay(AppColors.borderSubtle)

                metricColumn(
                    icon: "play.rectangle.fill",
                    value: "\(metrics.onTimeYouTubeUploads)",
                    label: "Upload Tepat",
                    valueColor: AppColors.accentYouTube
                )
            }
        }
        .kalaCard()
    }

    private func metricColumn(icon: String, value: String, label: String, valueColor: Color) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(valueColor.opacity(0.85))

            Text(value)
                .font(AppTypography.metricValue)
                .foregroundStyle(valueColor)
                .contentTransition(.numericText())

            Text(label)
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .animation(KalaAnimation.smooth, value: value)
    }
}

#Preview {
    WeeklySummaryCard(
        metrics: WeeklyReflectionMetrics(
            totalCompleted: 18,
            smoothCount: 14,
            smoothPercentage: 78,
            onTimeYouTubeUploads: 4
        )
    )
    .padding(20)
    .background(AppColors.bgSecondary)
}
