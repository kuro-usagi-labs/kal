import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AppSettingsStore.self) private var settings

    @Namespace private var themeNamespace
    @State private var isExporting = false
    @State private var isImporting = false
    @State private var exportDocument = KalaBackupDocument()
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    @State private var isShowingAlert = false

    var body: some View {
        @Bindable var bindableSettings = settings

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Theme Section
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Tampilan")
                            .kalaSectionHeader()

                        HStack(spacing: 6) {
                            ForEach(AppThemePreference.allCases) { option in
                                let isSelected = settings.themePreference == option
                                Button {
                                    withAnimation(KalaAnimation.snappy) {
                                        settings.themePreference = option
                                    }
                                    HapticService.selection()
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: option.systemImage)
                                            .font(.system(size: 13, weight: .semibold))
                                        Text(option.rawValue)
                                            .font(.system(size: 13, weight: .semibold))
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .foregroundStyle(isSelected ? AppColors.bgPrimary : AppColors.textPrimary)
                                    .background {
                                        if isSelected {
                                            RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous)
                                                .fill(AppColors.accentPrimary)
                                                .matchedGeometryEffect(id: "themePill", in: themeNamespace)
                                        }
                                    }
                                }
                                .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.96))
                            }
                        }
                        .padding(4)
                        .background(AppColors.accentSoftGray)
                        .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius + 3, style: .continuous))
                    }

                    // YouTube Weekly Target
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Target Kreator YouTube")
                            .kalaSectionHeader()

                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Target Upload Mingguan")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(AppColors.textPrimary)
                                Text("\(settings.weeklyYouTubeTarget) video per minggu")
                                    .font(AppTypography.caption)
                                    .contentTransition(.numericText())
                                    .foregroundStyle(AppColors.textSecondary)
                            }
                            Spacer()
                            Stepper("", value: $bindableSettings.weeklyYouTubeTarget, in: 1...14)
                                .labelsHidden()
                        }
                        .kalaCard()
                    }

                    // Daily Briefings
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Pengingat Harian Rutin")
                            .kalaSectionHeader()

                        VStack(spacing: 12) {
                            Toggle(isOn: $bindableSettings.morningBriefingEnabled.animation(KalaAnimation.smooth)) {
                                HStack(spacing: 10) {
                                    Image(systemName: "sunrise.fill")
                                        .foregroundStyle(AppColors.accentWarning)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Briefing Pagi")
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(AppColors.textPrimary)
                                        Text("Pengingat cek jadwal harian setiap pagi")
                                            .font(AppTypography.caption)
                                            .foregroundStyle(AppColors.textSecondary)
                                    }
                                }
                            }
                            .tint(AppColors.accentPrimary)

                            if settings.morningBriefingEnabled {
                                DatePicker(
                                    "Jam briefing pagi",
                                    selection: $bindableSettings.morningBriefingTime,
                                    displayedComponents: .hourAndMinute
                                )
                                .environment(\.locale, KalaDateFormatters.indonesianLocale)
                                .font(AppTypography.body)
                            }

                            Divider().overlay(AppColors.borderSubtle)

                            Toggle(isOn: $bindableSettings.eveningReviewEnabled.animation(KalaAnimation.smooth)) {
                                HStack(spacing: 10) {
                                    Image(systemName: "moon.stars.fill")
                                        .foregroundStyle(AppColors.accentPrimary)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Refleksi Malam")
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(AppColors.textPrimary)
                                        Text("Pengingat evaluasi singkat sebelum tidur")
                                            .font(AppTypography.caption)
                                            .foregroundStyle(AppColors.textSecondary)
                                    }
                                }
                            }
                            .tint(AppColors.accentPrimary)

                            if settings.eveningReviewEnabled {
                                DatePicker(
                                    "Jam refleksi malam",
                                    selection: $bindableSettings.eveningReviewTime,
                                    displayedComponents: .hourAndMinute
                                )
                                .environment(\.locale, KalaDateFormatters.indonesianLocale)
                                .font(AppTypography.body)
                            }
                        }
                        .kalaCard()
                        .onChange(of: settings.morningBriefingEnabled) { _, _ in syncBriefings() }
                        .onChange(of: settings.morningBriefingTime) { _, _ in syncBriefings() }
                        .onChange(of: settings.eveningReviewEnabled) { _, _ in syncBriefings() }
                        .onChange(of: settings.eveningReviewTime) { _, _ in syncBriefings() }
                    }

                    // Backup & Restore JSON
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Cadangan Data (Apple Files)")
                            .kalaSectionHeader()

                        VStack(spacing: 10) {
                            Text("Cadangkan jadwal, channel dan slot YouTube, catatan, refleksi, target dan setoran tabungan, serta wishlist ke file JSON.")
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textSecondary)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            HStack(spacing: 10) {
                                Button {
                                    prepareExport()
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "square.and.arrow.up")
                                            .font(.system(size: 13, weight: .semibold))
                                        Text("Ekspor JSON")
                                            .font(.system(size: 13, weight: .semibold))
                                    }
                                    .foregroundStyle(AppColors.bgPrimary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(AppColors.accentPrimary)
                                    .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                                }
                                .buttonStyle(KalaTactileButtonStyle())

                                Button {
                                    HapticService.selection()
                                    isImporting = true
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "square.and.arrow.down")
                                            .font(.system(size: 13, weight: .semibold))
                                        Text("Impor JSON")
                                            .font(.system(size: 13, weight: .semibold))
                                    }
                                    .foregroundStyle(AppColors.textPrimary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(AppColors.accentSoftGray)
                                    .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                                }
                                .buttonStyle(KalaTactileButtonStyle())
                            }
                        }
                        .kalaCard()
                    }

                    // App Version Footer
                    HStack {
                        Text("Kala — Penata Hidup Harian")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColors.textSecondary)
                        Spacer()
                        if let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
                            Text("v\(version)")
                                .font(.system(size: 12, weight: .semibold).monospacedDigit())
                                .foregroundStyle(AppColors.textMuted)
                        }
                    }
                    .padding(.top, 4)
                }
                .padding(AppSpacing.pageHorizontal)
            }
            .background(AppColors.bgSecondary)
            .navigationTitle("Pengaturan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Selesai") {
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppColors.accentPrimary)
                }
            }
            .fileExporter(
                isPresented: $isExporting,
                document: exportDocument,
                contentType: .json,
                defaultFilename: "Kala-Backup-v\(KalaBackupPayload.currentVersion)"
            ) { result in
                switch result {
                case .success:
                    HapticService.success()
                    showAlert(title: "Ekspor Berhasil", message: "File cadangan JSON berhasil disimpan ke Apple Files.")
                case .failure(let error):
                    HapticService.warning()
                    showAlert(title: "Ekspor Gagal", message: error.localizedDescription)
                }
            }
            .fileImporter(
                isPresented: $isImporting,
                allowedContentTypes: [.json]
            ) { result in
                handleImport(result)
            }
            .alert(alertTitle, isPresented: $isShowingAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(alertMessage)
            }
        }
    }

    private func syncBriefings() {
        Task {
            await NotificationService.shared.syncDailyBriefings(settings: settings)
        }
    }

    private func prepareExport() {
        do {
            let data = try DataExportService.exportJSON(from: modelContext)
            exportDocument = KalaBackupDocument(data: data)
            isExporting = true
        } catch {
            HapticService.warning()
            showAlert(title: "Ekspor Gagal", message: error.localizedDescription)
        }
    }

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            let accessed = url.startAccessingSecurityScopedResource()
            defer {
                if accessed { url.stopAccessingSecurityScopedResource() }
            }
            do {
                let data = try Data(contentsOf: url)
                let summary = try DataExportService.importJSON(from: data, into: modelContext)
                let addedRecords = [
                    (summary.schedulesAdded, "jadwal"),
                    (summary.youtubeChannelsAdded, "channel YouTube"),
                    (summary.youtubeSlotsAdded, "slot YouTube"),
                    (summary.notesAdded, "catatan"),
                    (summary.feedbacksAdded, "refleksi"),
                    (summary.savingsGoalsAdded, "target tabungan"),
                    (summary.savingsDepositsAdded, "setoran tabungan"),
                    (summary.wishlistItemsAdded, "item wishlist")
                ].filter { $0.0 > 0 }.map { "\($0.0) \($0.1)" }.joined(separator: ", ")
                HapticService.success()
                showAlert(
                    title: "Impor Selesai",
                    message: addedRecords.isEmpty ? "Tidak ada data baru." : "Berhasil menambahkan \(summary.totalAdded) data baru (\(addedRecords))."
                )
            } catch {
                HapticService.warning()
                showAlert(title: "Impor Gagal", message: "Pastikan file yang dipilih adalah cadangan JSON Kala yang valid.")
            }
        case .failure(let error):
            HapticService.warning()
            showAlert(title: "Impor Dibatalkan", message: error.localizedDescription)
        }
    }

    private func showAlert(title: String, message: String) {
        alertTitle = title
        alertMessage = message
        isShowingAlert = true
    }
}

#Preview {
    SettingsView()
        .environment(AppSettingsStore())
}
