# Security Review — Secure Campus Notes (Minggu 15)

**Tanggal:** 2026-12-16  
**Reviewer:** Muhammad Faiq Nabil Saputra (244107020025)  
**Objek review:** seluruh isi `15-week-15-secure-mobile-development/` — kode Dart di `lib/`, konfigurasi Android, `pubspec.yaml`/`pubspec.lock`, `.gitignore`, dan dokumen pendukung.  
**Lingkungan:** Windows, Flutter 3.47.2 stable, Dart 3.13.2. Perangkat/emulator Android tidak terhubung; backend produksi dan keystore release tidak tersedia.

## 1. Metode review

1. **Inventaris:** mendata aset, endpoint (kontrak login/refresh/logout), data lokal, permission, dan dependensi.
2. **Review statis:** membaca kode Dart, `AndroidManifest.xml`, `network_security_config.xml`, `MainActivity.kt`, `build.gradle.kts`, `.gitignore`; menjalankan analyzer, grep pola sensitif, dan secret pattern scan.
3. **Uji otomatis/negatif:** unit test, widget test, test pinning HTTPS lokal positif/negatif, test statis konfigurasi.
4. **Hardening:** memperbaiki temuan prioritas tinggi (secure storage, siklus token, redaksi log, TLS/pinning, konfigurasi Android, build release).
5. **Uji ulang:** format, analyze, test, build release, dan verifikasi bukti. Hasil lengkap dicatat di bagian 5 dan `docs/evidence/`.

## 2. Ringkasan temuan

| ID | Temuan | Kategori OWASP Mobile Top 10 (2024) | Severity | Status |
| --- | --- | --- | :---: | :---: |
| SEC-001 | Starter project belum memiliki penyimpanan token aman; token berisiko disimpan di SharedPreferences/file biasa | M1, M9, M10 | Tinggi | **Diperbaiki** |
| SEC-002 | Belum ada siklus hidup token: refresh gagal/logout berisiko meninggalkan token lokal atau tidak mencabut sesi server | M3, M1 | Tinggi | **Diperbaiki** |
| SEC-003 | Tidak ada redaksi log; token/PII berisiko tercetak lewat log debug | M1, M6 | Tinggi | **Diperbaiki** |
| SEC-004 | Konfigurasi Android default: `allowBackup` tidak dimatikan, cleartext tidak ditolak, tidak ada network security config | M8, M5, M6 | Tinggi | **Diperbaiki** |
| SEC-005 | Screenshot/screen recording layar aplikasi tidak dicegah | M6, M8 | Sedang | **Diperbaiki** |
| SEC-006 | Belum ada certificate pinning; TLS bergantung trust store sistem dan Dio belum dikonfigurasi | M5 | Tinggi | **Diperbaiki** |
| SEC-007 | Build release belum diobfuscate, belum ada R8/ProGuard, dan signing masih fallback debug | M7, M8 | Sedang | **Diperbaiki sebagian** (signing menunggu keystore) |
| SEC-008 | Secrets/config hygiene: belum ada `.gitignore` rahasia, belum ada validasi HTTPS, belum ada secret scan | M1, M8, M2 | Sedang | **Diperbaiki** |
| SEC-009 | Privasi/log/screenshot/clipboard belum terdokumentasi dan belum ada data minimization | M6 | Sedang | **Diperbaiki** |
| SEC-010 | Dependensi memiliki versi lebih baru dan belum ada audit CI | M2 | Rendah | **Diterima/dipantau** |

## 3. Detail temuan dan bukti sebelum/sesudah

### SEC-001 — Token belum disimpan di secure storage

