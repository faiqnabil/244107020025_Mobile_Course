# Week 15 — Secure Mobile Development

**Muhammad Faiq Nabil Saputra — 244107020025**  
D4 Teknik Informatika, Politeknik Negeri Malang

Proyek praktikum Minggu 15: **Secure Campus Notes**, aplikasi Flutter yang menerapkan keamanan mobile sebagai properti sistem — dari penyimpanan token, siklus hidup sesi, redaksi log, TLS/certificate pinning, konfigurasi Android, higiene secrets, hingga hardening build release.

## 1. Tujuan dan ruang lingkup

Tujuan praktikum:

- memetakan OWASP Mobile Top 10 (2024) pada aplikasi Flutter;
- menyimpan token di secure storage OS dan mengelola siklus hidupnya (refresh, revoke, logout);
- memisahkan konfigurasi dari secrets dan menjaga higiene repositori;
- menerapkan keamanan komunikasi (HTTPS, certificate pinning, network security config);
- melakukan hardening build release (obfuscation, split debug info, R8/ProGuard, signing);
- melakukan privacy review, data minimization, dan menyusun risk register;
- menggunakan AI sebagai asisten review dengan verifikasi manual yang terdokumentasi.

Ruang lingkup: folder `15-week-15-secure-mobile-development/` (aplikasi Flutter mandiri), kode `lib/`, `test/`, konfigurasi Android, dokumen `docs/`, dan `screenshots/`. **Bukan** backend produksi; backend hanya berupa kontrak `HttpAuthRepository` dan mode demo lokal.

## 2. Ringkasan hasil

| Area | Implementasi | Bukti |
| --- | --- | --- |
| **Secure storage** | `SecureTokenStore` membungkus `flutter_secure_storage 11.2.0` dengan `AndroidOptions()` (RSA-OAEP + AES-GCM, opsi 11.x) dan `IOSOptions(first_unlock_this_device)`; tidak ada `SharedPreferences` | `lib/security/secure_token_store.dart`, `test/secure_token_store_test.dart`, test statis |
| **Siklus hidup token** | `SessionController`: restore token valid, tolak token parsial, refresh merotasi token, refresh gagal membersihkan storage, logout revoke + `clear()` di `finally` | `lib/data/session_controller.dart`, `test/session_controller_test.dart` (9 test) |
| **Redaksi log & PII** | `SafeLogger` debug-only + `LogSanitizer` (JWT, Bearer, password/secret/api_key, email, NIK, no. HP, query sensitif); token hanya tampil sebagai `*** (n karakter)` | `lib/security/log_sanitizer.dart`, `lib/security/safe_logger.dart`, `test/log_sanitizer_test.dart` (7 test) |
| **Komunikasi & pinning** | `buildPinnedDio`: `SecurityContext(withTrustedRoots: false)` + CA aset + `badCertificateCallback` selalu `false`; `AppConfig` menolak URL non-HTTPS; `network_security_config.xml` menolak cleartext & CA pengguna | `lib/data/pinned_dio.dart`, `test/pinned_dio_test.dart` (3 test, termasuk uji negatif CA tidak dipin) |
| **Hardening Android** | `allowBackup=false`, `fullBackupContent=false`, `usesCleartextTraffic=false`, `networkSecurityConfig`, `FLAG_SECURE` di `MainActivity`, permission hanya `INTERNET` | `android/app/src/main/AndroidManifest.xml`, `res/xml/network_security_config.xml`, `MainActivity.kt`, test statis |
| **Secrets & higiene repo** | `API_BASE_URL`/`USE_DEMO_BACKEND` lewat `--dart-define`; `.gitignore` mengabaikan `.env*`, `key.properties`, `*.jks`, `*.keystore`; CI secret scan | `lib/config/app_config.dart`, `.gitignore`, `config/dart_define.example.json`, `.github/workflows/security-ci.yml` (root monorepo) |
| **Hardening build release** | `--obfuscate --split-debug-info=build/symbols`, `isMinifyEnabled`, `isShrinkResources`, `proguard-rules.pro`, signing release dari `android/key.properties` bila tersedia | `android/app/build.gradle.kts`, `android/app/proguard-rules.pro`, `docs/evidence/verification.md` |
| **Privasi** | Inventaris data, klasifikasi, data minimization, retensi, log/screenshot/clipboard | `docs/privacy-review.md` |
| **Threat model & risk register** | 8 aset, aktor, jalur serangan, kontrol; risiko sisa & keputusan menerima risiko | `docs/threat-model.md`, `docs/risk-register.md` |
| **AI review & refactor** | Prompt, konteks tersamarkan, temuan AI, koreksi manual (mis. `encryptedSharedPreferences` tidak ada di v11.2.0), refactoring challenge | `docs/ai-review.md` |
| **Mini project** | Security review skenario Klinik Kampus: 3 aset kritis, 2 kontrol wajib, 2 risiko diterima, rencana 1 sprint, trade-off | `docs/mini-project.md` |

