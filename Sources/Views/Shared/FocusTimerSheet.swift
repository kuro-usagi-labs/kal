import SwiftUI

struct FocusSessionContext: Identifiable, Equatable {
    let id = UUID()
    let sourceType: String
    let sourceID: UUID
    let title: String
}

struct FocusTimerSheet: View {
    let session: FocusSessionContext
    let onFinishSession: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Namespace private var presetNamespace

    @State private var selectedPreset: FocusDurationPreset = .pomodoro
    @State private var totalSeconds: Int = FocusDurationPreset.pomodoro.seconds
    @State private var remainingSeconds: Int = FocusDurationPreset.pomodoro.seconds
    @State private var isRunning = false
    @State private var endDate: Date?
    @State private var hasCompleted = false

    private var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return 1.0 - (Double(remainingSeconds) / Double(totalSeconds))
    }

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let displayRemaining = currentRemaining(at: context.date)
                let displayProgress = totalSeconds > 0 ? 1.0 - (Double(displayRemaining) / Double(totalSeconds)) : 0

                VStack(spacing: 24) {
                    VStack(spacing: 6) {
                        HStack(spacing: 6) {
                            Image(systemName: "timer")
                                .font(.system(size: 12, weight: .semibold))
                            Text("Mode Fokus")
                                .kalaSectionHeader()
                        }
                        .foregroundStyle(AppColors.textSecondary)

                        Text(session.title)
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(AppColors.textPrimary)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .padding(.horizontal, 12)
                    }
                    .padding(.top, 8)

                    // Duration Presets
                    HStack(spacing: 6) {
                        ForEach(FocusDurationPreset.allCases) { preset in
                            let isSelected = selectedPreset == preset
                            Button {
                                selectPreset(preset)
                            } label: {
                                Text(preset.label)
                                    .font(.system(size: 13, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .foregroundStyle(isSelected ? AppColors.bgPrimary : AppColors.textSecondary)
                                    .background {
                                        if isSelected {
                                            RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous)
                                                .fill(AppColors.accentPrimary)
                                                .matchedGeometryEffect(id: "focusPreset", in: presetNamespace)
                                        }
                                    }
                            }
                            .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.96))
                            .disabled(isRunning)
                        }
                    }
                    .padding(4)
                    .background(AppColors.accentSoftGray)
                    .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius + 3, style: .continuous))
                    .opacity(isRunning ? 0.55 : 1.0)

                    // Animated Circular Ring
                    ZStack {
                        Circle()
                            .stroke(AppColors.accentSoftGray, lineWidth: 12)

                        Circle()
                            .trim(from: 0, to: min(max(displayProgress, 0), 1))
                            .stroke(
                                hasCompleted ? AppColors.accentSuccess : AppColors.accentPrimary,
                                style: StrokeStyle(lineWidth: 12, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .animation(.easeInOut(duration: 0.35), value: displayProgress)

                        VStack(spacing: 6) {
                            Text(formattedTime(displayRemaining))
                                .font(.system(size: 46, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundStyle(hasCompleted ? AppColors.accentSuccess : AppColors.textPrimary)
                                .contentTransition(.numericText())

                            Text(isRunning ? "Tetap fokus" : (hasCompleted ? "Sesi selesai" : "Siap dimulai"))
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textSecondary)
                        }
                    }
                    .frame(width: 224, height: 224)
                    .padding(.vertical, 6)
                    .onChange(of: displayRemaining) { _, newVal in
                        if isRunning && newVal == 0 && !hasCompleted {
                            completeTimerNaturally()
                        }
                    }

                    // Controls
                    HStack(spacing: 12) {
                        Button {
                            resetTimer()
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(AppColors.textPrimary)
                                .frame(width: 52, height: 52)
                                .background(AppColors.accentSoftGray)
                                .clipShape(Circle())
                        }
                        .buttonStyle(KalaTactileButtonStyle())
                        .accessibilityLabel("Reset timer")

                        Button {
                            togglePlayPause()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: isRunning ? "pause.fill" : "play.fill")
                                    .font(.system(size: 16, weight: .bold))
                                    .contentTransition(.symbolEffect(.replace))
                                Text(isRunning ? "Jeda" : (remainingSeconds < totalSeconds ? "Lanjutkan" : "Mulai Fokus"))
                                    .font(.system(size: 16, weight: .semibold))
                            }
                            .foregroundStyle(AppColors.bgPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(AppColors.accentPrimary)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(KalaTactileButtonStyle())

                        Button {
                            finishEarlyAndEvaluate()
                        } label: {
                            Image(systemName: "checkmark")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(AppColors.bgPrimary)
                                .frame(width: 52, height: 52)
                                .background(AppColors.accentSuccess)
                                .clipShape(Circle())
                        }
                        .buttonStyle(KalaTactileButtonStyle())
                        .accessibilityLabel("Selesaikan dan evaluasi")
                    }

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, AppSpacing.pageHorizontal)
                .padding(.bottom, 16)
            }
            .background(AppColors.bgPrimary)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Tutup") {
                        NotificationService.shared.cancelFocusComplete()
                        dismiss()
                    }
                    .foregroundStyle(AppColors.textSecondary)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(28)
    }

    private func currentRemaining(at now: Date) -> Int {
        guard isRunning, let endDate else { return remainingSeconds }
        return max(0, Int(endDate.timeIntervalSince(now).rounded(.up)))
    }

    private func selectPreset(_ preset: FocusDurationPreset) {
        withAnimation(KalaAnimation.snappy) {
            selectedPreset = preset
            totalSeconds = preset.seconds
            remainingSeconds = preset.seconds
            hasCompleted = false
        }
        HapticService.selection()
    }

    private func togglePlayPause() {
        if isRunning {
            if let endDate {
                remainingSeconds = max(0, Int(endDate.timeIntervalSinceNow.rounded(.up)))
            }
            isRunning = false
            endDate = nil
            NotificationService.shared.cancelFocusComplete()
            HapticService.selection()
        } else {
            if remainingSeconds == 0 {
                remainingSeconds = totalSeconds
                hasCompleted = false
            }
            let target = Date.now.addingTimeInterval(TimeInterval(remainingSeconds))
            endDate = target
            isRunning = true
            HapticService.impactMedium()
            Task {
                await NotificationService.shared.scheduleFocusComplete(title: session.title, finishDate: target)
            }
        }
    }

    private func resetTimer() {
        isRunning = false
        endDate = nil
        hasCompleted = false
        remainingSeconds = totalSeconds
        NotificationService.shared.cancelFocusComplete()
        HapticService.selection()
    }

    private func completeTimerNaturally() {
        isRunning = false
        endDate = nil
        remainingSeconds = 0
        hasCompleted = true
        HapticService.success()
    }

    private func finishEarlyAndEvaluate() {
        isRunning = false
        endDate = nil
        NotificationService.shared.cancelFocusComplete()
        HapticService.success()
        dismiss()
        onFinishSession()
    }

    private func formattedTime(_ seconds: Int) -> String {
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }
}

#Preview {
    FocusTimerSheet(
        session: FocusSessionContext(sourceType: "schedule", sourceID: UUID(), title: "Edit Video Shorts Episode 12"),
        onFinishSession: {}
    )
}
