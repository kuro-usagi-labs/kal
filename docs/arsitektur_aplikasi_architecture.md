# 02 — Arsitektur Aplikasi

## 1. Paradigma & Tech Stack
- **Platform:** iOS 17.0+ (Minimum Deployment Target: `17.0`).
- **Bahasa:** Swift 5.9+ (Strict concurrency ready).
- **UI Framework:** SwiftUI (100% native).
- **Persistence:** SwiftData (Local SQLite-backed ORM bawaan Apple).
- **Scheduling & Alerts:** `UserNotifications` framework.
- **Dependency Policy:** **ZERO third-party libraries** (tanpa CocoaPods, tanpa SPM eksternal) untuk menjamin kecepatan build CI/CD dan menghindari konflik dependency.
- **Project Generator:** `XcodeGen` (`project.yml`). AI Agent **DILARANG** membuat atau mengedit file `.xcodeproj` secara manual.

---

## 2. Pola Arsitektur: Clean MVVM + Service Layer

Aplikasi menggunakan arsitektur **MVVM ringan berbasis `@Observable`** (Observation framework iOS 17+) dengan pemisahan jelas antara tampilan, logika bisnis, dan layanan sistem iOS.

~~~text
[ SwiftUI Views ]
       │  (State binding, User Actions, @Query untuk read-only cepat)
       ▼
[ ViewModels (@Observable) ]
       │  (Validasi input, orkestrasi CRUD, trigger FeedbackSheet)
       ▼
[ Domain Services ]
  ├── NotificationService   (Kelola UNUserNotificationCenter)
  ├── YouTubeAlertEngine    (Logika ceklis & peringatan H-2 jam)
  └── FeedbackContextEngine (Pencarian feedback historis untuk judul serupa)
       │
       ▼
[ SwiftData ModelContext ]
  └── Local SQLite Store (Offline-First)
~~~

---

## 3. Struktur Folder Repositori

AI Agent wajib mematuhi struktur direktori berikut agar `project.yml` (XcodeGen) dapat memindai semua file secara otomatis:

~~~text
KalaApp/
├── docs/                                # Dokumentasi arsitektur & spec
├── project.yml                          # Konfigurasi XcodeGen
├── .github/
│   └── workflows/
│       └── ios-build.yml                # Pipeline GitHub Actions
├── Sources/
│   ├── App/
│   │   ├── KalaApp.swift                # Entry point, ModelContainer setup
│   │   └── RootTabView.swift            # 4-Tab navigation & deep-link routing
│   ├── Models/
│   │   ├── ScheduleItem.swift           # @Model jadwal harian
│   │   ├── YouTubeSlot.swift            # @Model jadwal upload YouTube
│   │   ├── ChecklistItem.swift          # Struct/Model item ceklis pra-upload
│   │   ├── ReminderNote.swift           # @Model catatan pengingat
│   │   ├── ActivityFeedback.swift       # @Model log feedback pasca-aktivitas
│   │   └── DomainEnums.swift            # Category, FeedbackStatus, VideoFormat, dll
│   ├── Services/
│   │   ├── NotificationService.swift    # Wrapper UNUserNotificationCenter + Delegate
│   │   ├── YouTubeAlertEngine.swift     # Kalkulasi notifikasi H-2 jam & status
│   │   ├── FeedbackContextEngine.swift  # Pencocokan feedback terakhir berdasarkan judul
│   │   └── HapticService.swift          # Feedback getaran halus UIImpact/UINotification
│   ├── ViewModels/
│   │   ├── TodayViewModel.swift
│   │   ├── YouTubeViewModel.swift
│   │   ├── NotesViewModel.swift
│   │   └── ReflectionViewModel.swift
│   ├── Theme/
│   │   ├── AppColors.swift              # Design token warna Minimalist White
│   │   ├── AppTypography.swift          # Skala tipografi SF Pro
│   │   └── AppModifiers.swift           # Card style, button style, spacing
│   └── Views/
│       ├── Today/
│       │   ├── TodayView.swift
│       │   ├── ScheduleCardView.swift
│       │   └── AddScheduleSheet.swift
│       ├── YouTube/
│       │   ├── YouTubeView.swift
│       │   ├── YouTubeSlotCardView.swift
│       │   └── AddYouTubeSlotSheet.swift
│       ├── Notes/
│       │   ├── NotesView.swift
│       │   ├── NoteCardView.swift
│       │   └── AddNoteSheet.swift
│       ├── Reflection/
│       │   ├── ReflectionView.swift
│       │   └── WeeklySummaryCard.swift
│       └── Shared/
│           ├── FeedbackSheetView.swift  # Reusable post-activity feedback sheet
│           ├── EmptyStateView.swift
│           └── NotificationBannerView.swift
└── Resources/
    ├── Assets.xcassets/                 # AppIcon & AccentColor
    ├── Info.plist                       # Konfigurasi bundle & permission strings
    └── PrivacyInfo.xcprivacy            # Apple Privacy Manifest
~~~

---

## 4. Aturan Manajemen State & Siklus Hidup
1. **Single ModelContainer:** Diinisialisasi sekali di `KalaApp.swift` dan disuntikkan ke seluruh hierarki view via `.modelContainer(...)`.
2. **Notification Delegate:** `NotificationService` memegang peran `UNUserNotificationCenterDelegate` yang didaftarkan sejak `init()` di `KalaApp.swift` agar notifikasi tetap muncul saat aplikasi terbuka (*foreground*) dan tombol aksi (*Selesai* / *Tunda 15m*) diproses dengan benar.
3. **Deep Linking Antar Tab:** Gunakan `@Observable class AppRouter` yang diinjeksi lewat `.environment(router)` untuk berpindah tab secara terprogram saat pengguna mengetuk notifikasi.
4. **MainActor Discipline:** Semua mutasi SwiftUI state dan `ModelContext` utama dijalankan di `@MainActor`.

---

## 5. Pedoman Kode untuk AI Agent
- Pisahkan file berdasarkan satu tanggung jawab utama; hindari file Swift di atas 350 baris.
- Jangan gunakan `force unwrap` (`!`) pada data user atau tanggal.
- Selalu sediakan `#Preview` yang menggunakan in-memory SwiftData container (`ModelConfiguration(isStoredInMemoryOnly: true)`) agar view aman diuji tanpa merusak database lokal.