import SwiftUI

struct YouTubeRoutineSetupSheet: View {
    let initialRoutine: YouTubeUploadRoutine
    let generationChannelName: String?
    let onSave: (YouTubeUploadRoutine, Bool) -> Void

    @Environment(\.dismiss) private var dismiss
    @Namespace private var formatNamespace
    @Namespace private var freqNamespace

    @State private var defaultFormat: VideoFormat
    @State private var frequency: YouTubeUploadFrequency
    @State private var selectedWeekdays: Set<Int>
    @State private var uploadTimes: [UploadTimeSlot]
    @State private var enablePrepReminder2H: Bool
    @State private var autoGenerate7Days: Bool = true
    @State private var newTimeDraft: Date = Calendar.current.date(bySettingHour: 19, minute: 0, second: 0, of: .now) ?? .now

    init(
        initialRoutine: YouTubeUploadRoutine,
        generationChannelName: String? = nil,
        onSave: @escaping (YouTubeUploadRoutine, Bool) -> Void
    ) {
        self.initialRoutine = initialRoutine
        self.generationChannelName = generationChannelName
        self.onSave = onSave
        _defaultFormat = State(initialValue: initialRoutine.defaultFormat)
        _frequency = State(initialValue: initialRoutine.frequency)
        _selectedWeekdays = State(initialValue: Set(initialRoutine.selectedWeekdays))
        _uploadTimes = State(initialValue: initialRoutine.uploadTimes.isEmpty ? [UploadTimeSlot(hour: 18, minute: 0)] : initialRoutine.uploadTimes)
        _enablePrepReminder2H = State(initialValue: initialRoutine.enablePrepReminder2H)
    }

