# 03 — Frontend (UI/UX) & Design System

## 1. Identitas Visual: Minimalist Modern White
Kala mengusung estetika **clean, tenang, modern, dan ultra-terbaca** layaknya aplikasi produktivitas premium iOS. Fokus utama ada pada tipografi, ruang kosong (*whitespace*), dan batas garis tipis (*hairline borders*)—bukan gradasi warna ramai atau bayangan tebal.

> **Aturan Mode Warna:** Aplikasi dikunci secara default ke **Light Mode** (`preferredColorScheme(.light)`) untuk menjaga konsistensi estetika *Minimalist Modern White* sesuai visi produk.

---

## 2. Design Tokens (`Sources/Theme/`)

### A. Palet Warna (`AppColors.swift`)
| Token | Hex | Penggunaan |
| :--- | :--- | :--- |
| `bgPrimary` | `#FFFFFF` | Latar belakang utama layar & modal |
| `bgSecondary` | `#F9FAFB` | Latar belakang halaman scrollable agar kartu putih menonjol halus |
| `surfaceCard` | `#FFFFFF` | Latar belakang kartu jadwal, catatan, dan slot YouTube |
| `borderSubtle` | `#E5E7EB` | Garis tepi kartu (`1pt`), divider, dan border input |
| `textPrimary` | `#111827` | Judul utama, jam, dan teks penting |
| `textSecondary` | `#6B7280` | Subjudul, deskripsi, label tanggal, metadata |
| `textMuted` | `#9CA3AF` | Placeholder input, item selesai (*strikethrough*) |
| `accentPrimary` | `#111827` | Tombol utama (CTA), tab aktif, state terpilih |
| `accentYouTube` | `#EF4444` | Indikator khusus kategori YouTube & peringatan H-2 jam |
| `accentSuccess` | `#10B981` | Centang selesai, status `Lancar` / `Siap Upload` |
| `accentWarning` | `#F59E0B` | Status `Cukup` atau jadwal mendekati tenggat |
| `accentSoftGray` | `#F3F4F6` | Latar pill badge, chip filter tidak aktif, field input |

### B. Tipografi (`AppTypography.swift`)
Menggunakan font sistem native **SF Pro** dengan dukungan Dynamic Type:
- **Screen Title:** `28pt`, Bold (`#111827`), tight tracking.
- **Section Header:** `13pt`, Semibold, Uppercase, letter spacing `0.8pt` (`#6B7280`).
- **Card Title:** `16pt`, Semibold (`#111827`).
- **Time Display:** `14pt`, Semibold, `.monospacedDigit()` (wajib *tabular numerals* agar kolom waktu sejajar vertikal).
- **Body / Note Text:** `14pt`, Regular (`#4B5563`), line spacing `3pt`.
- **Caption / Badge:** `12pt`, Medium (`#6B7280`).

### C. Spacing & Bentuk
- **Page Horizontal Padding:** `20pt`.
- **Card Padding:** `16pt` internal.
- **Card Corner Radius:** `16pt` dengan stroke `1pt` warna `#E5E7EB`.
- **Button & Input Corner Radius:** `12pt`.
- **Shadow:** Minimalkan shadow; gunakan maksimal shadow sangat halus hanya untuk Floating Action Button (`black.opacity(0.08)`, radius `12`, y `4`).
- **Spacing Antar Kartu:** `12pt`.

---

## 3. Tata Letak Navigasi & Layar

### Tab Bar (4 Tab Native SwiftUI)
Tint aktif `#111827`, tidak aktif `#9CA3AF`, latar belakang putih bersih dengan divider tipis di atas.
1. **Hari Ini** (`sun.max` / `sun.max.fill`)
2. **YouTube** (`play.rectangle` / `play.rectangle.fill`)
3. **Catatan** (`note.text`)
4. **Refleksi** (`chart.bar.doc.horizontal`)

### Wireframe Konseptual Setiap Layar