**Perbaikan nyata yang dilakukan (minimal 3):**

1. Menambahkan penyimpanan token aman (`SecureTokenStore`) dan abstraksi `TokenStore` yang dapat diuji — sebelumnya starter project tidak memiliki mekanisme token sama sekali.
2. Menambahkan manajemen siklus hidup sesi (rotasi refresh token, pembersihan saat gagal/logout, revoke ke server).
3. Menambahkan logger aman + sanitizer PII/token; sebelumnya tidak ada redaksi log dan project starter belum memiliki logging aman.
4. Memperkeras konfigurasi Android (sebelumnya default `flutter create` membiarkan backup/cleartext dan tidak memiliki network security config maupun `FLAG_SECURE`).
5. Menambahkan certificate pinning Dio dengan CA aset dan uji negatif sertifikat tidak dikenal.
6. Memperkeras build release: R8/ProGuard, obfuscation, split debug info, dan dukungan signing release dari `key.properties`.
7. Menambahkan higiene secrets (`.gitignore`, validasi HTTPS, CI secret scan) dan dokumentasi privasi/threat model/risk register.

## 3. Struktur folder

```text
15-week-15-secure-mobile-development/
├── README.md
├── pubspec.yaml / pubspec.lock
├── config/
│   └── dart_define.example.json
├── assets/certs/demo_api_ca.pem
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── config/app_config.dart
│   ├── data/
│   │   ├── auth_repository.dart
│   │   ├── pinned_dio.dart
│   │   └── session_controller.dart
│   ├── pages/
│   │   ├── home_page.dart
│   │   └── login_page.dart
│   └── security/
│       ├── log_sanitizer.dart
│       ├── safe_logger.dart
│       └── secure_token_store.dart
├── test/
│   ├── log_sanitizer_test.dart
│   ├── secure_token_store_test.dart
│   ├── session_controller_test.dart
│   ├── pinned_dio_test.dart
│   ├── config_and_android_hardening_test.dart
│   ├── widget_test.dart
│   ├── capture_screenshots_test.dart
│   ├── fixtures/ (sertifikat server HTTPS lokal + CA pembanding)
│   └── support/fakes.dart
├── android/
│   ├── app/build.gradle.kts
│   ├── app/proguard-rules.pro
│   └── app/src/main/
│       ├── AndroidManifest.xml
│       ├── kotlin/id/polinema/jti/secure_campus_notes/MainActivity.kt
│       └── res/xml/network_security_config.xml
├── docs/
│   ├── threat-model.md
│   ├── security-review.md
│   ├── privacy-review.md
│   ├── risk-register.md
│   ├── ai-review.md
│   ├── mini-project.md
│   └── evidence/ (output nyata format, analyze, test, pub, build, apk)
├── screenshots/
│   ├── 01-login.png
│   └── 02-dashboard.png
└── .github/workflows/security-ci.yml   (salinan cermin; workflow aktif ada di root)
```

> **Catatan CI:** GitHub Actions hanya membaca workflow dari `.github/workflows/` di root repositori. Workflow yang benar-benar dieksekusi adalah [`../.github/workflows/security-ci.yml`](../.github/workflows/security-ci.yml) dengan `working-directory: 15-week-15-secure-mobile-development`; berkas di dalam folder minggu ini hanya salinan dokumentasi.

## 4. Menjalankan pemeriksaan

