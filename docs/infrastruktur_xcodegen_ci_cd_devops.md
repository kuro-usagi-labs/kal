# 07 — Infrastruktur, Build System & DevOps (GitHub Actions)

Dokumen ini memastikan AI Agent dapat membangun proyek iOS yang **100% bisa di-compile otomatis di GitHub Actions** tanpa membutuhkan komputer Mac lokal saat pengembangan.

---

## 1. Mengapa Menggunakan `XcodeGen`?
File `.xcodeproj/project.pbxproj` memiliki format rumit berbasis hash UUID yang sangat rentan korup jika diedit langsung oleh AI Agent.
Dengan **XcodeGen**, AI Agent cukup menjaga satu file deklaratif `project.yml` dan menulis file `.swift` di folder `Sources/`. GitHub Actions akan men-generate `KalaApp.xcodeproj` secara bersih di setiap proses build.

---

## 2. Konfigurasi `project.yml` (Blueprint Wajib)

AI Agent wajib membuat file `project.yml` di root repositori dengan struktur berikut:

~~~yaml
name: KalaApp
options:
  bundleIdPrefix: com.kala
  deploymentTarget:
    iOS: "17.0"
  xcodeVersion: "16.0"
  generateEmptyDirectories: true

settings:
  base:
    SWIFT_VERSION: "5.9"
    TARGETED_DEVICE_FAMILY: "1" # iPhone only
    MARKETING_VERSION: "1.0.0"
    CURRENT_PROJECT_VERSION: "1"
    GENERATE_INFOPLIST_FILE: NO

targets:
  KalaApp:
    type: application
    platform: iOS
    deploymentTarget: "17.0"
    sources:
      - path: Sources
      - path: Resources
        excludes:
          - "Info.plist"
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.kala.lifeorganizer
        PRODUCT_NAME: Kala
        INFOPLIST_FILE: Resources/Info.plist
        ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
        CODE_SIGN_STYLE: Manual
        CODE_SIGNING_ALLOWED: NO
        CODE_SIGNING_REQUIRED: NO
        CODE_SIGN_IDENTITY: ""
        ENABLE_BITCODE: NO
~~~

> **Catatan `Resources/Info.plist`:** Wajib menyertakan `CFBundleDisplayName` = `Kala`, `UILaunchScreen` (dictionary kosong agar full-screen native iOS modern), dan `UISupportedInterfaceOrientations` = `UIInterfaceOrientationPortrait`.

---

## 3. Pipeline GitHub Actions (`.github/workflows/ios-build.yml`)

Pipeline ini dirancang untuk menghasilkan **Unsigned `.ipa`** yang siap dipasang ke iPhone melalui **AltStore, SideStore, Sideloadly, atau LiveContainer**, tanpa memerlukan akun Apple Developer berbayar ($99/tahun).

~~~yaml
name: Build iOS IPA (Kala)

on:
  push:
    branches: [ main ]
  pull_request:
    branches: [ main ]
  workflow_dispatch:

permissions:
  contents: read

jobs:
  build-ios:
    name: Generate & Build Unsigned IPA
    runs-on: macos-15

    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Select latest Xcode
        run: |
          sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
          xcodebuild -version

      - name: Install XcodeGen
        run: brew install xcodegen

      - name: Generate Xcode Project
        run: xcodegen generate

      - name: Build iOS Application (Unsigned)
        run: |
          xcodebuild clean build \
            -project KalaApp.xcodeproj \
            -scheme KalaApp \
            -configuration Release \
            -destination 'generic/platform=iOS' \
            -derivedDataPath build/DerivedData \
            CODE_SIGN_IDENTITY="" \
            CODE_SIGNING_REQUIRED=NO \
            CODE_SIGNING_ALLOWED=NO

      - name: Package Unsigned IPA
        run: |
          APP_PATH="build/DerivedData/Build/Products/Release-iphoneos/Kala.app"
          mkdir -p build/Payload
          cp -R "$APP_PATH" build/Payload/
          cd build
          zip -r Kala-unsigned.ipa Payload
          ls -lh Kala-unsigned.ipa

      - name: Upload IPA Artifact
        uses: actions/upload-artifact@v4
        with:
          name: Kala-iOS-Unsigned-IPA
          path: build/Kala-unsigned.ipa
          retention-days: 14
~~~

---

## 4. Alur Instalasi ke iPhone (Sideloading)
1. Buka tab **Actions** di repositori GitHub setelah commit masuk ke `main`.
2. Unduh artifact `Kala-iOS-Unsigned-IPA` dan ekstrak file `Kala-unsigned.ipa`.
3. Install ke iPhone menggunakan salah satu cara:
   - **Sideloadly (Windows PC + kabel USB):** Drag & drop `Kala-unsigned.ipa`, login Apple ID gratis, klik Start.
   - **AltStore / SideStore:** Kirim `.ipa` ke iPhone lalu buka via aplikasi AltStore/SideStore.
4. Di iPhone, buka **Settings → General → VPN & Device Management**, lalu pilih **Trust** pada profil developer Apple ID kamu.

---

## 5. Quality Gate & Checklist Sebelum Commit (Untuk AI Agent)
Sebelum menyelesaikan tugas atau membuat pull request, AI Agent wajib memverifikasi:
1. Semua file `.swift` berada di bawah `Sources/` dan tidak ada file duplikat dengan nama struct/class yang bentrok.
2. `Resources/Assets.xcassets/AppIcon.appiconset/Contents.json` dan `Resources/Info.plist` valid secara sintaks.
3. Tidak ada penggunaan API macOS-only atau API deprecated yang gagal di iOS 17 SDK.
4. Setiap `@Model` SwiftData didaftarkan di `ModelContainer` di `KalaApp.swift`.
5. Build GitHub Actions (`ios-build.yml`) berstatus **hijau (Success)** dan menghasilkan artifact `Kala-unsigned.ipa`.