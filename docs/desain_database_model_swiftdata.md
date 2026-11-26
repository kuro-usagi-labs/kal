# 05 — Database & Data Modeling (SwiftData)

## 1. Engine Penyimpanan
Aplikasi menggunakan **SwiftData** (dibangun di atas Core Data & SQLite bawaan iOS 17+). Tidak ada file database eksternal atau migrasi SQL manual.

Semua model disimpan dalam satu `ModelContainer`:
~~~swift
let schema = Schema([
    ScheduleItem.self,
    YouTubeSlot.self,
    ReminderNote.self,
    ActivityFeedback.self
])
~~~

---

## 2. Enum & Tipe Nilai (`DomainEnums.swift`)
Semua enum wajib mengadopsi `Codable`, `CaseIterable`, dan `Identifiable` agar aman diserialisasi oleh SwiftData.

~~~swift
enum ScheduleCategory: String, Codable, CaseIterable, Identifiable {
    case youtube = "YouTube"
    case routine = "Rutin"
    case personal = "Pribadi"
    var id: String { rawValue }
}

enum RepeatRule: String, Codable, CaseIterable, Identifiable {
    case none = "Sekali"
    case daily = "Harian"
    case weekly = "Mingguan"
    var id: String { rawValue }
}

enum VideoFormat: String, Codable, CaseIterable, Identifiable {
    case shorts = "Shorts"
    case longForm = "Long Video"
    var id: String { rawValue }
}

enum UploadStatus: String, Codable, CaseIterable, Identifiable {
    case draft = "Draft"
    case inProgress = "Proses"
    case ready = "Siap Upload"
    case published = "Sudah Tayang"
    var id: String { rawValue }
}

enum FeedbackRating: String, Codable, CaseIterable, Identifiable {
    case smooth = "Lancar"
    case okay = "Cukup"
    case struggled = "Keteteran"
    var id: String { rawValue }
}

struct ChecklistItem: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var title: String
    var isDone: Bool = false
}
~~~

---

## 3. Skema Entitas (`@Model`)

### A. `ScheduleItem` (Jadwal Harian)
| Field | Tipe Swift | Keterangan |
| :--- | :--- | :--- |
| `id` | `UUID` (`@Attribute(.unique)`) | Primary key & basis ID notifikasi |
| `title` | `String` | Judul aktivitas |
| `normalizedTitle` | `String` | Huruf kecil & trimmed (untuk pencocokan *Smart Context*) |
| `scheduledDate` | `Date` | Tanggal & jam pelaksanaan |
| `categoryRaw` | `String` | Backing store untuk `ScheduleCategory` |
| `repeatRuleRaw` | `String` | Backing store untuk `RepeatRule` |
| `notes` | `String` | Catatan detail opsional |
| `reminderOffsets` | `[Int]` | Daftar menit sebelum jadwal (contoh: `[30, 0]`) |
| `isCompleted` | `Bool` | Status selesai |
| `completedAt` | `Date?` | Timestamp saat ditandai selesai |
| `createdAt` | `Date` | Timestamp pembuatan |

> **Catatan SwiftData:** Simpan enum sebagai `String` (`categoryRaw`) dengan *computed property* untuk menghindari kendala kompatibilitas `#Predicate` di SwiftData iOS 17.

### B. `YouTubeSlot` (Jadwal Upload YouTube)
| Field | Tipe Swift | Keterangan |
| :--- | :--- | :--- |
| `id` | `UUID` (`@Attribute(.unique)`) | Primary key & basis ID notifikasi |
| `videoTitle` | `String` | Judul konten video |
| `formatRaw` | `String` | `Shorts` atau `Long Video` |
| `publishDate` | `Date` | Target tanggal & jam tayang |
| `statusRaw` | `String` | Backing store `UploadStatus` |
| `checklist` | `[ChecklistItem]` | Array ceklis pra-upload (Codable JSON blob) |
| `notes` | `String` | Catatan ide, hook, atau tautan referensi |
| `publishedAt` | `Date?` | Timestamp aktual saat ditandai tayang |
| `createdAt` | `Date` | Timestamp pembuatan |

**Default `checklist` saat pembuatan `YouTubeSlot` baru:**
1. `"Video selesai render"`
2. `"Thumbnail siap"`
3. `"Judul, deskripsi & tag siap"`
4. `"Dijadwalkan di YouTube Studio"`

### C. `ReminderNote` (Catatan Pengingat)
| Field | Tipe Swift | Keterangan |
| :--- | :--- | :--- |
| `id` | `UUID` (`@Attribute(.unique)`) | Primary key |
| `title` | `String` | Judul singkat (opsional, boleh string kosong) |
| `content` | `String` | Isi catatan utama |
| `isPinned` | `Bool` | Jika `true`, tampil di bagian atas `TodayView` |
| `reminderDate` | `Date?` | Jika tidak `nil`, memicu notifikasi lokal |
| `isReminderDone` | `Bool` | Menandai apakah pengingat catatan sudah diselesaikan |
| `createdAt` | `Date` | Timestamp pembuatan |
| `updatedAt` | `Date` | Timestamp terakhir diedit |

### D. `ActivityFeedback` (Log Evaluasi Pasca-Aktivitas)
| Field | Tipe Swift | Keterangan |
| :--- | :--- | :--- |
| `id` | `UUID` (`@Attribute(.unique)`) | Primary key |
| `sourceType` | `String` | `"schedule"` atau `"youtube"` |
| `sourceID` | `UUID` | Referensi lunak (*soft reference*) ke ID jadwal/slot agar log refleksi tetap aman walau jadwal aslinya dihapus |
| `activityTitle` | `String` | Snapshot judul aktivitas saat selesai |
| `normalizedActivityTitle` | `String` | Basis query *Smart Context* |
| `ratingRaw` | `String` | `Lancar`, `Cukup`, atau `Keteteran` |
| `note` | `String` | Teks evaluasi dari pengguna |
| `createdAt` | `Date` | Waktu pengisian feedback |

---

## 4. Relasi & Aturan Integritas Data
- **Soft Reference pada `ActivityFeedback`:** Sengaja menggunakan `sourceID: UUID` alih-alih relasi *cascade delete*, sehingga riwayat pembelajaran pengguna di tab **Refleksi** tidak ikut hilang saat pengguna membersihkan jadwal lama.
- **Strategi Pengulangan (`RepeatRule`):** Ketika `ScheduleItem` dengan `repeatRule != .none` ditandai selesai, sistem otomatis membuat instance `ScheduleItem` baru untuk tanggal berikutnya (+1 hari untuk `daily`, +7 hari untuk `weekly`) beserta penjadwalan notifikasinya, sementara instance lama tetap tersimpan sebagai arsip selesai.

---

## 5. Pola Query Utama
1. **Jadwal Hari Ini:** Filter `scheduledDate >= startOfDay && scheduledDate < endOfDay`, sort ascending berdasarkan `scheduledDate`.
2. **Pinned Notes:** Filter `isPinned == true`, sort descending berdasarkan `updatedAt`.
3. **Smart Context Lookup:** Filter `normalizedActivityTitle == target && !note.isEmpty`, sort descending berdasarkan `createdAt`, `fetchLimit = 1`.
4. **Statistik Mingguan:** Filter `ActivityFeedback` dengan `createdAt >= 7 hari lalu`.