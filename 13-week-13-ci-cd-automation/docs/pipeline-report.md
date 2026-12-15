# Pipeline Report — Minggu 13: CI/CD Automation

**Project:** `13-week-13-ci-cd-automation` (Flutter Release Checklist)  
**Tanggal verifikasi:** 2026-12-16  
**Commit dasar:** `4818555` (`main`, sebelum perubahan Minggu 13)  
**Commit implementasi:** `e40ca8e` (di-amend sebelum push), dilanjutkan perbaikan CI `c5c798d` (material_ui) dan `70ba9a7` (AGP 9.1.1)  
**Versi terverifikasi:** `1.1.0+2` (versionName `1.1.0`, versionCode `2`)  
**Versi berikutnya:** `1.1.1+3` (tag rencana `v1.1.1`)  
**Status:** pipeline tervalidasi **lokal dan remote GitHub Actions**. Run `49626950885` pada commit `eff70ef` sukses seluruh step `test-and-build` (termasuk preinstall NDK dengan retry) dan berhasil mengunggah artifact `android-builds`.

---

## 1. Alur pipeline

```text
commit / pull_request / tag v* / workflow_dispatch
        │
        ▼
[test-and-build]
  checkout → flutter setup (stable, cache)
  → preinstall Android NDK 28.2 dengan retry (sdkmanager, 4x)
  → flutter pub get
  → (tag v*) validasi semver & set version X.Y.Z+run_number
  → dart format --output=none --set-exit-if-changed .
  → flutter analyze --fatal-infos
  → flutter test --coverage
  → flutter build apk --release
  → flutter build appbundle --release
  → upload-artifact@v4 (android-builds, retensi 7 hari, if-no-files-found: error)
        │
        ▼ (hanya push tag v*)
[release] needs test-and-build, permissions contents: write
  download-artifact → gh release create <tag> APK AAB --draft
```

**File workflow:**
- Root monorepo (aktif): `.github/workflows/flutter-ci.yml` — `working-directory: 13-week-13-ci-cd-automation`.
- Salinan modul: `13-week-13-ci-cd-automation/.github/workflows/flutter-ci.yml`.

**Izin minimum:** workflow level `contents: read`; job `release` saja yang mendapat `contents: write` dan hanya berjalan pada tag `v*` setelah job build lulus. `concurrency` membatalkan run lama pada ref yang sama.

### Perbaikan dari versi workflow sebelumnya
| Temuan | Dampak | Perbaikan |
|---|---|---|
| Tag push tidak ada di filter `on.push` sehingga step versioning/release tidak pernah terpicu | Versioning dari tag tidak berjalan | Menambahkan `tags: ['v*']` pada event `push` |
| Placeholder decode keystore berjalan di semua event termasuk PR, memakai interpolasi secret ke shell, dan tidak benar-benar mengonfigurasi signing | Risiko penanganan secret di PR dan artefak tetap debug-signed | Step placeholder dihapus; signing rilis didokumentasikan sebagai langkah manual terpisah |
| `actions/create-release@v1` (deprecated) dipanggil pada semua run dengan `tag_name: v<run_number>` dan `contents: read` | Job release gagal/izin tidak cukup/tag bentrok | Job `release` terpisah, hanya tag `v*`, memakai `gh release create` dengan tag asli dan izin `contents: write` |
| Workflow hanya ada di subfolder minggu | GitHub Actions tidak membacanya di monorepo | Workflow aktif ditambahkan di root `.github/workflows/` dengan `working-directory` modul |
| `sed` tanpa validasi tag dan mencetak seluruh `pubspec.yaml` | Tag tidak valid dapat merusak versioning | Validasi regex semver, hanya mencetak baris `version:` |
| Tidak ada cache Flutter | Run lebih lambat | `cache: true` pada `subosito/flutter-action@v2` |

---

## 2. Eksekusi lokal (bukti nyata)

Semua perintah dijalankan dari `D:\mobile\13-week-13-ci-cd-automation` pada 2026-12-16 dengan Flutter 3.47.2 stable, Dart 3.13.2, Java 25, Android Gradle Plugin 9.1.1, dan dependency `material_ui` 1.14.0. Detail mentah ada di `docs/evidence/pipeline-manifest.txt`.

| Pemeriksaan | Perintah | Hasil |
|---|---|---|
| Dependensi | `flutter pub get` | Sukses (termasuk `material_ui` 1.14.0) |
| Format | `dart format --output=none --set-exit-if-changed .` | Sukses, 4 file Dart, 0 berubah |
| Analisis statis | `flutter analyze --fatal-infos` | Sukses, `No issues found!` |
| Unit & widget test | `flutter test --coverage` | Sukses, **4 test lulus** (`+4: All tests passed!`) |
| Build APK | `flutter build apk --release` | Sukses, `app-release.apk` **43,4 MB** (45.550.781 byte); SHA-256 `fab418578761635cc073b617e70d4bdb223c310f6583266f7d2e35f316d27476` |
| Build AAB | `flutter build appbundle --release` | Sukses, `app-release.aab` **43,4 MB** (45.477.152 byte); SHA-256 `7b8cd628186eca31096adc798c5e6aed441aebedb8ed014eeb0e6d44efce4fd5` |
| Laporan coverage | `coverage/lcov.info` | Dihasilkan oleh `flutter test --coverage` |