- **Temuan:** proyek awal (`flutter create`) belum memiliki mekanisme autentikasi/token; pola berisiko adalah `SharedPreferences`/file JSON yang dapat dibaca pada perangkat root atau backup. Tidak ada `shared_preferences` pada dependensi final.
- **Bukti sebelum:** starter `pubspec.yaml` hanya berisi `flutter`, `cupertino_icons`, `flutter_lints`; tidak ada `TokenStore`. Antipola ada di prompt review AI (`docs/ai-review.md`).
- **Perbaikan sesudah:**
  - `lib/security/secure_token_store.dart`: `TokenStore` (interface) + `SecureTokenStore` memakai `flutter_secure_storage 11.2.0`; `AndroidOptions(resetOnError: true, migrateOnAlgorithmChange: true, preferencesKeyPrefix: 'secure_campus_notes')` dan `IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device)`.
  - Catatan versi: opsi `encryptedSharedPreferences: true` dari contoh modul sudah dihapus di 11.2.0; default baru memakai RSA-OAEP + AES-GCM (diverifikasi dari README/source paket di pub cache).
  - `clear()` hanya menghapus `access_token` dan `refresh_token` agar tidak menghapus preferensi non-sensitif lain.
- **Verifikasi:** `test/secure_token_store_test.dart` (3 test lulus); `config_and_android_hardening_test.dart` memastikan tidak ada import `shared_preferences` di `lib/`.
- **Dampak jika tidak diperbaiki:** pencurian sesi pada perangkat root/backup.

### SEC-002 — Siklus hidup token belum dikelola

- **Temuan:** belum ada handling 401/refresh, rotasi refresh token, revoke saat logout, atau pembersihan token parsial.
- **Perbaikan sesudah:** `lib/data/session_controller.dart`:
  - `restoreSession()` menolak token parsial/kosong dan membersihkan storage.
  - `login()` memvalidasi email/kata sandi, tidak menyimpan password, menyimpan token lewat `TokenStore`.
  - `refreshSession()` merotasi access + refresh token; jika refresh gagal/missing, token lokal dihapus dan sesi berakhir.
  - `logout()` memanggil `revoke` ke server dan **selalu** memanggil `clear()` di blok `finally` meskipun revoke gagal.
  - Token hanya ditampilkan sebagai `*** (n karakter)` lewat `LogSanitizer.redactToken`.
- **Bukti:** 9 test di `test/session_controller_test.dart` lulus, termasuk skenario refresh gagal, refresh tanpa token, logout sukses, dan logout saat revoke gagal.
- **Dampak jika tidak diperbaiki:** sesi lama tetap aktif di server atau token tertinggal di perangkat setelah logout.

### SEC-003 — Log berpotensi membocorkan token/PII

- **Temuan:** starter tidak memiliki logger aman; pemakaian `print`/`debugPrint` pada build release berisiko membocorkan token, email, NIK, nomor HP, atau URL bertanda tangan.
- **Perbaikan sesudah:**
  - `lib/security/log_sanitizer.dart`: `sanitize`, `sanitizeField`, `sanitizeMap`, `redactToken`; menyamarkan JWT, Bearer, pasangan `password/token/secret/api_key`, email, NIK 16 digit, nomor HP Indonesia, dan query sensitif.
  - `lib/security/safe_logger.dart`: hanya aktif jika `enabled` (default `kDebugMode`), memakai `LogSanitizer`, dan mendukung sink untuk test.
  - `lib/pages/home_page.dart` hanya menampilkan panjang token dan contoh log tersanitasi.
- **Verifikasi:** 7 test di `test/log_sanitizer_test.dart` lulus; test statis menolak `print(` di `lib/`; test session memastikan log tidak memuat email/token/password mentah.
- **Dampak jika tidak diperbaiki:** kebocoran kredensial/PII ke logcat, crash report, atau log yang dibagikan ke AI.

### SEC-004 — Konfigurasi Android default membuka backup/cleartext

- **Bukti sebelum (default `flutter create`):**
  ```xml
  <application
      android:label="secure_campus_notes"
      android:name="${applicationName}"
      android:icon="@mipmap/ic_launcher">
  ```
  Tidak ada `allowBackup`, `usesCleartextTraffic`, maupun `networkSecurityConfig`; tidak ada `res/xml/network_security_config.xml`.
