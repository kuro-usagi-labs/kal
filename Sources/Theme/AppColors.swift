import SwiftUI
import UIKit

enum AppColors {
    static let bgPrimary = Color.adaptive(light: 0xFFFFFF, dark: 0x0B0F17)
    static let bgSecondary = Color.adaptive(light: 0xF9FAFB, dark: 0x111827)
    static let surfaceCard = Color.adaptive(light: 0xFFFFFF, dark: 0x172032)
    static let borderSubtle = Color.adaptive(light: 0xE5E7EB, dark: 0x263248)

    static let textPrimary = Color.adaptive(light: 0x111827, dark: 0xF9FAFB)
    static let textBody = Color.adaptive(light: 0x4B5563, dark: 0xD1D5DB)
    static let textSecondary = Color.adaptive(light: 0x6B7280, dark: 0x9CA3AF)
    static let textMuted = Color.adaptive(light: 0x9CA3AF, dark: 0x6B7280)

    static let accentPrimary = Color.adaptive(light: 0x111827, dark: 0xF9FAFB)
    static let accentGoal = Color.adaptive(light: 0x11665C, dark: 0x65D6BB)
    static let accentYouTube = Color.adaptive(light: 0xEF4444, dark: 0xF87171)
    static let accentSuccess = Color.adaptive(light: 0x10B981, dark: 0x34D399)
    static let accentWarning = Color.adaptive(light: 0xF59E0B, dark: 0xFBBF24)
    static let accentSoftGray = Color.adaptive(light: 0xF3F4F6, dark: 0x1F2A3E)
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }

    static func adaptive(light: UInt, dark: UInt) -> Color {
        Color(
            UIColor { traits in
                let hex = traits.userInterfaceStyle == .dark ? dark : light
                return UIColor(
                    red: CGFloat((hex >> 16) & 0xFF) / 255.0,
                    green: CGFloat((hex >> 8) & 0xFF) / 255.0,
                    blue: CGFloat(hex & 0xFF) / 255.0,
                    alpha: 1.0
                )
            }
        )
    }
}
