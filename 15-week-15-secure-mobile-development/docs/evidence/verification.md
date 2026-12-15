# Evidence Verifikasi — Minggu 15

Semua bukti di bawah dijalankan langsung dari `D:\mobile\15-week-15-secure-mobile-development` pada 2026-12-16 (Windows, Flutter 3.47.2, Dart 3.13.2). Tidak ada bukti yang direkayasa.

## 1. Format & analisis statis

| Perintah | File bukti | Hasil |
| --- | --- | --- |
| `dart format --output=none --set-exit-if-changed .` | `format.txt` | `Formatted 19 files (0 changed)` |
| `flutter analyze --fatal-infos` | `analyze.txt` | `No issues found!` |
| `flutter test --reporter expanded` | `test.txt` | `+33: All tests passed!` |

Rincian 33 test:

- `test/log_sanitizer_test.dart`: 7 test
- `test/secure_token_store_test.dart`: 3 test
- `test/session_controller_test.dart`: 9 test
- `test/pinned_dio_test.dart`: 3 test (termasuk uji negatif CA tidak dipin)
- `test/config_and_android_hardening_test.dart`: 7 test
- `test/widget_test.dart`: 2 test
- `test/capture_screenshots_test.dart`: 2 test (menghasilkan PNG di `screenshots/`)

## 2. Secret scan perintah modul

Perintah:

```bash
grep -RIn --exclude-dir=build --exclude-dir=.dart_tool \
  -E "(api[_-]?key|secret|password|token)" lib
```

Output tersimpan di `secret-scan.txt`. Hasil diverifikasi manual: seluruh baris adalah nama field/variabel/komentar/nama key/regex sanitizer; tidak ada nilai API key, password, token, atau URL privat.

## 3. Dependensi

| Perintah | File bukti | Ringkasan |
| --- | --- | --- |
| `flutter pub outdated` | `pub-outdated.txt` | 9 paket ditandai memiliki versi lebih baru (1 direct `cupertino_icons`, 7 transitive, 1 transitive dev); `dio 5.11.1` dan `flutter_secure_storage 11.2.0` adalah versi terbaru yang kompatibel dan `dev_dependencies` langsung up-to-date |
| `flutter pub deps --style=compact` | `pub-deps.txt` | Semua dependensi berasal dari pub.dev; tidak ada `git`/`path` dependency tidak jelas |

## 4. Build release ter-obfuscate

| Perintah | Hasil |
| --- | --- |
| `flutter build apk --release --obfuscate --split-debug-info=build/symbols` | `√ Built build\app\outputs\flutter-apk\app-release.apk (44.2MB)` (879.9s) |
| `flutter build appbundle --release --obfuscate --split-debug-info=build/symbols` | `√ Built build\app\outputs\bundle\release\app-release.aab (43.5MB)` (151.1s) |

Artefak (tidak di-commit karena `build/` di-ignore):

| Artefak | Ukuran | SHA-256 |
| --- | ---: | --- |
| `build/app/outputs/flutter-apk/app-release.apk` | 46.320.054 byte | `2500357ea8bd5f3a6d759b9074e702757b6c42a3087e69532ab0cc7cf5ccf29e` |
| `build/app/outputs/bundle/release/app-release.aab` | 45.600.257 byte | `c66fe7ce4ac411c5807510c77e53f084a27c2320ec2895c7bae3357609ccb542` |

Folder simbol (`build/symbols/`):

- `app.android-arm.symbols` (1.860.868 byte)
- `app.android-arm64.symbols` (2.194.056 byte)
- `app.android-x64.symbols` (2.193.584 byte)

## 5. Pemeriksaan APK

- Daftar isi APK: `apk-contents.txt` (perintah `unzip -l build/app/outputs/flutter-apk/app-release.apk`). Terlihat `assets/flutter_assets/assets/certs/demo_api_ca.pem` ikut dikemas, `libapp.so` untuk 3 ABI, dan `classes.dex` kecil karena R8.
- Badging: `apk-badging.txt` (perintah `aapt dump badging ...`): package `id.polinema.jti.secure_campus_notes`, version `1.0.0` (code 1), target SDK 36, permission hanya `INTERNET` (ditambah permission internal otomatis `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` dari AndroidX), dan **tidak ada** penanda `application-debuggable`.
- Tanda tangan: `apk-signature.txt` (perintah `apksigner verify --verbose --print-certs ...`): `Verifies`, skema v2 aktif, penanda tangan `CN=Android Debug` karena `android/key.properties` tidak tersedia. Ini membuktikan fallback debug signing (R-02) dan APK **tidak layak distribusi**.

## 6. Screenshot

- `screenshots/01-login.png` — layar login (token/kredensial tidak ada; input kosong).
- `screenshots/02-dashboard.png` — dashboard setelah refresh; token ditampilkan sebagai `*** (29 karakter)`, contoh log tersanitasi `[REDACTED]`/`[EMAIL]`.

Kedua gambar dihasilkan oleh `test/capture_screenshots_test.dart` menggunakan Flutter widget render (bukan klaim tangkapan perangkat fisik). Tidak ada token asli/kredensial/data pribadi di dalam gambar.

## 7. Yang tidak dijalankan (dan alasannya)

- `adb shell run-as ... ls shared_prefs` dan `cat shared_prefs/FlutterSharedPreferences.xml`: tidak ada perangkat/emulator Android terhubung. Tidak diklaim berhasil; alternatif dijelaskan di `docs/security-review.md` bagian 4.2 dan `docs/risk-register.md` R-03.
- Verifikasi dashboard Play Console/Firebase/backend: layanan dan kredensial tidak tersedia.
- Uji sertifikat produksi/pinning terhadap API nyata: backend belum tersedia; diuji dengan server HTTPS lokal dan CA demo.