### Cakupan pengujian
- `test/release_checklist_test.dart` (2 test): state awal checklist (0/4, belum siap rilis), toggle progres hingga 4/4 dan kembali belum siap rilis.
- `test/widget_test.dart` (2 test): tampilan versi + empat tahap pemeriksaan CI, serta interaksi mencentang semua checklist hingga status "Siap rilis".

### Eksekusi remote GitHub Actions
- **Run sukses terverifikasi:** `49626950885` pada commit `eff70ef`, event `push` ke `main`, runner `ubuntu-latest` dengan Flutter stable `3.50.3`.
- **URL run:** https://github.com/faiqnabil/244107020025_Mobile_Course/actions/runs/49626950885
- **Step `test-and-build`:** checkout, Flutter setup, preinstall Android NDK 28.2 (attempt 1 berhasil), `flutter pub get`, format (`0 changed`), analyze (`No issues found!`), test (4 lulus), build APK (`44.3MB`, 115.6 detik), build AAB (`45.2MB`, 6.7 detik), dan `upload-artifact@v4` semuanya **success**.
- **Artifact:** `android-builds` (ID `16922330501`), ukuran zip 66.399.909 byte, SHA-256 `e55d16910bdd48ded7070d27d5e6f16c61291ec31fc518f15961a60079380832`, kedaluwarsa 2026-12-22T19:28:44Z.
- **Run sukses sebelumnya:** `49624694351` pada `60f2f49` (artifact ID `16921056041`), `49622754078` attempt 2 pada `beb30f5` (artifact ID `16920555975`), dan `49621314857` pada `70ba9a7` (artifact ID `16919740157`).
- **Kegagalan CI yang tertangkap dan diperbaiki:**
  1. Run `49615408948` (`e40ca8e`): `flutter analyze --fatal-infos` gagal karena `package:flutter/material.dart` deprecated pada Flutter 3.50.3. Diperbaiki di `c5c798d` dengan `material_ui: ^1.14.0`.
  2. Run `49617939499` (`c5c798d`): `flutter build apk --release` gagal karena Flutter 3.50.3 mensyaratkan AGP minimum 9.1.1 (proyek 9.1.0). Diperbaiki di `70ba9a7`.
  3. Run `49622754078` attempt 1 (`beb30f5`) dan run `49625727905` (`3e9f543`): build APK gagal sementara karena unduhan NDK 28.2 terputus (`Premature EOF` dari server Google). Run pertama sukses lewat rerun attempt 2; untuk mencegah flaky, workflow ditambah step **preinstall Android NDK dengan retry 4x** (`a368c85`), lalu diperbaiki agar `pipefail` tidak menggagalkan pipeline `yes | sdkmanager` (`eff70ef`). Run `49626328363` gagal pada step retry karena `yes` menerima SIGPIPE (NDK sebenarnya sudah terpasang); setelah `set +o pipefail`, run `49626950885` sukses pada attempt 1.

### Keterbatasan eksekusi
- **Tangkapan layar tab Actions tidak dibuat.** Bukti remote disimpan sebagai metadata run, log step, dan metadata artifact pada `docs/evidence/github-actions-run.txt` serta GitHub API. Folder `screenshots/` tetap hanya `.gitkeep`.
- **Signing release:** `android/app/build.gradle.kts` masih memakai `signingConfigs.getByName("debug")`; APK/AAB hanya untuk verifikasi pipeline dan **tidak layak** diunggah ke Play Store.
- **Tag rilis belum diuji:** job `release` (draft GitHub release) belum pernah berjalan karena belum ada push tag `v*`.
- Catatan build Windows: percobaan awal sempat gagal sementara saat direktori `build`/cache Gradle dipakai proses paralel. Setelah `flutter clean`, `gradlew --stop`, pembersihan cache transform, dan build berurutan, APK dan AAB berhasil dibangun lengkap dengan `libapp.so` dan `libflutter.so` untuk tiga ABI.

---

## 3. Tugas minggu 13

### 3.1 Workflow CI
Workflow ada di root repo (aktif di monorepo) dan salinan modul. Menjalankan format, analisis, dan test; kegagalan salah satunya menggagalkan job sebelum build.

### 3.2 Build dan simpan APK & AAB
Kedua artefak dibangun dengan `--release` dan diunggah oleh `actions/upload-artifact@v4` sebagai `android-builds` dengan `if-no-files-found: error` dan retensi 7 hari. Lokasi artefak:
- `build/app/outputs/flutter-apk/app-release.apk`
- `build/app/outputs/bundle/release/app-release.aab`