- **Perbaikan sesudah:**
  ```xml
  <uses-permission android:name="android.permission.INTERNET"/>
  <application
      android:label="Secure Campus Notes"
      android:name="${applicationName}"
      android:icon="@mipmap/ic_launcher"
      android:allowBackup="false"
      android:fullBackupContent="false"
      android:usesCleartextTraffic="false"
      android:networkSecurityConfig="@xml/network_security_config">
  ```
  `android/app/src/main/res/xml/network_security_config.xml` menetapkan `cleartextTrafficPermitted="false"` dan hanya `<certificates src="system" />` (tanpa CA pengguna).
- **Verifikasi:** 2 test statis di `test/config_and_android_hardening_test.dart` lulus; permission hanya `INTERNET` (tidak ada permission sensitif berlebih).

### SEC-005 — Screenshot tidak dicegah

- **Bukti sebelum:** `MainActivity.kt` default hanya `class MainActivity : FlutterActivity()`.
- **Perbaikan sesudah:** `android/app/src/main/kotlin/id/polinema/jti/secure_campus_notes/MainActivity.kt` memanggil `window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)` di `onCreate`.
- **Verifikasi:** test statis `MainActivity mengaktifkan FLAG_SECURE` lulus. Batasan: hanya Android; iOS dicatat di risk register R-07.

### SEC-006 — Certificate pinning belum ada

- **Temuan:** Dio default memakai trust store sistem; MITM dengan CA yang dipercaya sistem (mis. CA pengguna di perangkat) dapat lolos.
- **Perbaikan sesudah:**
  - `lib/data/pinned_dio.dart`: `SecurityContext(withTrustedRoots: false)..setTrustedCertificatesBytes(pinnedCaBytes)`, `IOHttpClientAdapter`, `badCertificateCallback = (_, _, _) => false`.
  - `lib/config/app_config.dart`: `API_BASE_URL` dari `--dart-define`, validasi wajib `https`, tanpa query/fragment.
  - `assets/certs/demo_api_ca.pem`: CA demo lokal untuk pengujian; **bukan CA produksi** (lihat R-01).
  - `lib/data/auth_repository.dart`: `HttpAuthRepository` memakai Dio terpin untuk `/auth/login`, `/auth/refresh`, `/auth/logout`; error Dio diubah menjadi pesan generik tanpa membocorkan detail internal.
- **Verifikasi:** `test/pinned_dio_test.dart` menjalankan server HTTPS lokal (`test/fixtures/server_cert.pem`, `server_key.pem`) dengan CA demo:
  - CA yang dipin → HTTP 200 `{"status":"ok"}`.
  - CA lain (`untrusted_ca.pem`) → `DioException` (ditolak).
  - CA kosong → `ArgumentError`.
- **Bukti batasan:** CA demo dan kunci server hanya untuk test lokal (bukan rahasia produksi), tidak dipakai untuk menandatangani aplikasi.

### SEC-007 — Hardening build release & signing

- **Bukti sebelum:** `android/app/build.gradle.kts` default hanya `signingConfig = signingConfigs.getByName("debug")` pada buildType release; tidak ada aturan R8/ProGuard.
- **Perbaikan sesudah:**
  - `build.gradle.kts` membaca `android/key.properties` jika ada untuk `signingConfigs.create("release")`; fallback debug hanya untuk verifikasi lokal (R-02).
  - `isMinifyEnabled = true`, `isShrinkResources = true`, `proguardFiles(..., "proguard-rules.pro")`.
  - `android/app/proguard-rules.pro` menjaga `MainActivity`.
  - Build release dijalankan dengan `--obfuscate --split-debug-info=build/symbols` (lihat bagian 5).
