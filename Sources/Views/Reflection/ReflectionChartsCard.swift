import Charts
import SwiftUI

struct DailyActivityPoint: Identifiable {
    let id: Date
    let date: Date
    let label: String
    let count: Int
}

struct RatingBreakdownPoint: Identifiable {
    let id: FeedbackRating
    let rating: FeedbackRating
    let count: Int
}

struct ReflectionChartsCard: View {
    @Binding var selectedRange: ReflectionTimeRange
    let dailyPoints: [DailyActivityPoint]
    let ratingBreakdown: [RatingBreakdownPoint]
    let activeStreakDays: Int

    @Namespace private var rangeNamespace

    private var totalInPeriod: Int {
        dailyPoints.reduce(0) { $0 + $1.count }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Tren Konsistensi")
                        .kalaSectionHeader()
                    HStack(spacing: 5) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(activeStreakDays > 0 ? AppColors.accentWarning : AppColors.textMuted)
                        Text("Streak \(activeStreakDays) hari beruntun")
                            .font(.system(size: 13, weight: .semibold).monospacedDigit())
                            .contentTransition(.numericText())
                            .foregroundStyle(AppColors.textPrimary)
                    }
                }

                Spacer()

                HStack(spacing: 2) {
                    ForEach(ReflectionTimeRange.allCases) { range in
                        let isSelected = selectedRange == range
                        Button {
                            withAnimation(KalaAnimation.snappy) {
                                selectedRange = range
                            }
                            HapticService.selection()
                        } label: {
                            Text(range.label)
                                .font(.system(size: 11, weight: .semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .foregroundStyle(isSelected ? AppColors.bgPrimary : AppColors.textSecondary)
                                .background {
                                    if isSelected {
                                        Capsule()
                                            .fill(AppColors.accentPrimary)
                                            .matchedGeometryEffect(id: "chartRange", in: rangeNamespace)
                                    }
                                }
                        }
                        .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.95))
                    }
                }
                .padding(3)
                .background(AppColors.accentSoftGray)
                .clipShape(Capsule())
            }

            if totalInPeriod == 0 {
                HStack(spacing: 8) {
                    Image(systemName: "chart.bar")
                        .foregroundStyle(AppColors.textMuted)
                    Text("Selesaikan jadwal atau isi refleksi untuk melihat grafik tren harian.")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColors.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 16)
            } else {
                Chart(dailyPoints) { point in
                    BarMark(
                        x: .value("Tanggal", point.date, unit: .day),
                        y: .value("Selesai", point.count)
                    )
                    .foregroundStyle(AppColors.accentPrimary.gradient)
                    .cornerRadius(4)
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: selectedRange == .sevenDays ? 7 : 6)) { value in
                        AxisValueLabel {
                            if let date = value.as(Date.self) {
                                Text(axisDateLabel(date))
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(AppColors.textSecondary)
                            }
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                            .foregroundStyle(AppColors.borderSubtle)
                        AxisValueLabel()
                            .font(.system(size: 10))
                            .foregroundStyle(AppColors.textMuted)
                    }
                }
                .frame(height: 145)
                .animation(KalaAnimation.smooth, value: selectedRange)

                // Status Breakdown Pills
                HStack(spacing: 8) {
                    ForEach(ratingBreakdown) { item in
                        HStack(spacing: 5) {
                            Circle()
                                .fill(item.rating.accentColor)
                                .frame(width: 7, height: 7)
                            Text(item.rating.rawValue)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(AppColors.textSecondary)
                            Text("\(item.count)")
                                .font(.system(size: 11, weight: .bold).monospacedDigit())
                                .contentTransition(.numericText())
                                .foregroundStyle(AppColors.textPrimary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(AppColors.bgSecondary)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }
        }
        .kalaCard()
    }

    private func axisDateLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = KalaDateFormatters.indonesianLocale
        formatter.dateFormat = selectedRange == .sevenDays ? "EEE" : "d/M"
        return String(formatter.string(from: date).prefix(3))
    }
}

#Preview {
    let today = Calendar.current.startOfDay(for: .now)
    let pts = (0..<7).compactMap { offset -> DailyActivityPoint? in
        guard let d = Calendar.current.date(byAdding: .day, value: -offset, to: today) else { return nil }
        return DailyActivityPoint(id: d, date: d, label: "", count: (offset % 4) + 1)
    }.reversed()

    ReflectionChartsCard(
        selectedRange: .constant(.sevenDays),
        dailyPoints: Array(pts),
        ratingBreakdown: [
            RatingBreakdownPoint(id: .smooth, rating: .smooth, count: 9),
            RatingBreakdownPoint(id: .okay, rating: .okay, count: 3),
            RatingBreakdownPoint(id: .struggled, rating: .struggled, count: 1)
        ],
        activeStreakDays: 5
    )
    .padding(20)
    .background(AppColors.bgSecondary)
}