### 3.3 Menjalankan workflow dan commit
- **Commit dasar yang diverifikasi:** `4818555`.
- **Commit implementasi:** `e40ca8e` (proyek Flutter, workflow, tes, dokumentasi, `android/`).
- **Commit perbaikan CI:** `c5c798d` (migrasi `material_ui`) dan `70ba9a7` (AGP 9.1.1), keduanya sudah di-push ke `origin/main`.
- **Remote run sukses:** run `49626950885` pada commit `eff70ef`, artifact `android-builds` ID `16922330501` dapat diunduh sampai 2026-12-22; run `49624694351` (`60f2f49`), `49622754078` attempt 2 (`beb30f5`), dan `49621314857` (`70ba9a7`) juga sukses. Tautan, log ringkas, dan hash artefak tercatat di `docs/evidence/github-actions-run.txt`.

### 3.4 Versi berikutnya, pemeriksaan, dan risiko keamanan
- **Versi berikutnya:** `1.1.1+3` (patch, tag `v1.1.1`). Versi saat ini `1.1.0+2`.
- **Pemeriksaan yang dijalankan:** `flutter pub get`, format check, `flutter analyze --fatal-infos`, `flutter test --coverage`, `flutter build apk --release`, `flutter build appbundle --release`.
- **Risiko keamanan yang masih perlu ditangani:**

| ID | Risiko | Dampak | Rekomendasi |
|---|---|---|---|
| S1 | Release masih debug-signed | Artefak tidak layak distribusi/Play Store | Siapkan keystore release di luar repo, inject via Secrets hanya pada workflow rilis bertag, verifikasi `jarsigner`/Play App Signing |
| S2 | Aksi GitHub belum dipin ke commit SHA | Supply-chain risk jika tag aksi berpindah | Pin `actions/*` dan `subosito/flutter-action` ke SHA, aktifkan Dependabot |
| S3 | Job `release` punya `contents: write` | Tag/commit tidak tepercaya bisa memicu draft release | Aktifkan branch protection & tag protection `v*`, batasi siapa yang boleh push tag, wajib review manual sebelum publish |
| S4 | Flutter channel `stable` tidak dikunci | Build bisa berubah antar waktu | Pin versi Flutter (FVM/versi eksplisit) dan perbarui berkala |
| S5 | Coverage belum diunggah/di-threshold | Penurunan cakupan test tidak terdeteksi | Upload `coverage/lcov.info` sebagai artefak, tetapkan ambang coverage |
| S6 | Material signing tidak boleh ada di workflow PR | Kebocoran keystore produksi | Jangan pernah menambahkan secret signing ke job yang berjalan pada `pull_request`/fork |
| S7 | Tidak ada upload ke Play Store dan belum ada uji perangkat | Rilis manual belum terverifikasi end-to-end | Tambahkan langkah distribusi terpisah dengan persetujuan manual dan uji perangkat non-produksi |
| S8 | `--dart-define` bukan tempat secret | Nilai dapat diekstrak dari APK | Simpan hanya konfigurasi publik; credential tetap di backend/secret terbatas |

---

## 4. Refleksi

1. **Masalah apa yang ditemukan otomatis sebelum perubahan di-merge?**  
   Pelanggaran format Dart, temuan analisis statis (`--fatal-infos`), test yang gagal, kegagalan kompilasi/build APK/AAB, serta artefak yang tidak terbentuk. Pipeline juga menolak tag yang bukan semver dan mencegah build lanjut bila gate sebelumnya gagal.
2. **Informasi apa yang dibutuhkan untuk menyelidiki build yang gagal?**  
   Tautan run/job, commit SHA dan event/ref pemicu, nama step yang gagal beserta log penuh, versi Flutter/Dart/Java/Gradle, pesan error/stack trace, status artefak, serta konfirmasi keberadaan secret (tanpa menampilkan nilainya).
3. **Bagian mana yang masih perlu persetujuan atau pemeriksaan manual sebelum rilis?**  
   Konfigurasi dan penyimpanan keystore release, verifikasi tag/changelog, persetujuan draft release, publikasi ke Google Play Console, uji alur utama di perangkat Android non-produksi, serta audit izin/privasi/kebijakan toko.

---

## 5. Langkah lanjutan
1. Unduh artifact `android-builds` dari run `49626950885` (atau run sukses sebelumnya; tautan di `docs/evidence/github-actions-run.txt`) dan verifikasi isi APK/AAB.
2. Siapkan keystore release di luar repo dan injeksikan melalui GitHub Actions Secrets hanya pada workflow rilis bertag.
3. Aktifkan branch protection/tag protection, lalu buat tag `v1.1.1` pada commit yang lulus setelah versi dinaikkan ke `1.1.1+3`; push tag akan menjalankan job `release` (draft) untuk ditinjau manual.
4. Lakukan uji instalasi pada perangkat Android non-produksi dan audit izin/kebijakan toko sebelum promosi ke Google Play.