#### 1. `TodayView` (Hari Ini)
- **Header:** Tanggal besar di kiri (`Kamis, 26 Nov`), pill progres di kanan (`3/6 Selesai`).
- **Banner Izin (Kondisional):** Muncul hanya jika izin notifikasi belum diberikan.
- **Pinned Notes Strip (Kondisional):** Kartu putih tipis dengan ikon pin hitam kecil, maksimal 2 baris teks per catatan, bisa di-scroll horizontal.
- **Timeline Jadwal:** Daftar kartu vertikal. Setiap kartu memiliki garis vertikal tipis (`3pt`) berwarna kategori di ujung kiri, jam di kiri/atas, judul, badge notifikasi (ikon lonceng kecil), *Smart Context* feedback terakhir (kotak abu `#F9FAFB` tipis di bawah judul), dan tombol lingkaran centang di kanan.
- **Floating Action Button (FAB):** Tombol bulat hitam (`#111827`) dengan ikon `+` putih di kanan bawah.

#### 2. `YouTubeView` (Pengingat Upload)
- **Segmen Filter:** `Mendatang` | `Sudah Tayang`.
- **Kartu Slot Upload:**
  - Header kartu: Badge format (`SHORTS` / `LONG`) + Countdown (`Tayang 4 jam lagi`, berubah merah jika kurang dari 2 jam dan belum siap).
  - Judul Video (`17pt` Semibold).
  - Progress Bar tipis (`4pt` tinggi, `#111827` atau `#10B981` saat 100%) + teks `3/4 persiapan selesai`.
  - Daftar Mini-Checklist interaktif langsung di dalam kartu (bisa langsung dicentang tanpa buka halaman baru).
  - Tombol `Tandai Sudah Tayang` (muncul menonjol saat ceklis selesai, tetap bisa diklik kapan saja, memicu `FeedbackSheetView`).

#### 3. `NotesView` (Catatan Pengingat)
- **Filter Pills:** `Semua`, `Di-pin`, `Ada Pengingat`.
- **Layout:** List kartu bersih (1 kolom agar teks pengingat mudah dibaca).
- **Isi Kartu:** Teks catatan, badge jam pengingat jika aktif (contoh: `🔔 Besok, 09:00`), dan tombol ikon cepat di sudut kanan atas untuk Pin & Alarm.

#### 4. `FeedbackSheetView` (Evaluasi 5 Detik)
- Ditampilkan sebagai `.sheet` dengan `.presentationDetents([.fraction(0.45)])` dan `.presentationCornerRadius(24)`.
- **Header:** `"Aktivitas Selesai"` + nama aktivitas di bawahnya.
- **Status Selector:** 3 tombol sejajar sama lebar: `Lancar` (Hijau saat dipilih), `Cukup` (Kuning/Amber), `Keteteran` (Merah).
- **TextField:** Input catatan 2–3 baris berlatar `#F9FAFB`, border `#E5E7EB`.
- **Action Bar:** Tombol `Lewati` (teks abu) di kiri, tombol penuh `Simpan` (`#111827`, teks putih) di kanan.

#### 5. `ReflectionView` (Refleksi)
- **Weekly Summary Card:** 3 angka metrik sejajar (`Selesai`, `Lancar`, `Upload Tepat Waktu`) dalam 1 kartu putih bersih.
- **Feed Riwayat:** Dikelompokkan per tanggal (`Hari Ini`, `Kemarin`, dst.), menampilkan judul aktivitas, pill status feedback, dan isi catatan evaluasinya.

---

## 4. Micro-Interactions & Haptics (`HapticService.swift`)
- Menandai tugas/ceklis selesai: `UIImpactFeedbackGenerator(style: .medium)` + animasi `.spring(response: 0.3, dampingFraction: 0.75)`.
- Menyimpan feedback: `UINotificationFeedbackGenerator().notificationOccurred(.success)`.
- Menghapus item atau peringatan validasi: `UINotificationFeedbackGenerator().notificationOccurred(.warning)`.
- Perubahan tab atau filter pill: `UISelectionFeedbackGenerator().selectionChanged()`.