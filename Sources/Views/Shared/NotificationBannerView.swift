import SwiftUI
import UIKit
import UserNotifications

struct NotificationBannerView: View {
    let status: UNAuthorizationStatus
    let onRequestPermission: () -> Void

    @State private var pulseBell = false

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: status == .denied ? "bell.slash.fill" : "bell.badge.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(AppColors.accentWarning)
                .frame(width: 36, height: 36)
                .background(AppColors.accentWarning.opacity(0.12))
                .clipShape(Circle())
                .symbolEffect(.bounce, value: pulseBell)

            VStack(alignment: .leading, spacing: 2) {
                Text(status == .denied ? "Notifikasi Nonaktif" : "Aktifkan Pengingat")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AppColors.textPrimary)

                Text(
                    status == .denied
                        ? "Buka Pengaturan agar pengingat jadwal & YouTube bisa masuk."
                        : "Izinkan notifikasi agar jadwal penting tidak pernah terlewat."
                )
                .font(AppTypography.caption)
                .foregroundStyle(AppColors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            Button {
                HapticService.selection()
                if status == .denied {
                    openSystemSettings()
                } else {
                    onRequestPermission()
                }
            } label: {
                Text(status == .denied ? "Pengaturan" : "Izinkan")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppColors.bgPrimary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(AppColors.accentPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .buttonStyle(KalaTactileButtonStyle())
        }
        .kalaCard(padding: 14)
        .onAppear {
            pulseBell.toggle()
        }
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

#Preview {
    VStack(spacing: 12) {
        NotificationBannerView(status: .notDetermined) {}
        NotificationBannerView(status: .denied) {}
    }
    .padding(20)
    .background(AppColors.bgSecondary)
}
