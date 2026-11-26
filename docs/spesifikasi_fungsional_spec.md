# 01 — Product & Functional Specification (SPEC)

Dokumen ini menjadi *source of truth* untuk perilaku fitur dan kriteria penerimaan (*acceptance criteria*) yang wajib dipenuhi oleh AI Agent.

---

## 1. Modul 1: Penata Jadwal Harian (`TodayView`)

### Deskripsi
Menampilkan ringkasan hari ini, catatan yang di-*pin*, dan daftar jadwal harian secara kronologis dari pagi hingga malam.

### Functional Requirements
- **FR-1.1:** Menampilkan header tanggal hari ini (format lokal Indonesia, misal: `Kamis, 26 Nov`) dan progres ringkas (`3/7 selesai`).
- **FR-1.2:** Jika ada catatan yang di-*pin*, tampilkan kartu horizontal/ringkas **Pinned Notes** tepat di bawah header.
- **FR-1.3:** Daftar jadwal diurutkan berdasarkan `scheduledDate` (paling awal di atas).
- **FR-1.4:** Setiap kartu jadwal menampilkan:
  - Indikator warna kategori tipis di sisi kiri (`3pt` width): `YouTube` (Merah), `Rutin` (Hitam/Slate), `Pribadi` (Abu gelap).
  - Jam pelaksanaan (menggunakan *tabular numerals*), judul jadwal, dan catatan singkat jika ada.
  - **Smart Context Banner:** Jika pernah ada aktivitas selesai sebelumnya dengan judul atau tag yang sama, tampilkan 1 baris tipis berisi catatan feedback terakhir (contoh: `Feedback terakhir: Siapkan thumbnail lebih awal`).
  - Tombol lingkaran centang untuk menandai selesai.
- **FR-1.5:** Tombol tambah cepat (`+`) membuka form modal untuk menambah jadwal baru dengan input: Judul, Tanggal & Jam, Kategori, Catatan opsional, Pengulangan (*Sekali*, *Harian*, *Mingguan*), dan Opsi Pengingat (*Tepat waktu*, *15 menit sebelumnya*, *30 menit sebelumnya*, *1 jam sebelumnya*).
- **FR-1.6:** Mendukung *swipe action* untuk edit cepat dan hapus jadwal (sekaligus membatalkan notifikasi terkait).

---

## 2. Modul 2: Pengingat Upload YouTube (`YouTubeView`)

### Deskripsi
Ruang khusus untuk memastikan jadwal upload video tidak pernah terlewat dan semua aset tayang sudah siap sebelum jam publikasi.

### Functional Requirements
- **FR-2.1:** Pengguna dapat menambahkan slot upload baru berisi: Judul Video, Format (`Shorts` atau `Long Video`), Tanggal & Jam Tayang (`publishDate`), dan Catatan opsional.
- **FR-2.2:** Setiap slot baru otomatis mendapatkan **Mini-Checklist Pra-Upload** default (dapat diedit/ditambah):
  1. Video sudah render / final
  2. Thumbnail siap
  3. Judul, deskripsi & tag siap
  4. Sudah dijadwalkan di YouTube Studio
- **FR-2.3:** Status slot dihitung otomatis atau dapat diubah: `Draft`, `Proses`, `Siap Upload` (otomatis jika ceklis 100%), dan `Sudah Tayang`.
- **FR-2.4:** Kartu menampilkan hitung mundur waktu menuju jam tayang (contoh: `Tayang dalam 3 jam 20 menit` atau `Lewat jadwal`).
- **FR-2.5 (Aturan Anti-Teledor):**
  - Sistem menjadwalkan 2 notifikasi otomatis:
    1. **Peringatan Persiapan (H-2 Jam):** Jika saat pemicu dibuat ceklis belum 100%, notifikasi berbunyi: *"H-2 Jam Upload: [Judul Video] belum 100% siap. Cek daftar persiapan sekarang."* Jika pengguna menyelesaikan seluruh ceklis sebelum H-2 jam, notifikasi kritis ini otomatis dibatalkan.
    2. **Pengingat Tayang (Tepat Waktu):** *"Waktunya Upload / Cek Tayang: [Judul Video]"*.

