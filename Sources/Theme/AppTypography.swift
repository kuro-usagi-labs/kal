import SwiftUI

enum AppTypography {
    static let screenTitle = Font.system(size: 28, weight: .bold, design: .default)
    static let sectionHeader = Font.system(size: 13, weight: .semibold, design: .default)
    static let cardTitle = Font.system(size: 16, weight: .semibold, design: .default)
    static let youtubeCardTitle = Font.system(size: 17, weight: .semibold, design: .default)
    static let timeDisplay = Font.system(size: 14, weight: .semibold, design: .default).monospacedDigit()
    static let body = Font.system(size: 14, weight: .regular, design: .default)
    static let caption = Font.system(size: 12, weight: .medium, design: .default)
    static let metricValue = Font.system(size: 24, weight: .bold, design: .default).monospacedDigit()
}

enum AppSpacing {
    static let pageHorizontal: CGFloat = 20
    static let cardPadding: CGFloat = 16
    static let cardCornerRadius: CGFloat = 16
    static let controlCornerRadius: CGFloat = 12
    static let cardSpacing: CGFloat = 12
}
