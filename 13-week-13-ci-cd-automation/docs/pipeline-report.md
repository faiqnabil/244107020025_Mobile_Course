# Pipeline Report — Minggu 13: CI/CD Automation

**Project:** `13-week-13-ci-cd-automation` (Flutter Release Checklist)  
**Tanggal verifikasi:** 2026-12-16  
**Commit dasar:** `4818555` (`main`, sebelum perubahan Minggu 13 pada working tree)  
**Versi terverifikasi:** `1.1.0+2` (versionName `1.1.0`, versionCode `2`)  
**Versi berikutnya:** `1.1.1+3` (tag rencana `v1.1.1`)  
**Status:** pipeline tervalidasi **lokal** (format, analyze, test, build APK/AAB); eksekusi remote GitHub Actions **belum dilakukan** dari lingkungan ini dan tidak ada bukti palsu yang dibuat.

---

## 1. Alur pipeline

```text
commit / pull_request / tag v* / workflow_dispatch
        │
        ▼
[test-and-build]
  checkout → flutter setup (stable, cache) → flutter pub get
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

Semua perintah dijalankan dari `D:\mobile\13-week-13-ci-cd-automation` pada 2026-12-16 dengan Flutter 3.47.2 stable, Dart 3.13.2, Java 25, Android Gradle Plugin 9.1.0. Detail mentah ada di `docs/evidence/pipeline-manifest.txt`.

| Pemeriksaan | Perintah | Hasil |
|---|---|---|
| Dependensi | `flutter pub get` | Sukses (27 dependency ter-resolve) |
| Format | `dart format --output=none --set-exit-if-changed .` | Sukses, 4 file Dart, 0 berubah |
| Analisis statis | `flutter analyze --fatal-infos` | Sukses, `No issues found!` |
| Unit & widget test | `flutter test --coverage` | Sukses, **4 test lulus** (`+4: All tests passed!`) |
| Build APK | `flutter build apk --release` | Sukses, `app-release.apk` **43,4 MB** (45.479.964 byte) dalam 535,7 detik; SHA-256 `D0597577D64475CD37C4E02A5F59A8C24CDC2F871BFFCD7F6E00737CB3895754` |
| Build AAB | `flutter build appbundle --release` | Sukses, `app-release.aab` **43,3 MB** (45.382.286 byte) dalam 22,0 detik; SHA-256 `DD695B90B5E475F4B9F8BEADFDEF660AEE1673428170712DE80268C551376266` |
| Laporan coverage | `coverage/lcov.info` | Dihasilkan oleh `flutter test --coverage` |

### Cakupan pengujian
- `test/release_checklist_test.dart` (2 test): state awal checklist (0/4, belum siap rilis), toggle progres hingga 4/4 dan kembali belum siap rilis.
- `test/widget_test.dart` (2 test): tampilan versi + empat tahap pemeriksaan CI, serta interaksi mencentang semua checklist hingga status "Siap rilis".

### Keterbatasan eksekusi
- **Remote GitHub Actions run belum dilakukan.** Lingkungan ini tidak menjalankan `git push`/tidak memiliki kredensial GitHub Actions untuk memicu runner remote; karena itu tidak ada tangkapan layar tab Actions yang dibuat. Folder `screenshots/` tetap hanya `.gitkeep`.
- **Signing release:** `android/app/build.gradle.kts` masih memakai `signingConfigs.getByName("debug")`; APK/AAB hanya untuk verifikasi pipeline dan **tidak layak** diunggah ke Play Store.
- Catatan build Windows: percobaan awal sempat gagal sementara saat direktori `build` dipakai bersamaan (file `intermediary-bundle.aab`/pemeriksaan symbol hilang). Setelah `flutter clean`, `flutter pub get`, dan build berurutan tanpa proses Gradle paralel, APK dan AAB berhasil dibangun lengkap dengan `libapp.so` dan `libflutter.so` untuk tiga ABI. Kegagalan awal bersifat lingkungan, bukan kegagalan kode/pipeline.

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
- Perubahan minggu 13 (workflow, aplikasi modul, tes, dokumentasi) berada pada working tree dan belum di-commit saat laporan ini dibuat; setelah di-commit, catat hash commit baru pada manifest.
- **Remote run:** belum dijalankan (lihat keterbatasan). Saat push/PR ke `main`, workflow root akan otomatis berjalan; unduh artefak dan simpan tautan run + commit SHA sebagai bukti tambahan.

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

## 5. Langkah lanjutan saat akses GitHub tersedia
1. Commit perubahan minggu 13 dan push ke branch/fitur atau `main`.
2. Buka tab **Actions**, pastikan workflow **Flutter CI (Week 13)** hijau pada commit tersebut.
3. Unduh artefak `android-builds`, verifikasi isi APK/AAB, dan simpan tautan run, commit SHA, serta ukuran/SHA-256 artefak ke `docs/evidence/pipeline-manifest.txt`.
4. Buat tag `v1.1.1` pada commit yang lulus, push tag, tinjau draft release, lalu putuskan promosi setelah signing release dan uji perangkat tersedia.