- **Verifikasi:** build release APK berhasil (lihat `docs/evidence/verification.md`); folder `build/symbols/` berisi `app.android-arm.symbols`, `app.android-arm64.symbols`, `app.android-x64.symbols`.
- **Catatan:** simbol debug tidak boleh hilang jika ingin membaca stack trace produksi; arsipkan di luar repo/CI artifact.

### SEC-008 — Secrets & konfigurasi

- **Temuan:** template belum memisahkan konfigurasi environment, belum mengabaikan `.env`/keystore/`key.properties`, dan belum memiliki secret scan.
- **Perbaikan sesudah:**
  - `lib/config/app_config.dart` hanya memakai `String.fromEnvironment('API_BASE_URL', ...)` dan `USE_DEMO_BACKEND`; tidak ada API key/secret di kode.
  - `.gitignore` menambahkan `.env`, `.env.*`, `key.properties`, `android/key.properties`, `*.jks`, `*.keystore`, `*.p12`, `*.pfx`, `/build/symbols/`, `*.symbols`.
  - `config/dart_define.example.json` hanya contoh nilai non-rahasia.
  - `.github/workflows/security-ci.yml` (root monorepo, aktif) menjalankan format, analyze, test, `flutter pub outdated`, dan grep secret hardcoded untuk `working-directory: 15-week-15-secure-mobile-development`.
- **Verifikasi:** test statis memindai `lib/` terhadap pola secret hardcoded; grep modul dijalankan dan hasilnya hanya nama field/komentar, bukan nilai rahasia (lihat bukti).

### SEC-009 — Privasi, data minimization, log/screenshot/clipboard

- **Perbaikan:** didokumentasikan di `docs/privacy-review.md`; aplikasi tidak memiliki analytics/telemetry, tidak menampilkan token mentah, membersihkan password setelah submit, `FLAG_SECURE` aktif, dan contoh log di UI sudah tersanitasi.
- **Verifikasi:** widget test memastikan token mentah tidak muncul di UI setelah login/refresh; screenshot bukti memakai token sintetis dan hanya menampilkan `*** (29 karakter)`.

### SEC-010 — Rantai pasok/dependensi

- **Temuan:** `flutter pub outdated` melaporkan 9 paket memiliki versi lebih baru di luar constraint; tidak ada paket dengan sumber Git/path tidak jelas.
- **Keputusan:** versi terkunci di `pubspec.lock`; dependensi utama (`dio 5.11.1`, `flutter_secure_storage 11.2.0`) sudah versi stabil terbaru yang kompatibel. Audit dijadwalkan di CI dan dicatat sebagai R-08. Tidak ada perubahan dependensi yang memerlukan migrasi besar pada minggu ini.

## 4. Pemeriksaan keamanan khusus

### 4.1 Pencarian indikasi nilai sensitif (perintah modul)

Perintah yang dijalankan dari root proyek Week 15:

```bash
grep -RIn --exclude-dir=build --exclude-dir=.dart_tool \
  -E "(api[_-]?key|secret|password|token)" lib
```

Hasil diverifikasi manual: seluruh kecocokan adalah nama variabel/field API (`password`, `accessToken`, `refreshToken`), nama key storage (`access_token`, `refresh_token`), komentar, atau regex sanitizer. Tidak ada nilai secret yang tertanam. Ini contoh false positive yang tidak dimasukkan sebagai temuan.

### 4.2 Demo perangkat `adb shell run-as` — tidak dapat dijalankan

Tidak ada perangkat/emulator Android yang terhubung pada lingkungan ini (`flutter devices` hanya Windows/Chrome/Edge), sehingga perintah:

```bash
adb shell run-as id.polinema.jti.secure_campus_notes ls shared_prefs
adb shell run-as id.polinema.jti.secure_campus_notes cat shared_prefs/FlutterSharedPreferences.xml
```

