import SwiftUI

struct CelebrationOverlayView: View {
    let streakDays: Int
    let onDismiss: () -> Void

    @State private var cardVisible = false
    @State private var mascotBounce = false
    @State private var mascotWiggle = false
    @State private var burstActive = false
    @State private var haloPulse = false

    private let confettiSpecs: [ConfettiPiece] = (0..<24).map { index in
        let angle = Double(index) * (360.0 / 24.0) * .pi / 180.0
        let distance = CGFloat(95 + (index % 4) * 32)
        let colors: [Color] = [
            AppColors.accentYouTube,
            AppColors.accentWarning,
            AppColors.accentSuccess,
            AppColors.accentPrimary
        ]
        let symbols = ["sparkle", "star.fill", "circle.fill", "capsule.fill"]
        return ConfettiPiece(
            id: index,
            dx: cos(angle) * distance,
            dy: sin(angle) * distance - 24,
            rotation: Double((index * 47) % 360),
            size: CGFloat(8 + (index % 4) * 3),
            color: colors[index % colors.count],
            symbol: symbols[index % symbols.count]
        )
    }

    var body: some View {
        ZStack {
            Color.black.opacity(cardVisible ? 0.42 : 0.0)
                .ignoresSafeArea()
                .onTapGesture { dismissWithAnimation() }

            ZStack {
                // Confetti Burst (100% SF Symbols, zero emoji)
                ForEach(confettiSpecs) { piece in
                    Image(systemName: piece.symbol)
                        .font(.system(size: piece.size, weight: .bold))
                        .foregroundStyle(piece.color)
                        .offset(
                            x: burstActive ? piece.dx : 0,
                            y: burstActive ? piece.dy : 0
                        )
                        .rotationEffect(.degrees(burstActive ? piece.rotation : 0))
                        .scaleEffect(burstActive ? 1.0 : 0.1)
                        .opacity(burstActive ? 0.95 : 0.0)
                        .animation(
                            .spring(response: 0.65, dampingFraction: 0.62)
                                .delay(Double(piece.id % 6) * 0.03),
                            value: burstActive
                        )
                }

                VStack(spacing: 18) {
                    // Cute Bouncing Mascot Badge
                    ZStack {
                        Circle()
                            .fill(AppColors.accentWarning.opacity(0.18))
                            .frame(width: 112, height: 112)
                            .scaleEffect(haloPulse ? 1.16 : 0.94)
                            .animation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true), value: haloPulse)

                        cuteMascotView
                            .offset(y: mascotBounce ? -10 : 4)
                            .rotationEffect(.degrees(mascotWiggle ? 7 : -7))
                            .animation(.spring(response: 0.38, dampingFraction: 0.45).repeatForever(autoreverses: true), value: mascotBounce)
                            .animation(.easeInOut(duration: 0.45).repeatForever(autoreverses: true), value: mascotWiggle)
                    }
                    .padding(.top, 8)

                    VStack(spacing: 6) {
                        HStack(spacing: 6) {
                            Image(systemName: "party.popper.fill")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(AppColors.accentWarning)
                            Text("Pencapaian Konsistensi")
                                .kalaSectionHeader()
                        }

                        Text("\(max(7, streakDays)) Hari Konsisten!")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(AppColors.textPrimary)

                        Text("Keren banget! Kamu berhasil menjaga ritme upload YouTube tanpa bolong selama 7 hari penuh. Pertahankan momentumnya!")
                            .font(AppTypography.body)
                            .foregroundStyle(AppColors.textSecondary)
                            .multilineTextAlignment(.center)
                            .lineSpacing(3)
                            .padding(.horizontal, 6)
                    }

                    Button {
                        dismissWithAnimation()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "flame.fill")
                                .font(.system(size: 14, weight: .bold))
                            Text("Lanjut Berkarya")
                        }
                    }
                    .buttonStyle(KalaPrimaryButtonStyle())
                    .padding(.top, 4)
                }
                .padding(24)
                .background(AppColors.surfaceCard)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(AppColors.borderSubtle, lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.16), radius: 24, x: 0, y: 12)
                .padding(.horizontal, 28)
                .scaleEffect(cardVisible ? 1.0 : 0.78)
                .opacity(cardVisible ? 1.0 : 0.0)
            }
        }
        .onAppear {
            triggerCelebration()
        }
    }

    private var cuteMascotView: some View {
        ZStack {
            // Party Crown on top
            Image(systemName: "crown.fill")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(AppColors.accentWarning)
                .offset(y: -44)

            // Cute Round Body
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(AppColors.accentPrimary)
                .frame(width: 74, height: 70)
                .shadow(color: Color.black.opacity(0.12), radius: 8, x: 0, y: 4)

            // Cute Face
            VStack(spacing: 6) {
                HStack(spacing: 16) {
                    Capsule()
                        .fill(AppColors.bgPrimary)
                        .frame(width: 8, height: 10)
                    Capsule()
                        .fill(AppColors.bgPrimary)
                        .frame(width: 8, height: 10)
                }

                // Happy smile arc
                Circle()
                    .trim(from: 0.08, to: 0.42)
                    .stroke(AppColors.bgPrimary, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .frame(width: 22, height: 22)
                    .offset(y: -8)
            }
            .offset(y: 4)

            // Rosy cheeks
            HStack(spacing: 38) {
                Circle().fill(AppColors.accentYouTube.opacity(0.55)).frame(width: 9, height: 9)
                Circle().fill(AppColors.accentYouTube.opacity(0.55)).frame(width: 9, height: 9)
            }
            .offset(y: 8)
        }
    }

    private func triggerCelebration() {
        HapticService.impactMedium()
        withAnimation(KalaAnimation.bouncy) {
            cardVisible = true
            burstActive = true
        }
        mascotBounce = true
        mascotWiggle = true
        haloPulse = true

        Task {
            try? await Task.sleep(for: .milliseconds(160))
            HapticService.success()
        }
    }

    private func dismissWithAnimation() {
        HapticService.selection()
        withAnimation(KalaAnimation.snappy) {
            cardVisible = false
            burstActive = false
        }
        Task {
            try? await Task.sleep(for: .milliseconds(200))
            onDismiss()
        }
    }
}

private struct ConfettiPiece: Identifiable {
    let id: Int
    let dx: CGFloat
    let dy: CGFloat
    let rotation: Double
    let size: CGFloat
    let color: Color
    let symbol: String
}

#Preview {
    CelebrationOverlayView(streakDays: 7) {}
}
