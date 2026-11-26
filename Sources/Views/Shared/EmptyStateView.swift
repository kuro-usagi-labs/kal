import SwiftUI

struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String
    var buttonTitle: String? = nil
    var action: (() -> Void)? = nil

    @State private var appeared = false

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(AppColors.textSecondary)
                .frame(width: 60, height: 60)
                .background(AppColors.bgSecondary)
                .clipShape(Circle())
                .overlay(
                    Circle()
                        .stroke(AppColors.borderSubtle, lineWidth: 1)
                )
                .symbolEffect(.bounce, value: appeared)

            VStack(spacing: 6) {
                Text(title)
                    .font(AppTypography.cardTitle)
                    .foregroundStyle(AppColors.textPrimary)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(AppTypography.body)
                    .foregroundStyle(AppColors.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }

            if let buttonTitle, let action {
                Button {
                    HapticService.selection()
                    action()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "plus")
                            .font(.system(size: 13, weight: .bold))
                        Text(buttonTitle)
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(AppColors.bgPrimary)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 11)
                    .background(AppColors.accentPrimary)
                    .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                }
                .buttonStyle(KalaTactileButtonStyle())
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 34)
        .padding(.horizontal, 24)
        .kalaCard()
        .opacity(appeared ? 1 : 0)
        .scaleEffect(appeared ? 1 : 0.97)
        .onAppear {
            withAnimation(KalaAnimation.smooth) {
                appeared = true
            }
        }
    }
}

#Preview {
    EmptyStateView(
        systemImage: "sun.max",
        title: "Belum ada jadwal hari ini",
        message: "Tambahkan aktivitas pertama kamu agar hari berjalan terarah.",
        buttonTitle: "Tambah Jadwal"
    ) {}
    .padding(20)
    .background(AppColors.bgSecondary)
}