Dari folder `15-week-15-secure-mobile-development`:

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test
```

Hasil aktual yang dijalankan pada 2026-12-16:

- `dart format --output=none --set-exit-if-changed .` → 19 file, 0 berubah.
- `flutter analyze --fatal-infos` → `No issues found!`.
- `flutter test --reporter expanded` → **33 test lulus** (`+33: All tests passed!`).
- `grep -RIn ... lib` → hanya nama field/komentar/regex, tidak ada secret (diverifikasi manual).
- `flutter pub outdated` → 9 paket memiliki versi lebih baru; versi utama terkunci dan dipantau (lihat `docs/evidence/pub-outdated.txt`).
- `flutter build apk --release --obfuscate --split-debug-info=build/symbols` → sukses, 44.2 MB.
- `flutter build appbundle --release --obfuscate --split-debug-info=build/symbols` → sukses, 43.5 MB.

Bukti lengkap: `docs/evidence/verification.md` beserta file `.txt` di `docs/evidence/`.

## 5. Menjalankan aplikasi

Mode demo lokal (default, tanpa backend):

```bash
flutter run
```

Mode HTTP dengan pinning (saat backend HTTPS tersedia):

```bash
flutter run \
  --dart-define=USE_DEMO_BACKEND=false \
  --dart-define=API_BASE_URL=https://api.example.ac.id
```

Build release:

```bash
flutter build appbundle --release \
  --obfuscate \
  --split-debug-info=build/symbols \
  --dart-define=API_BASE_URL=https://api.example.ac.id \
  --dart-define=USE_DEMO_BACKEND=false
```

**Jangan** menaruh API key/password di `--dart-define` atau kode Dart: nilai tersebut ikut terkompilasi ke binary. Gunakan backend perantara/secret manager server. Untuk signing release, siapkan `android/key.properties` (di-ignore Git) dan keystore di luar repo.

## 6. Screenshot bukti

| Login | Dashboard setelah refresh |
| :---: | :---: |
| ![Login](screenshots/01-login.png) | ![Dashboard](screenshots/02-dashboard.png) |

Kedua gambar dihasilkan oleh `test/capture_screenshots_test.dart` (render widget Flutter dengan font Roboto), bukan klaim tangkapan perangkat fisik. Data yang tampil sintetis: token hanya `*** (29 karakter)` dan contoh log sudah `[REDACTED]`/`[EMAIL]`.

## 7. Batasan lingkungan dan kejujuran bukti

- **Tidak ada perangkat/emulator Android terhubung**, sehingga perintah demo `adb shell run-as ... ls shared_prefs` / `cat shared_prefs/FlutterSharedPreferences.xml` **tidak dijalankan**. Alternatif yang benar-benar dijalankan: unit test `SecureTokenStore` dengan mock platform resmi paket, test statis manifest/network config/`FLAG_SECURE`, test pinning HTTPS lokal, dan widget test + screenshot. Langkah perangkat ada di `docs/risk-register.md` R-03.
- **Backend produksi, keystore release, dan CA produksi tidak tersedia.** Build release lokal memakai fallback debug signing (terbukti dari `apksigner`: `CN=Android Debug`) dan CA demo; keduanya dicatat sebagai risiko R-01/R-02 dan tidak boleh dipakai untuk distribusi nyata.
- **Tidak ada klaim pengujian ke dashboard/Play Console/layanan eksternal** yang tidak dilakukan.

## 8. Refleksi

1. **Risiko keamanan paling berdampak:** kebocoran token sesi lewat penyimpanan/log dan MITM pada komunikasi API. Pada aplikasi kampus, token membuka akses ke data akademik/pribadi; karena itu prioritas utama adalah secure storage, redaksi log, TLS/pinning, dan pembersihan token saat logout/refresh gagal.
2. **Kontrol yang belum ada dan prioritas:** sebelum hardening, starter project belum memiliki penyimpanan token aman, redaksi log, pinning, maupun konfigurasi Android yang membatasi backup/cleartext. Prioritas diberikan pada kontrol yang melindungi aset paling kritis dan dapat diverifikasi otomatis terlebih dahulu (storage, lifecycle, log, TLS/Android config); signing/backend/device test ditandai sebagai risiko terbuka.
3. **Bagian hasil AI yang ditolak:** rekomendasi `AndroidOptions(encryptedSharedPreferences: true)` ditolak karena opsi itu sudah dihapus di `flutter_secure_storage 11.2.0` (diverifikasi dari source paket); solusi `badCertificateCallback => true` untuk debug ditolak karena membatalkan TLS; pinning leaf certificate diganti CA dengan rencana rotasi. Detail ada di `docs/ai-review.md`.
4. **Risiko sisa yang diterima:** obfuscation bukan enkripsi (R-06), kontrol screenshot baru Android (R-07), mode demo lokal dengan token sintetis (R-05), dan pemantauan dependensi (R-08). Risiko terbuka yang wajib ditutup sebelum produksi: CA produksi (R-01), signing release (R-02), uji perangkat (R-03), dan kontrol otorisasi/rate limit/revoke di backend (R-04).
