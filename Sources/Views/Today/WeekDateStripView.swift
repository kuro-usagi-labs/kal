import SwiftUI

struct WeekDateStripView: View {
    @Binding var selectedDate: Date
    let scheduledDates: Set<Date>

    @Namespace private var dayNamespace
    @State private var weekOffset: Int = 0

    private let calendar = Calendar.current

    private var weekDays: [Date] {
        let today = calendar.startOfDay(for: .now)
        let weekday = calendar.component(.weekday, from: today)
        // Mulai dari Senin (weekday 2 di kalender Gregorian)
        let daysFromMonday = (weekday + 5) % 7
        guard let currentMonday = calendar.date(byAdding: .day, value: -daysFromMonday, to: today),
              let shiftedMonday = calendar.date(byAdding: .day, value: weekOffset * 7, to: currentMonday) else {
            return []
        }
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: shiftedMonday) }
    }

    private var isSelectedToday: Bool {
        calendar.isDateInToday(selectedDate)
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Button {
                    withAnimation(KalaAnimation.snappy) { weekOffset -= 1 }
                    HapticService.selection()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(AppColors.textSecondary)
                        .frame(width: 28, height: 28)
                        .background(AppColors.accentSoftGray)
                        .clipShape(Circle())
                }
                .buttonStyle(KalaTactileButtonStyle())

                Spacer()

                if !isSelectedToday || weekOffset != 0 {
                    Button {
                        withAnimation(KalaAnimation.snappy) {
                            weekOffset = 0
                            selectedDate = calendar.startOfDay(for: .now)
                        }
                        HapticService.selection()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.uturn.left")
                                .font(.system(size: 10, weight: .bold))
                            Text("Kembali ke Hari Ini")
                                .font(.system(size: 11, weight: .semibold))
                        }
                        .foregroundStyle(AppColors.accentPrimary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(AppColors.accentSoftGray)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(KalaTactileButtonStyle())
                    .transition(.scale.combined(with: .opacity))
                } else {
                    Text(monthYearTitle)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(AppColors.textSecondary)
                }

                Spacer()

                Button {
                    withAnimation(KalaAnimation.snappy) { weekOffset += 1 }
                    HapticService.selection()
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(AppColors.textSecondary)
                        .frame(width: 28, height: 28)
                        .background(AppColors.accentSoftGray)
                        .clipShape(Circle())
                }
                .buttonStyle(KalaTactileButtonStyle())
            }

            HStack(spacing: 4) {
                ForEach(weekDays, id: \.self) { day in
                    let isSelected = calendar.isDate(day, inSameDayAs: selectedDate)
                    let isToday = calendar.isDateInToday(day)
                    let hasTask = scheduledDates.contains(calendar.startOfDay(for: day))

                    Button {
                        withAnimation(KalaAnimation.snappy) {
                            selectedDate = day
                        }
                        HapticService.selection()
                    } label: {
                        VStack(spacing: 5) {
                            Text(shortWeekday(day))
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(isSelected ? AppColors.bgPrimary.opacity(0.8) : AppColors.textSecondary)

                            Text("\(calendar.component(.day, from: day))")
                                .font(.system(size: 15, weight: .bold).monospacedDigit())
                                .foregroundStyle(
                                    isSelected
                                        ? AppColors.bgPrimary
                                        : (isToday ? AppColors.accentYouTube : AppColors.textPrimary)
                                )

                            Circle()
                                .fill(
                                    hasTask
                                        ? (isSelected ? AppColors.bgPrimary : AppColors.accentPrimary)
                                        : Color.clear
                                )
                                .frame(width: 4, height: 4)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(AppColors.accentPrimary)
                                    .matchedGeometryEffect(id: "selectedDay", in: dayNamespace)
                            }
                        }
                    }
                    .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.94))
                }
            }
        }
        .kalaCard(padding: 12)
    }

    private var monthYearTitle: String {
        let formatter = DateFormatter()
        formatter.locale = KalaDateFormatters.indonesianLocale
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: weekDays.first ?? .now).capitalized
    }

    private func shortWeekday(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = KalaDateFormatters.indonesianLocale
        formatter.dateFormat = "EEE"
        return String(formatter.string(from: date).prefix(3)).uppercased()
    }
}

#Preview {
    WeekDateStripView(
        selectedDate: .constant(.now),
        scheduledDates: [Calendar.current.startOfDay(for: .now)]
    )
    .padding(20)
    .background(AppColors.bgSecondary)
}