    private var canSave: Bool {
        if frequency == .specificWeekdays && selectedWeekdays.isEmpty { return false }
        return !uploadTimes.isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Intro Banner
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "calendar.badge.clock")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(AppColors.accentYouTube)
                            .frame(width: 38, height: 38)
                            .background(AppColors.accentYouTube.opacity(0.12))
                            .clipShape(Circle())

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Atur Pola Upload Kamu")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(AppColors.textPrimary)
                            Text("Frekuensi dan jam ini dipakai sebagai template bersama dan untuk pengingat rutin.")
                                .font(AppTypography.caption)
                                .foregroundStyle(AppColors.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .kalaCard(padding: 14)

                    // 1. Format Konten
                    formSection(title: "1. Format Konten Utama") {
                        HStack(spacing: 6) {
                            ForEach(VideoFormat.allCases) { itemFormat in
                                let isSelected = defaultFormat == itemFormat
                                Button {
                                    withAnimation(KalaAnimation.snappy) { defaultFormat = itemFormat }
                                    HapticService.selection()
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: itemFormat == .shorts ? "bolt.fill" : "film.fill")
                                            .font(.system(size: 12, weight: .semibold))
                                        Text(itemFormat.rawValue).font(.system(size: 14, weight: .semibold))
                                    }
                                    .frame(maxWidth: .infinity).padding(.vertical, 11)
                                    .foregroundStyle(isSelected ? AppColors.bgPrimary : AppColors.textPrimary)
                                    .background {
                                        if isSelected {
                                            RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous)
                                                .fill(AppColors.accentPrimary)
                                                .matchedGeometryEffect(id: "routineFormat", in: formatNamespace)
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

                    // 2. Frekuensi Upload
                    formSection(title: "2. Upload Berapa Hari Sekali?") {
                        VStack(spacing: 10) {
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                                ForEach(YouTubeUploadFrequency.allCases) { itemFreq in
                                    let isSelected = frequency == itemFreq
                                    Button {
                                        withAnimation(KalaAnimation.snappy) { frequency = itemFreq }
                                        HapticService.selection()
                                    } label: {
                                        Text(itemFreq.rawValue)
                                            .font(.system(size: 13, weight: .semibold))
                                            .frame(maxWidth: .infinity).padding(.vertical, 11)
                                            .foregroundStyle(isSelected ? AppColors.bgPrimary : AppColors.textPrimary)
                                            .background {
                                                if isSelected {
                                                    RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous)
                                                        .fill(AppColors.accentPrimary)
                                                        .matchedGeometryEffect(id: "routineFreq", in: freqNamespace)
                                                } else {
                                                    RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous)
                                                        .fill(AppColors.accentSoftGray)
                                                }
                                            }
                                    }
                                    .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.96))
                                }
                            }

                            if frequency == .specificWeekdays {
                                HStack(spacing: 6) {
                                    ForEach(WeekdayOption.allCases) { day in
                                        let isPicked = selectedWeekdays.contains(day.rawValue)
                                        Button {
                                            withAnimation(KalaAnimation.snappy) {
                                                if isPicked { selectedWeekdays.remove(day.rawValue) }
                                                else { selectedWeekdays.insert(day.rawValue) }
                                            }
                                            HapticService.selection()
                                        } label: {
                                            Text(day.shortLabel)
                                                .font(.system(size: 12, weight: .semibold))
                                                .frame(maxWidth: .infinity).padding(.vertical, 10)
                                                .foregroundStyle(isPicked ? AppColors.bgPrimary : AppColors.textSecondary)
                                                .background(isPicked ? AppColors.accentYouTube : AppColors.accentSoftGray)
                                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                        }
                                        .buttonStyle(KalaTactileButtonStyle(pressedScale: 0.94))
                                    }
                                }
                                .transition(.opacity.combined(with: .move(edge: .top)))
                            }
                        }
                    }

                    // 3. Jam Upload (Bisa lebih dari satu!)
                    formSection(title: "3. Upload Jam Berapa Saja?") {
                        VStack(spacing: 10) {
                            ForEach(uploadTimes) { slot in
                                HStack {
                                    Image(systemName: "clock.fill")
                                        .font(.system(size: 13))
                                        .foregroundStyle(AppColors.accentPrimary)
                                    Text("Pukul \(slot.formatted)")
                                        .font(AppTypography.timeDisplay)
                                        .foregroundStyle(AppColors.textPrimary)
                                    Spacer()
                                    if uploadTimes.count > 1 {
                                        Button {
                                            withAnimation(KalaAnimation.snappy) {
                                                uploadTimes.removeAll { $0.id == slot.id }
                                            }
                                            HapticService.selection()
                                        } label: {
                                            Image(systemName: "xmark.circle.fill")
                                                .foregroundStyle(AppColors.textMuted)
                                        }
                                        .buttonStyle(KalaTactileButtonStyle())
                                    }
                                }
                                .padding(.horizontal, 14).padding(.vertical, 11)
                                .background(AppColors.bgSecondary)
                                .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous).stroke(AppColors.borderSubtle, lineWidth: 1))
                            }

                            HStack(spacing: 10) {
                                DatePicker("Tambah jam", selection: $newTimeDraft, displayedComponents: .hourAndMinute)
                                    .environment(\.locale, KalaDateFormatters.indonesianLocale)
                                    .labelsHidden()

                                Spacer()

                                Button {
                                    addDraftTime()
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: "plus")
                                            .font(.system(size: 12, weight: .bold))
                                        Text("Tambah Jam")
                                            .font(.system(size: 13, weight: .semibold))
                                    }
                                    .foregroundStyle(AppColors.bgPrimary)
                                    .padding(.horizontal, 14).padding(.vertical, 9)
                                    .background(AppColors.accentPrimary)
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                                .buttonStyle(KalaTactileButtonStyle())
                            }
                            .padding(10)
                            .background(AppColors.bgSecondary)
                            .clipShape(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: AppSpacing.controlCornerRadius, style: .continuous).stroke(AppColors.borderSubtle, lineWidth: 1))
                        }
                    }

                    // 4. Opsi Pengingat & Generate Otomatis
                    VStack(spacing: 12) {
                        Toggle(isOn: $enablePrepReminder2H) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Peringatan Persiapan H-2 Jam")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(AppColors.textPrimary)
                                Text("Ingatkan 2 jam sebelum jam upload agar tidak teledor")
                                    .font(AppTypography.caption)
                                    .foregroundStyle(AppColors.textSecondary)
                            }
                        }
                        .tint(AppColors.accentPrimary)

                        Divider().overlay(AppColors.borderSubtle)

                        Toggle(isOn: $autoGenerate7Days) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Buat Slot untuk 7 Hari ke Depan")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(AppColors.textPrimary)
                                Text("Tujuan slot · \(generationChannelName ?? "Tanpa Channel")")
                                    .font(AppTypography.caption)
                                    .foregroundStyle(AppColors.textSecondary)
                            }
                        }
                        .tint(AppColors.accentPrimary)
                    }
                    .kalaCard()

                    Button {
                        let sortedTimes = uploadTimes.sorted { ($0.hour * 60 + $0.minute) < ($1.hour * 60 + $1.minute) }
                        let routine = YouTubeUploadRoutine(
                            isConfigured: true,
                            defaultFormat: defaultFormat,
                            frequency: frequency,
                            selectedWeekdays: Array(selectedWeekdays).sorted(),
                            uploadTimes: sortedTimes,
                            enablePrepReminder2H: enablePrepReminder2H
                        )
                        onSave(routine, autoGenerate7Days)
                        dismiss()
                    } label: {
                        Text("Simpan Jadwal Rutin")
                    }
                    .buttonStyle(KalaPrimaryButtonStyle(isDisabled: !canSave))
                    .disabled(!canSave)
                }
                .padding(AppSpacing.pageHorizontal)
            }
            .background(AppColors.bgPrimary)
            .navigationTitle("Jadwal Rutin Upload")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Batal") { dismiss() }.foregroundStyle(AppColors.textSecondary)
                }
            }
        }
    }

    private func addDraftTime() {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: newTimeDraft)
        let hour = comps.hour ?? 18
        let minute = comps.minute ?? 0
        guard !uploadTimes.contains(where: { $0.hour == hour && $0.minute == minute }) else {
            HapticService.warning()
            return
        }
        withAnimation(KalaAnimation.snappy) {
            uploadTimes.append(UploadTimeSlot(hour: hour, minute: minute))
            uploadTimes.sort { ($0.hour * 60 + $0.minute) < ($1.hour * 60 + $1.minute) }
        }
        HapticService.success()
    }

    private func formSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).kalaSectionHeader()
            content()
        }
    }
}

#Preview {
    YouTubeRoutineSetupSheet(initialRoutine: YouTubeUploadRoutine()) { _, _ in }
}
