# 04 — Backend, Local Services & Native APIs

## 1. Strategi Arsitektur: Zero-Backend (Local-First)
Untuk versi 1.0, Kala **tidak menggunakan server backend eksternal, REST API, maupun GraphQL**. Seluruh logika bisnis berjalan secara lokal di perangkat iPhone melalui **Local Service Layer** dan **Apple Native APIs**.

**Alasan Teknis:**
1. **Notifikasi 100% andal tanpa internet:** Local notification iOS bekerja penuh dalam mode pesawat sekalipun.
2. **Biaya operasional Rp0:** Tidak memerlukan hosting server, database cloud berbayar, atau biaya APNs server.
3. **Kecepatan respons instan:** Tidak ada latensi jaringan saat menambah jadwal, mencentang ceklis, atau mengisi feedback.

---

## 2. Kontrak Local Service Layer (`Sources/Services/`)

AI Agent harus mengimplementasikan layanan lokal berbasis protokol (*Protocol-Oriented Programming*) agar mudah diuji dan siap diperluas di masa depan.

### A. `NotificationService` (Wrapper `UNUserNotificationCenter`)
Bertanggung jawab penuh atas pendaftaran, pembaruan, pembatalan, dan penanganan klik notifikasi.

~~~swift
protocol NotificationServiceProtocol {
    func requestAuthorization() async -> Bool
    func authorizationStatus() async -> UNAuthorizationStatus
    func registerCategories()
    func scheduleNotifications(for item: ScheduleItem) async
    func cancelNotifications(for itemID: UUID)
    func scheduleYouTubeAlerts(for slot: YouTubeSlot) async
    func cancelYouTubeAlerts(for slotID: UUID)
    func scheduleNoteReminder(for note: ReminderNote) async
    func cancelNoteReminder(for noteID: UUID)
}
~~~

**Konvensi Identifier Notifikasi (Wajib Konsisten):**
Agar pembatalan dan pembaruan tidak pernah salah sasaran, gunakan format ID deterministik:
- Jadwal harian: `schedule_{UUID}_offset_{minutes}` (contoh: `schedule_A1B2..._offset_30`, `schedule_A1B2..._offset_0`).
- YouTube H-2 Jam (Kritis): `youtube_{UUID}_prep_120`.
- YouTube Tepat Waktu: `youtube_{UUID}_publish_0`.
- Catatan Pengingat: `note_{UUID}_reminder`.
- Snooze 15 Menit: `snooze_{originalID}_{timestamp}`.

**Kategori Interaktif (`UNNotificationCategory`):**
- Category ID: `KALA_ACTIONABLE`
- Actions:
  - `MARK_DONE` → Title: `"Selesai"`
  - `SNOOZE_15M` → Title: `"Tunda 15 Menit"`

**Payload `userInfo` Wajib:**
Setiap notifikasi menyertakan metadata untuk deep-link dan aksi background:
~~~swift
[
    "entityType": "schedule" | "youtube" | "note",
    "entityID": uuid.uuidString,
    "title": displayTitle
]
~~~

---

### B. `YouTubeAlertEngine`
Bertanggung jawab menghitung status persiapan upload dan menentukan apakah notifikasi kritis H-2 jam harus aktif atau dibatalkan.

**Aturan Bisnis:**
1. Hitung rasio selesai: `completedCount / checklist.count`.
2. Jika seluruh ceklis selesai (`isChecklistComplete == true`):
   - Ubah status slot menjadi `.ready` (jika belum `.published`).
   - **Batalkan** notifikasi `youtube_{UUID}_prep_120` karena pengguna sudah siap dan tidak perlu diganggu peringatan kritis.
   - Pertahankan notifikasi `youtube_{UUID}_publish_0`.
3. Jika ada ceklis yang belum selesai dan `publishDate.addingTimeInterval(-7200) > Date.now`:
   - Jadwalkan notifikasi `youtube_{UUID}_prep_120` dengan `interruptionLevel = .timeSensitive` (iOS 15+ API agar menembus Focus Mode standar bila diizinkan sistem).

---

### C. `FeedbackContextEngine`
Menyediakan fitur **Smart Context** agar pengguna belajar dari keteledoran sebelumnya.

**Cara Kerja:**
- Input: Judul jadwal yang sedang dilihat/dibuat (`rawTitle: String`).
- Normalisasi string: `lowercased().trimmingCharacters(in: .whitespacesAndNewlines)`.
- Cari entri `ActivityFeedback` terbaru di SwiftData di mana `normalizedActivityTitle == normalizedInput` (atau memiliki kecocokan kata kunci utama minimal 1 kata bermakna dengan panjang lebih dari 3 huruf) dan `note` tidak kosong.
- Output: `ActivityFeedback?` terbaru untuk ditampilkan di kartu jadwal.

---

## 3. Integrasi Native iOS APIs yang Digunakan
| Framework | Kegunaan |
| :--- | :--- |
| `UserNotifications` | Penjadwalan, pembatalan, dan aksi interaktif notifikasi lokal |
| `SwiftData` | Penyimpanan data persisten lokal |
| `UIKit` (minimal) | `UIImpactFeedbackGenerator`, `UINotificationFeedbackGenerator`, dan `UIApplication.openSettingsURLString` |
| `Foundation` | `Calendar`, `DateComponents`, `RelativeDateTimeFormatter` (locale `id_ID`) |

---

## 4. Rencana Ekstensibilitas (Pasca-MVP / v2.0+)
Arsitektur service di atas sengaja dipisahkan dari View agar di versi mendatang fitur berikut bisa ditambahkan tanpa menulis ulang UI:
- **CloudKit Sync:** Mengaktifkan iCloud sync otomatis di `ModelConfiguration` SwiftData.
- **WidgetKit & Live Activities:** Membaca SwiftData via App Group container untuk menampilkan jadwal & countdown YouTube di Home Screen / Dynamic Island.
- **Backup/Restore JSON:** Layanan `DataExportService` untuk mengekspor dan mengimpor seluruh data dalam format `.json` lewat Apple Files.