**tidak dijalankan dan tidak diklaim berhasil.** Bukti alternatif yang benar-benar dilakukan:

1. `test/secure_token_store_test.dart` memakai `TestFlutterSecureStoragePlatform` (mock resmi paket) untuk membuktikan token ditulis/dibaca/dihapus lewat `SecureTokenStore` dan `clear()` tidak menghapus key lain.
2. `test/config_and_android_hardening_test.dart` memverifikasi manifest, network security config, `FLAG_SECURE`, dan tidak ada `shared_preferences` di kode.
3. `test/pinned_dio_test.dart` menguji TLS pinning dengan server HTTPS lokal nyata.
4. `screenshots/01-login.png` dan `02-dashboard.png` dihasilkan dari widget test Flutter (bukan klaim perangkat fisik).

Langkah menjalankan demo perangkat saat tersedia ada di `docs/risk-register.md` R-03.

### 4.3 Pemeriksaan artefak release

Perintah yang diminta modul dan hasilnya dicatat di `docs/evidence/verification.md`:

```bash
flutter analyze --fatal-infos
flutter test
grep -RIn ... lib
flutter pub outdated
flutter pub deps --style=compact
flutter build apk --release --obfuscate --split-debug-info=build/symbols
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
unzip -l build/app/outputs/flutter-apk/app-release.apk
```

## 5. Hasil verifikasi yang dijalankan

| Pemeriksaan | Perintah | Hasil aktual |
| --- | --- | --- |
| Format | `dart format --output=none --set-exit-if-changed .` | 0 file berubah |
| Analisis statis | `flutter analyze --fatal-infos` | `No issues found!` |
| Unit/widget/pinning/hardening test | `flutter test --reporter expanded` | **33 test lulus** (`+33: All tests passed!`) |
| Secret scan modul | `grep -RIn ... lib` | Hanya nama field/komentar/regex; tidak ada secret (diverifikasi manual) |
| Build APK release ter-obfuscate | `flutter build apk --release --obfuscate --split-debug-info=build/symbols` | Lihat `docs/evidence/verification.md` |
| Build AAB release ter-obfuscate | `flutter build appbundle --release --obfuscate --split-debug-info=build/symbols` | Lihat `docs/evidence/verification.md` |
| Dependensi | `flutter pub outdated` / `flutter pub deps --style=compact` | Lihat `docs/evidence/verification.md` |

## 6. Verifikasi AI Checklist

- [x] Temuan merujuk kode yang benar-benar ada/berlaku pada versi final (dibuktikan path file dan test).
- [x] False positive diperiksa: grep `password/token` di `lib/` hanya nama field/komentar, bukan secret.
- [x] False negative dicari: ditambahkan cek `.gitignore`, `FLAG_SECURE`, `allowBackup`, `networkSecurityConfig`, `badCertificateCallback`, `print`, dan `SharedPreferences` lewat test statis.
- [x] Rekomendasi dicek terhadap versi paket: `encryptedSharedPreferences` ditolak untuk `flutter_secure_storage 11.2.0`.
- [x] Perbaikan diuji tidak menimbulkan regresi: 33 test lulus termasuk widget test alur utama.
- [x] Bukti didukung test, output perintah, dan referensi dokumentasi paket; tidak ada klaim pengujian perangkat/backend yang tidak dilakukan.

## 7. Kesimpulan

Seluruh temuan tinggi yang berada dalam kendali kode klien (SEC-001 s.d. SEC-006, SEC-008, SEC-009) sudah diperbaiki dan diverifikasi dengan test. SEC-007 diperbaiki pada konfigurasi build/R8/obfuscation dengan catatan signing release menunggu keystore (R-02). SEC-010 dipantau. Risiko residual utama berada di backend (R-04), CA demo (R-01), signing (R-02), dan verifikasi perangkat fisik (R-03) — semuanya tercatat di `docs/risk-register.md` dan tidak diklaim telah selesai.
