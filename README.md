# Kala v2.0 — Penata Hidup Harian & Pengingat Upload YouTube (iOS)

**Kala v2.0** adalah aplikasi iOS native (*offline-first*, iOS 17.0+) yang dibangun dengan **SwiftUI + SwiftData + Swift Charts** tanpa library pihak ketiga (*zero third-party dependencies*) dan 100% ikon SF Symbols.

## Fitur Utama v2.0
- **Hari Ini & Kalender Mingguan (`TodayView`):** Strip kalender 7 hari interaktif, pencarian & filter kategori, seksi jadwal terlewat, Pinned Notes interaktif, pengingat notifikasi berlapis, *Smart Context* feedback terakhir, dan tombol **Mode Fokus**.
- **Mode Fokus / Pomodoro (`FocusTimerSheet`):** Timer 15/25/45/60 menit dengan *progress ring* animatif, notifikasi otomatis saat selesai, dan alur langsung ke evaluasi pasca-aktivitas.
- **YouTube Studio Hub (`YouTubeView`):** Pelacak target & *upload streak* mingguan, template ceklis terpisah untuk **Shorts** dan **Long Video**, tombol **Salin satu ketukan** untuk Judul, Hook, Deskripsi, dan Tag, serta peringatan kritis H-2 jam (*Time Sensitive*).
- **Catatan Pengingat (`NotesView`):** Catatan ringkas dengan filter, pin ke layar utama, dan alarm notifikasi lokal.
- **Refleksi & Grafik Tren (`ReflectionView`):** Grafik **Swift Charts** (7 & 30 hari), pelacak *streak* harian, ringkasan metrik, filter status, dan evaluasi 5 detik.
- **Pengaturan & Backup JSON (`SettingsView`):** Pilihan tema (**Terang / Gelap / Sistem**), target upload mingguan, pengingat rutin **Briefing Pagi & Refleksi Malam**, serta **Ekspor / Impor JSON** via Apple Files agar data aman saat *re-sign* IPA.

## Cara Push ke GitHub & Build Unsigned IPA
```bash
cd KalaApp
git init
git config user.name "kuro-usagi-labs"
git config user.email "kusagi.gf@gmail.com"
git branch -M main
git add .
git commit -m "feat: release Kala iOS v2.0"
git remote add origin https://github.com/kuro-usagi-labs/kal.git
git push -u origin main
```
Buka tab **Actions** di repositori GitHub untuk mengunduh artifact **`Kala-iOS-Unsigned-IPA`**, lalu pasang `Kala-unsigned.ipa` ke iPhone lewat **Sideloadly**, **AltStore**, atau **SideStore**.
