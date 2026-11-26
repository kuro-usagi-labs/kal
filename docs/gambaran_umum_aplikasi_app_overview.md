# 00 — Gambaran Umum Aplikasi: Kala

## 1. Apa yang Akan Dibuat?
**Kala** adalah aplikasi iOS native (*offline-first*) yang berfungsi sebagai **penata hidup harian, pengatur jadwal, pengingat upload YouTube, pencatat cepat, dan jurnal evaluasi pasca-aktivitas**.

Aplikasi ini dirancang khusus untuk mencegah keteledoran dengan membentuk siklus kerja yang tertutup:
**Rencanakan Jadwal → Terima Notifikasi Tepat Waktu → Eksekusi → Isi Feedback Singkat → Gunakan Feedback untuk Jadwal Berikutnya.**

---

## 2. Masalah yang Diselesaikan
1. **Lupa jadwal harian & rutinitas penting** karena pengingat kurang tegas atau tenggelam oleh tampilan aplikasi yang terlalu rumit.
2. **Teledor saat jadwal upload YouTube** (misalnya telat render, lupa membuat thumbnail, atau lupa menjadwalkan tayang).
3. **Catatan pengingat tercecer** dan tidak terhubung langsung dengan alarm/notifikasi.
4. **Kesalahan yang sama terulang terus** karena tidak ada pencatatan evaluasi singkat setelah menyelesaikan suatu aktivitas.

---

## 3. Target Pengguna & Karakteristik
- **Pengguna Tunggal (Personal Productivity App):** Fokus pada kecepatan input, minim klik, dan langsung ke inti.
- **Kreator Konten / YouTuber:** Membutuhkan pengingat upload beserta ceklis persiapan pra-upload.
- **Preferensi Visual:** **Minimalist Modern White**—bersih, lega, berkelas seperti aplikasi bawaan Apple, tanpa iklan dan tanpa elemen visual yang mengganggu fokus.

---

## 4. Pilar Fitur Utama (MVP Scope)
1. **Daily Schedule & Timeline (`Hari Ini`):** Pengatur jadwal harian kronologis dengan pengingat notifikasi berlapis.
2. **YouTube Upload Tracker (`YouTube`):** Jadwal khusus upload konten (Shorts & Video Panjang) dilengkapi ceklis pra-upload dan peringatan kritis H-2 jam jika persiapan belum selesai.
3. **Quick Reminder Notes (`Catatan`):** Catatan ringkas yang bisa di-*pin* ke layar utama dan diubah menjadi pengingat notifikasi dengan 1 ketukan.
4. **Post-Activity Feedback Loop (`Refleksi`):** Popup evaluasi cepat (5 detik) setelah tugas selesai + menampilkan kembali catatan feedback terakhir saat aktivitas serupa dijadwalkan ulang.
5. **Local Interactive Notifications:** Notifikasi native iOS yang mendukung tombol aksi langsung dari layar terkunci (*Selesai* / *Tunda 15 Menit*).

---

## 5. Non-Goals (Di Luar Ruang Lingkup MVP)
Agar AI Agent tetap fokus dan hasil build stabil, fitur berikut **TIDAK** dibuat pada versi awal (v1.0):
- Sistem login, registrasi akun, atau autentikasi pihak ketiga.
- Server backend eksternal atau integrasi langsung YouTube Data API (OAuth).
- Kolaborasi tim / berbagi jadwal antar pengguna.
- Fitur analitik berat, gamifikasi berlebihan (poin/badge/avatar), atau animasi kompleks yang menghambat kecepatan input.