---

## 3. Modul 3: Catatan Pengingat (`NotesView`)

### Deskripsi
Tempat mencatat hal-hal penting yang rawan terlupa, berfokus pada keringkasan dan kecepatan mengubah catatan menjadi pengingat.

### Functional Requirements
- **FR-3.1:** Filter tab mini di bagian atas: `Semua`, `Di-pin`, `Ada Pengingat`.
- **FR-3.2:** Input catatan terdiri dari: Judul (opsional), Isi Catatan (wajib), Toggle `Pin ke Hari Ini`, dan Toggle `Pasang Pengingat` (membuka Date & Time picker).
- **FR-3.3:** Setiap kartu catatan memiliki tombol cepat untuk toggle *Pin* dan toggle/edit *Alarm Pengingat*.
- **FR-3.4:** Jika pengingat diaktifkan, sistem langsung mendaftarkan notifikasi lokal ke iOS.

---

## 4. Modul 4: Feedback Pasca-Aktivitas & Refleksi (`FeedbackSheetView` & `ReflectionView`)

### Deskripsi
Siklus evaluasi 5 detik untuk mencatat kendala atau hal baik setelah menyelesaikan aktivitas, agar tidak mengulangi keteledoran yang sama.

### Functional Requirements
- **FR-4.1:** Saat pengguna menandai `ScheduleItem` atau `YouTubeSlot` sebagai **Selesai**, aplikasi memunculkan *Bottom Sheet* (`FeedbackSheetView`) dengan detent medium.
- **FR-4.2:** Isi `FeedbackSheetView`:
  - 3 pilihan status (*segmented pills*): `Lancar`, `Cukup`, `Keteteran`.
  - Kolom teks singkat (*placeholder*: *"Ada kendala atau catatan buat nanti?"*).
  - Tombol primer `Simpan Feedback` dan tombol sekunder `Lewati` (tetap menandai tugas selesai tanpa memaksa mengisi).
- **FR-4.3:** Tab `Refleksi` menampilkan:
  - Kartu statistik ringkas 7 hari terakhir: Total aktivitas selesai, rasio `Lancar`, dan jumlah video YouTube tepat waktu.
  - Riwayat kronologis aktivitas selesai beserta badge status dan teks feedback-nya.
  - Opsi edit catatan feedback yang sudah tersimpan.

---

## 5. Modul 5: Notifikasi Interaktif iOS

### Functional Requirements
- **FR-5.1:** Aplikasi meminta izin notifikasi secara sopan saat pertama kali dibuka (atau melalui banner halus di `TodayView` jika belum diizinkan).
- **FR-5.2:** Notifikasi mendukung `UNNotificationCategory` dengan 2 tombol aksi:
  - `Tandai Selesai` (`MARK_DONE`): Memperbarui status item menjadi selesai.
  - `Tunda 15 Menit` (`SNOOZE_15M`): Menjadwalkan ulang notifikasi 15 menit dari waktu klik.
- **FR-5.3:** Mengetuk notifikasi akan membuka aplikasi langsung ke tab yang relevan (`Hari Ini`, `YouTube`, atau `Catatan`).

---

## 6. Edge Cases Wajib Ditangani AI Agent
- **Izin Notifikasi Ditolak:** Jangan crash; tampilkan banner informatif dengan tombol pintasan ke `UIApplication.openSettingsURLString`.
- **Tanggal di Masa Lalu:** Jangan menjadwalkan notifikasi lokal jika tanggal pemicu sudah lewat dari `Date.now`.
- **Aktivitas Kosong (*Empty State*):** Setiap tab harus memiliki tampilan kosong yang rapi, minimalist, dan menyertakan tombol ajakan (*CTA*) langsung.
- **Perubahan Jadwal:** Setiap kali jadwal diedit atau dihapus, notifikasi lama dengan ID terkait wajib dihapus terlebih dahulu sebelum mendaftarkan yang baru agar tidak terjadi notifikasi ganda.