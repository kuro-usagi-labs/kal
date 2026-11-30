# Kala — Penata Hidup Harian (iOS)

**Kala** adalah aplikasi iOS native (*offline-first*, iOS 17.0+) yang dibangun dengan **SwiftUI, SwiftData, dan Swift Charts**.

## Fitur Utama
- **Hari Ini & Kalender Mingguan (`TodayView`):** Strip kalender 7 hari interaktif, pencarian & filter kategori, seksi jadwal terlewat, Pinned Notes interaktif, pengingat notifikasi berlapis, *Smart Context* feedback terakhir, dan tombol **Mode Fokus**.
- **Mode Fokus / Pomodoro (`FocusTimerSheet`):** Timer 15/25/45/60 menit dengan *progress ring* animatif, notifikasi otomatis saat selesai, dan alur langsung ke evaluasi pasca-aktivitas.
- **YouTube multi-channel** mendukung profil channel, pencarian, filter antrean dan video tayang, ceklis Shorts dan Long Video, salin metadata, dan pengingat persiapan H-2 jam. Rutinitas upload menyediakan template bersama untuk mengisi tujuh hari jadwal pada channel yang dipilih.
- **Tujuan** memuat target tabungan rupiah dengan tenggat opsional, progres, sisa nominal, dan riwayat setoran. Wishlist bisa dicentang atau dibuka kembali, dicari menurut nama atau kategori, serta dilengkapi estimasi biaya, tautan, dan catatan.
- **Catatan Pengingat (`NotesView`):** Catatan ringkas dengan filter, pin ke layar utama, dan alarm notifikasi lokal.
- **Refleksi & Grafik Tren (`ReflectionView`):** Grafik **Swift Charts** (7 & 30 hari), pelacak *streak* harian, ringkasan metrik, filter status, dan evaluasi 5 detik.
- **Pengaturan dan backup JSON** menyediakan pilihan tema, target upload mingguan, serta pengingat pagi dan malam. Ekspor dan impor melalui Apple Files juga mencakup channel, target tabungan, setoran, dan wishlist.

Mulai dari **YouTube → Kelola** untuk membuat profil channel. Jadwal lama tampil di **Tanpa Channel** dan bisa dipindahkan dari layar edit. Kala mencatat jadwal dan status tayang secara lokal. Status tayang diperbarui secara manual melalui aplikasi atau aksi notifikasi saat jadwal tayang.

Layar **Hari Ini** menampilkan pintasan ke jadwal upload berikutnya dan target tabungan aktif.

## Verifikasi di Xcode

Di Mac, jalankan `xcodegen generate`, buka `KalaApp.xcodeproj`, lalu pilih skema **KalaApp** dan jalankan **Product → Test** pada simulator iPhone. Tes mencakup pembukaan penyimpanan lama, penyimpanan tabungan dan wishlist, kompatibilitas backup JSON, serta validasi nominal rupiah.

## Build IPA

Workflow **Build iOS IPA (Kala)** di GitHub Actions menghasilkan artefak **`Kala-iOS-Unsigned-IPA`** untuk perubahan yang sudah di-push ke `main` atau diajukan melalui pull request ke `main`. Unduh artefak untuk mengambil `Kala-unsigned.ipa`, lalu pasang dengan alat sideload yang kamu gunakan.
