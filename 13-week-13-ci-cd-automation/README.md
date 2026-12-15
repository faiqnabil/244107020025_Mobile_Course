# Minggu 13 — CI/CD Automation

Praktikum **CI/CD Automation** untuk proyek Flutter `week_13_ci_cd_automation`.
Pipeline GitHub Actions menjalankan pemeriksaan format, analisis statis, pengujian,
serta build Android (APK dan AAB) secara otomatis, lalu menyimpan kedua artefak
sebagai artifact workflow.

**Status CI:** ✅ sukses pada run [`49624694351`](https://github.com/faiqnabil/244107020025_Mobile_Course/actions/runs/49624694351)
(commit `60f2f49`, branch `main`, Flutter 3.50.3 di ubuntu-latest). Run
[`49622754078`](https://github.com/faiqnabil/244107020025_Mobile_Course/actions/runs/49622754078)
(attempt 2, commit `beb30f5`) dan
[`49621314857`](https://github.com/faiqnabil/244107020025_Mobile_Course/actions/runs/49621314857)
(commit `70ba9a7`) juga sukses. Lihat bukti lengkap di
[`docs/evidence/github-actions-run.txt`](docs/evidence/github-actions-run.txt).

---

## 🎯 Tujuan Pembelajaran

- Menjelaskan alur CI/CD dari commit hingga artefak aplikasi.
- Membuat workflow untuk format, analisis, test, dan build Android.
- Menyimpan APK/AAB sebagai artefak yang dapat ditinjau.
- Menggunakan versioning dan memahami batasan penyimpanan secret.

---

## ✨ Aplikasi Contoh

Aplikasi **Release Checklist** menampilkan empat tahapan pipeline CI
(format, analisis statis, pengujian, build artefak). Pengguna dapat mencentang
setiap tahapan; status berubah menjadi siap rilis ketika keempatnya selesai.

- `lib/main.dart` — UI aplikasi dan tampilan versi `1.1.0+2` (memakai package resmi `material_ui`).
- `lib/release_checklist.dart` — model daftar kesiapan rilis yang dapat diuji.
- `test/release_checklist_test.dart` — unit test model.
- `test/widget_test.dart` — widget test tampilan dan interaksi.

---

## 🛠️ Workflow CI/CD

Workflow sesuai modul berada di `.github/workflows/flutter-ci.yml` pada folder
proyek ini. Karena repositori ini berbentuk monorepo per minggu, salinan aktif
yang dipakai GitHub Actions berada di root repositori
`.github/workflows/flutter-ci.yml` dengan `working-directory:
13-week-13-ci-cd-automation`.

Alur job `test-and-build` pada `ubuntu-latest`:

| Tahap | Perintah / Action | Kegunaan |
| --- | --- | --- |
| Checkout | `actions/checkout@v4` | Mengambil source code commit. |
| Flutter | `subosito/flutter-action@v2` (stable, cache) | Menyiapkan Flutter SDK. |
| Dependencies | `flutter pub get` | Mengunduh dependensi. |
| Versioning tag | validasi semver `vX.Y.Z`, set `version: X.Y.Z+<run_number>` | Menyelaraskan versi build dengan tag rilis. |
| Format | `dart format --output=none --set-exit-if-changed .` | Gagal jika ada file tidak terformat. |
| Analisis | `flutter analyze --fatal-infos` | Gagal jika ada error, warning, atau info analyzer. |
| Test | `flutter test --coverage` | Menjalankan unit/widget test dan menghasilkan coverage. |
| Build APK | `flutter build apk --release` | Menghasilkan APK release untuk instalasi/uji internal. |
| Build AAB | `flutter build appbundle --release` | Menghasilkan AAB untuk alur Google Play. |
| Artifact | `actions/upload-artifact@v4` | Menyimpan APK dan AAB (`android-builds`, retensi 7 hari, gagal jika file tidak ada). |
| Draft release | `gh release create ... --draft` | Hanya pada push tag `v*` setelah build lulus; butuh `contents: write` pada job terpisah. |

Trigger: `push` ke `main`, push tag `v*`, `pull_request` ke `main`, dan
`workflow_dispatch`. Permission default dibatasi ke `contents: read`; hanya job
`release` yang mendapat `contents: write` dan hanya berjalan pada tag `v*`.
`concurrency` membatalkan run lama pada ref yang sama.

---

## 🚀 Menjalankan Lokal

Dari folder `13-week-13-ci-cd-automation`:

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --coverage
flutter build apk --release
flutter build appbundle --release
```

Artefak lokal:

- `build/app/outputs/flutter-apk/app-release.apk`
- `build/app/outputs/bundle/release/app-release.aab`

---

## 🔢 Versioning

- Versi sebelumnya: `1.0.0+1` (template awal).
- Versi saat ini: `1.1.0+2` — perubahan minor (fitur Release Checklist dan
  pipeline CI/CD), build number dinaikkan untuk artefak baru.
- Versi berikutnya yang direncanakan: `1.1.1+3` (patch, tag rencana
  `v1.1.1`). Build number selalu dinaikkan untuk setiap unggahan/artefak baru.
- Tag rilis yang disarankan: `v1.1.0`, dibuat pada commit yang telah lolos
  pemeriksaan CI.

---

## 🔐 Keamanan

- Job CI hanya memakai permission `contents: read`; hanya job `release` pada tag
  `v*` yang memakai `contents: write`. Tidak ada secret di repository.
- Tidak ada keystore, password, token, atau konfigurasi signing yang di-commit.
- `--dart-define` bukan tempat menyimpan secret karena nilainya dapat diekstrak
  dari aplikasi klien.
- Build lokal/CI saat ini masih memakai **debug signing key** dari template
  Flutter. Untuk rilis bertanda tangan, siapkan keystore release di luar repo,
  simpan sebagai GitHub Actions Secrets, dan injeksikan hanya pada workflow
  rilis yang dibatasi (bukan pada workflow pull request).

---

## 📋 Tugas & Bukti

Lihat [`docs/pipeline-report.md`](docs/pipeline-report.md) untuk dokumentasi
versi, pemeriksaan yang dijalankan, status eksekusi workflow, serta risiko
keamanan yang masih perlu ditangani. Detail mentah tersimpan di
[`docs/evidence/pipeline-manifest.txt`](docs/evidence/pipeline-manifest.txt).

Ringkasan verifikasi lokal 2026-12-16:

- `dart format --output=none --set-exit-if-changed .` — 4 file, 0 berubah.
- `flutter analyze --fatal-infos` — `No issues found!`.
- `flutter test --coverage` — 4 test lulus.
- `flutter build apk --release` — sukses, 43,4 MB, SHA-256
  `D0597577D64475CD37C4E02A5F59A8C24CDC2F871BFFCD7F6E00737CB3895754`.
- `flutter build appbundle --release` — sukses, 43,3 MB, SHA-256
  `DD695B90B5E475F4B9F8BEADFDEF660AEE1673428170712DE80268C551376266`.
- Run GitHub Actions remote belum dilakukan dari lingkungan ini; tidak ada
  bukti/tangkapan layar yang dibuat-buat.

---

## 🧐 Refleksi

- **Masalah apa yang ditemukan otomatis sebelum perubahan di-merge?**
  Format yang tidak konsisten, issue analyzer (termasuk level info), kegagalan
  unit/widget test, serta kegagalan build release APK/AAB.
- **Informasi apa yang dibutuhkan untuk menyelidiki build yang gagal?**
  Commit/tag yang memicu run, log step yang gagal, versi Flutter/Dart, isi
  `pubspec.lock`, laporan coverage/test, dan artifact/diagnostic dari run.
- **Bagian mana yang masih perlu persetujuan manual sebelum rilis?**
  Penandatanganan release dengan keystore produksi, peninjauan izin aplikasi,
  pengujian pada perangkat fisik, pengecekan kebijakan Play Store, serta review
  perubahan sebelum merge/rilis.
