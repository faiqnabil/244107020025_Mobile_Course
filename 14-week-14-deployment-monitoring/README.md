# Week 14 — Deployment & Monitoring

Proyek kandidat rilis beta Flutter untuk praktikum Minggu 14 (Deployment dan Monitoring) Politeknik Negeri Malang.

## Ringkasan implementasi

- **Kandidat rilis:** versi aplikasi `1.0.0`, build number `2` (`1.0.0+2` di `pubspec.yaml`).
- **Build:** Android App Bundle release dibuat dengan `flutter build appbundle --release` dan disimpan di `build/app/outputs/bundle/release/app-release.aab` (artefak build tidak di-commit).
- **Monitoring:**
  - `lib/monitoring/firebase_bootstrap.dart` menginisialisasi Firebase, memasang `FlutterError.onError` ke `FirebaseCrashlytics.instance.recordFlutterFatalError`, dan `PlatformDispatcher.instance.onError` ke `recordError(..., fatal: true)`.
  - `lib/monitoring/monitoring_service.dart` menyediakan `FirebaseMonitoringService` (Analytics + Crashlytics) dan `OfflineMonitoringService` sebagai fallback jujur saat Firebase belum dikonfigurasi.
  - Event Analytics non-sensitif: `beta_feedback_sent` dengan parameter `screen_name` (`home`). Isi formulir masukan tidak pernah dikirim ke Analytics/Crashlytics.
  - `lib/services/log_sanitizer.dart` mendeteksi/menyamarkan email, token, nomor HP, NIK, dan pasangan rahasia untuk kebutuhan analisis log.
- **UI demo:** `lib/pages/beta_feedback_page.dart` berisi formulir beta yang menolak input mengandung PII/kredensial, tombol error non-fatal khusus debug, dan cermin event lokal (maksimal 20 event terakhir).
- **Dokumentasi:** laporan lengkap ada di `docs/release-report.md` dan panduan praktikum di `docs/deployment_and_monitoring.md`.

## Menjalankan pemeriksaan

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test
flutter build appbundle --release
```

## Menjalankan aplikasi

```powershell
flutter run
```

Tanpa `android/app/google-services.json` (atau konfigurasi Firebase platform lain), aplikasi berjalan dalam **mode demo lokal**: event hanya tampil di cermin lokal dan tidak dikirim ke dashboard Firebase. Setelah project Firebase tersedia dan `flutterfire configure` dijalankan, aplikasi otomatis memakai `FirebaseMonitoringService`.

## Struktur penting

```text
lib/
  main.dart
  monitoring/
    firebase_bootstrap.dart
    monitoring_service.dart
  pages/
    beta_feedback_page.dart
  services/
    log_sanitizer.dart
test/
  log_sanitizer_test.dart
  monitoring_service_test.dart
  widget_test.dart
docs/
  deployment_and_monitoring.md
  release-report.md
  evidence/
```

## Batasan lingkungan

Play Console, project Firebase, kredensial signing release, dan perangkat Android fisik tidak tersedia pada lingkungan pengerjaan ini. Karena itu distribusi eksternal dan verifikasi dashboard **tidak diklaim telah dilakukan**; lihat `docs/release-report.md` untuk bukti yang benar-benar dijalankan, demonstrasi alternatif, dan langkah lanjutannya.
