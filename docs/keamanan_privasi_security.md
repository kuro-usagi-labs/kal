# 06 — Security & Privacy Guidelines

Meskipun Kala adalah aplikasi lokal (*offline-first*), standar keamanan iOS dan kebersihan pipeline CI/CD tetap wajib diterapkan sejak baris kode pertama.

---

## 1. Keamanan Data Lokal (On-Device Security)
- **iOS Hardware Data Protection:** Pastikan penyimpanan database SwiftData terlindungi oleh enkripsi bawaan iOS (`NSFileProtectionComplete` atau default sandbox protection). Aplikasi tidak boleh mengekspor database mentah ke direktori publik yang tidak terenkripsi tanpa tindakan eksplisit dari pengguna.
- **Zero Telemetry & Zero Analytics SDK:** Dilarang keras menambahkan SDK pelacakan pihak ketiga (Firebase Analytics, Mixpanel, Facebook SDK, dsb.). Data jadwal hidup dan catatan pribadi milik pengguna 100% hanya tinggal di perangkat pengguna.
- **Tidak Ada Kredensial Hardcoded:** Dilarang menyimpan API key, token, atau secret apa pun di dalam kode sumber Swift atau `Info.plist`.

---

## 2. Apple Privacy Compliance (`PrivacyInfo.xcprivacy`)
Sejak 2024, Apple mewajibkan Privacy Manifest untuk aplikasi iOS modern. AI Agent wajib menyertakan file `Resources/PrivacyInfo.xcprivacy` yang mendeklarasikan:
- `NSPrivacyTracking`: `false`
- `NSPrivacyTrackingDomains`: `[]`
- `NSPrivacyCollectedDataTypes`: `[]`
- `NSPrivacyAccessedAPITypes`: Hanya daftarkan API *Required Reason* yang benar-benar dipakai (misalnya `NSPrivacyAccessedAPICategoryUserDefaults` dengan alasan `CA92.1` jika memakai `UserDefaults` untuk preferensi ringan seperti onboarding flag).

---

## 3. Keamanan Izin & Notifikasi
- **Principle of Least Privilege:** Aplikasi **HANYA** meminta izin `UserNotifications`. Jangan pernah menambahkan `NSCameraUsageDescription`, `NSLocationWhenInUseUsageDescription`, `NSPhotoLibraryUsageDescription`, atau izin lain yang tidak dibutuhkan fitur inti.
- **Privasi Layar Terkunci:** Notifikasi menggunakan pengaturan privasi preview standar iOS (`When Unlocked` / mengikuti pengaturan sistem pengguna), sehingga isi catatan pribadi tidak bocor jika pengguna mengunci preview notifikasi di pengaturan iPhone.
- **Sanitasi Input Lokal:** Potong (*truncate*) teks yang terlalu panjang sebelum dimasukkan ke `UNMutableNotificationContent.body` (maksimal 200 karakter) dan buang karakter kontrol tak terlihat agar notifikasi tidak terpotong aneh atau gagal dijadwalkan.

---

## 4. Keamanan Pipeline GitHub Actions & Supply Chain
- **Minimalkan Izin Token CI/CD:** Di `.github/workflows/ios-build.yml`, selalu deklarasikan blok `permissions:` seminimal mungkin (contoh: `contents: read` untuk build artifact biasa, atau `contents: write` hanya saat membuat GitHub Release).
- **Pin Versi Actions:** Gunakan versi mayor resmi yang terverifikasi (misal `actions/checkout@v4`, `actions/upload-artifact@v4`).
- **Manajemen Secrets (Jika Nanti Pakai Code Signing):**
  - Sertifikat `.p12`, password sertifikat, dan `.mobileprovision` **DILARANG** di-commit ke repositori.
  - Simpan hanya di **GitHub Repository Secrets** dalam format Base64 dan bersihkan keychain sementara setelah build selesai.
- **`.gitignore` Ketat:** Pastikan `.gitignore` mengecualikan `*.xcodeproj`, `DerivedData/`, `build/`, `*.ipa`, `*.p12`, `*.mobileprovision`, dan `.DS_Store`.