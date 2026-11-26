import SwiftUI

enum KalaAnimation {
    static let snappy = Animation.spring(response: 0.28, dampingFraction: 0.72)
    static let smooth = Animation.spring(response: 0.36, dampingFraction: 0.82)
    static let bouncy = Animation.spring(response: 0.32, dampingFraction: 0.62)
}

struct KalaCardModifier: ViewModifier {
    var padding: CGFloat = AppSpacing.cardPadding

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(AppColors.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.cardCornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: AppSpacing.cardCornerRadius, style: .continuous)
                    .stroke(AppColors.borderSubtle, lineWidth: 1)
            )
    }
}

struct KalaPrimaryButtonStyle: ButtonStyle {
    var isDisabled: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(AppColors.bgPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(isDisabled ? AppColors.textMuted : AppColors.accentPrimary)
            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
            .scaleEffect(configuration.isPressed && !isDisabled ? 0.97 : 1.0)
            .opacity(configuration.isPressed && !isDisabled ? 0.9 : 1.0)
            .animation(KalaAnimation.snappy, value: configuration.isPressed)
    }
}

struct KalaTactileButtonStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.95

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1.0)
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .animation(KalaAnimation.snappy, value: configuration.isPressed)
    }
}

struct KalaFABButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.88 : 1.0)
            .shadow(
                color: Color.black.opacity(configuration.isPressed ? 0.04 : 0.10),
                radius: configuration.isPressed ? 6 : 12,
                x: 0,
                y: configuration.isPressed ? 2 : 5
            )
            .animation(KalaAnimation.bouncy, value: configuration.isPressed)
    }
}

struct KalaCompletionRingView: View {
    let isCompleted: Bool
    var size: CGFloat = 26

    @State private var pulseScale: CGFloat = 1.0
    @State private var pulseOpacity: Double = 0.0

    var body: some View {
        ZStack {
            Circle()
                .stroke(AppColors.accentSuccess, lineWidth: 2)
                .frame(width: size, height: size)
                .scaleEffect(pulseScale)
                .opacity(pulseOpacity)

            Circle()
                .stroke(
                    isCompleted ? AppColors.accentSuccess : AppColors.borderSubtle,
                    lineWidth: 2
                )
                .frame(width: size, height: size)

            Circle()
                .fill(AppColors.accentSuccess)
                .frame(width: size, height: size)
                .scaleEffect(isCompleted ? 1.0 : 0.01)
                .opacity(isCompleted ? 1.0 : 0.0)
                .animation(KalaAnimation.bouncy, value: isCompleted)

            Image(systemName: "checkmark")
                .font(.system(size: size * 0.46, weight: .bold))
                .foregroundStyle(AppColors.bgPrimary)
                .scaleEffect(isCompleted ? 1.0 : 0.2)
                .opacity(isCompleted ? 1.0 : 0.0)
                .animation(KalaAnimation.bouncy, value: isCompleted)
        }
        .onChange(of: isCompleted) { _, newValue in
            guard newValue else { return }
            pulseScale = 1.0
            pulseOpacity = 0.55
            withAnimation(.easeOut(duration: 0.42)) {
                pulseScale = 1.65
                pulseOpacity = 0.0
            }
        }
    }
}

struct KalaSectionHeaderModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(AppTypography.sectionHeader)
            .tracking(0.8)
            .textCase(.uppercase)
            .foregroundStyle(AppColors.textSecondary)
    }
}

extension View {
    func kalaCard(padding: CGFloat = AppSpacing.cardPadding) -> some View {
        modifier(KalaCardModifier(padding: padding))
    }

    func kalaSectionHeader() -> some View {
        modifier(KalaSectionHeaderModifier())
    }
}

enum KalaDateFormatters {
    static let indonesianLocale = Locale(identifier: "id_ID")

    static let headerDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = indonesianLocale
        formatter.dateFormat = "EEEE, d MMM"
        return formatter
    }()

    static let shortTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = indonesianLocale
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    static let dateTimeShort: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = indonesianLocale
        formatter.dateFormat = "d MMM, HH:mm"
        return formatter
    }()

    static let reflectionDay: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = indonesianLocale
        formatter.dateFormat = "EEEE, d MMM yyyy"
        return formatter
    }()

    static func friendlyReminderString(for date: Date, calendar: Calendar = .current) -> String {
        let timeString = shortTime.string(from: date)
        if calendar.isDateInToday(date) {
            return "Hari ini, \(timeString)"
        } else if calendar.isDateInTomorrow(date) {
            return "Besok, \(timeString)"
        } else if calendar.isDateInYesterday(date) {
            return "Kemarin, \(timeString)"
        } else {
            return dateTimeShort.string(from: date)
        }
    }

    static func friendlySectionDate(for date: Date, calendar: Calendar = .current) -> String {
        if calendar.isDateInToday(date) {
            return "Hari Ini"
        } else if calendar.isDateInYesterday(date) {
            return "Kemarin"
        } else {
            return reflectionDay.string(from: date)
        }
    }

    static func countdownText(until targetDate: Date, now: Date = .now) -> String {
        let seconds = Int(targetDate.timeIntervalSince(now))
        if seconds <= 0 {
            return "Lewat jadwal"
        }

        let totalMinutes = seconds / 60
        let days = totalMinutes / (60 * 24)
        let hours = (totalMinutes % (60 * 24)) / 60
        let minutes = totalMinutes % 60

        if days > 0 {
            return hours > 0 ? "Tayang \(days) hari \(hours) jam lagi" : "Tayang \(days) hari lagi"
        } else if hours > 0 {
            return minutes > 0 ? "Tayang dalam \(hours) jam \(minutes) menit" : "Tayang \(hours) jam lagi"
        } else {
            return "Tayang dalam \(max(1, minutes)) menit"
        }
    }
}
