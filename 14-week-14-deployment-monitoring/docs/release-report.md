# Release Report — Minggu 14: Deployment & Monitoring

**Project:** Flutter Week 14 — Beta Deployment & Monitoring
**Tanggal:** 2026-12-15
**Versi kandidat:** `1.0.0+2` (versionName `1.0.0`, versionCode `2`)
**Status akhir:** kandidat lokal siap dan tervalidasi otomatis; **distribusi eksternal dan verifikasi dashboard Firebase ditahan** karena layanan/akun/perangkat tidak tersedia di lingkungan ini (tidak ada bukti yang dibuat-buat).

---

## 1. Kandidat rilis

| Item | Nilai |
| --- | --- |
| Versi / build | `1.0.0+2` di `14-week-14-deployment-monitoring/pubspec.yaml` |
| Perubahan dari build sebelumnya | Build number dinaikkan dari `1` (proyek root) menjadi `2` |
| Tag Git | `v1.0.0-beta.2` |
| Commit kandidat | Lihat `docs/evidence/release-manifest.txt` (hash commit dan tag dicatat setelah commit kandidat) |
| Artefak AAB | `build/app/outputs/bundle/release/app-release.aab` (49.029.279 byte / 46,8 MB, build release sukses) |
| SHA-256 AAB | `064596663fe6094a767d8f1e7be8d970f9d978b4d27863fa88ea7149ba5f9211` |
| Application ID | `com.example.u_14_week_14_deployment_monitoring` |
| Signing | Fallback signing debug karena `android/key.properties` dan keystore release tidak tersedia (tidak boleh diunggah ke Play Console) |
| Konfigurasi Firebase | Tidak tersedia (`android/app/google-services.json` tidak ada) |

**Catatan rilis:** kandidat beta menambahkan alur masukan beta non-sensitif, event Analytics `beta_feedback_sent`, inisialisasi Crashlytics (`FlutterError.onError` + `PlatformDispatcher.instance.onError`), penolakan input PII/kredensial, utilitas `LogSanitizer`, serta fallback mode demo lokal apabila Firebase belum dikonfigurasi. Batasan: telemetry remote belum terverifikasi.

### Pemeriksaan yang benar-benar dijalankan

Semua perintah dijalankan dari `D:\mobile\14-week-14-deployment-monitoring`:

| Perintah | Hasil |
| --- | --- |
| `flutter pub get` | Sukses (dependensi Firebase ter-resolve, versi terkunci di `pubspec.lock`) |
| `dart format --output=none --set-exit-if-changed .` | Sukses, 0 file berubah |
| `flutter analyze --fatal-infos` | Sukses, `No issues found!` |
| `flutter test --reporter expanded` | Sukses, **14 test lulus** (`+14: All tests passed!`) |
| `flutter build appbundle --release` | Sukses, `Built build\app\outputs\bundle\release\app-release.aab (46.8MB)` dalam 617,7 detik (build pertama/bersih) |

---

## 2. Distribusi beta

### Status: BELUM DILAKUKAN KE LAYANAN EKSTERNAL

Distribusi ke **Google Play Console Internal testing** maupun **Firebase App Distribution** tidak dapat dilakukan pada lingkungan ini karena:

- Tidak ada akses/akun Google Play Console dan project Firebase untuk aplikasi ini.
- `android/app/google-services.json` dan `lib/firebase_options.dart` tidak tersedia (tidak di-commit demi keamanan).
- Tidak ada keystore/signing release (`android/key.properties`) sehingga AAB lokal memakai signing debug.
- Perangkat Android fisik/emulator tidak terhubung (`flutter doctor` hanya mendeteksi Windows, Chrome, dan Edge; Android toolchain juga melaporkan status lisensi belum dikonfirmasi).

**Tidak ada tangkapan layar dashboard, tautan opt-in, atau bukti pemasangan tester yang dibuat atau diklaim.** Folder `screenshots/` tetap hanya berisi `.gitkeep`.

### Demonstrasi alternatif yang dilakukan

- Aplikasi dirancang dengan `OfflineMonitoringService`: saat Firebase gagal/tidak dikonfigurasi, aplikasi tetap berjalan dan mencatat cermin event non-sensitif di memori lokal (maksimal 20 event terakhir) serta menampilkan status **"Demo lokal (Firebase belum dikonfigurasi)"**.
- Perilaku tersebut diuji dengan widget test dan unit test tanpa mengklaim data terkirim ke Firebase.
- AAB release berhasil dibangun secara lokal (49.029.279 byte, SHA-256 `064596663fe6094a767d8f1e7be8d970f9d978b4d27863fa88ea7149ba5f9211`) sebagai kandidat artefak; **tidak diunggah** ke layanan distribusi.

### Langkah melengkapi distribusi (saat akses tersedia)

1. Siapkan project Firebase + aplikasi Android dengan application ID yang sama, lalu jalankan `flutterfire configure` dan letakkan `google-services.json` di `android/app/` (jangan commit).
2. Siapkan keystore release di luar repo, isi `android/key.properties` (jangan commit), dan pastikan build ditandatangani release.
3. Jalankan ulang `flutter pub get`, format, analyze, test, dan `flutter build appbundle --release`.
4. Unggah AAB ke Play Console → **Internal testing** (atau Firebase App Distribution), undang tester terdaftar, bagikan tautan opt-in hanya kepada tester.
5. Minta tester memasang di perangkat non-produksi, uji alur utama, dan catat laporan dengan format: versi/build, perangkat/OS, langkah reproduksi, hasil diharapkan, hasil aktual, bukti tersamarkan.

---

## 3. Monitoring yang dikonfigurasi

### Crashlytics

`lib/monitoring/firebase_bootstrap.dart` menjalankan setelah `Firebase.initializeApp()`:

```dart
FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
PlatformDispatcher.instance.onError = (error, stack) {
  FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
  return true;
};
```

`FirebaseMonitoringService.recordNonFatalError` memanggil `FirebaseCrashlytics.instance.recordError(error, stack, reason: reason, fatal: false)`. Tombol **Kirim error non-fatal uji** hanya tampil di build debug/flag diagnostik dan tidak memicu crash fatal. Uji crash fatal sengaja tidak diotomatiskan; panduan resmi tetap berlaku dan hanya boleh dijalankan di perangkat uji.

### Event Analytics non-sensitif

| Nama event | Parameter | Nilai | Pemicu |
| --- | --- | --- | --- |
| `beta_feedback_sent` | `screen_name` | `home` | Tombol **Kirim masukan beta** setelah validasi input non-sensitif |

Data yang **tidak pernah dikirim**: isi formulir masukan, email, nomor HP, NIK, token/kata sandi, ID pengguna, URL privat. `LogSanitizer.containsPii` menolak input formulir yang mengandung pola sensitif sebelum event dicatat; `LogSanitizer.sanitize`/`sanitizeParameters` tersedia untuk menyamarkan log sebelum analisis AI.

### Verifikasi yang dilakukan vs belum

| Aspek | Status | Bukti |
| --- | --- | --- |
| Payload event `beta_feedback_sent` tepat `{'screen_name': 'home'}` | Terverifikasi otomatis | `test/monitoring_service_test.dart` |
| Isi formulir/PII tidak masuk event dan input PII ditolak | Terverifikasi otomatis | `test/widget_test.dart`, `test/monitoring_service_test.dart`, `test/log_sanitizer_test.dart` |
| Error non-fatal dikirim dengan `fatal: false` | Terverifikasi otomatis (mock recorder) | `test/monitoring_service_test.dart` |
| Event muncul di dashboard Firebase Analytics | **Belum terverifikasi** | Butuh `google-services.json`, project Firebase, dan perangkat uji |
| Error/crash muncul di dashboard Crashlytics dengan versi `1.0.0+2` | **Belum terverifikasi** | Butuh konfigurasi Firebase dan perangkat uji |
| Distribusi ke Play Console/App Distribution | **Belum dilakukan** | Tidak ada akses layanan/perangkat |

Langkah verifikasi dashboard saat layanan tersedia: jalankan build uji di perangkat uji, tekan tombol kirim masukan dan tombol error non-fatal, tunggu pemrosesan, periksa event/versi perangkat/stack trace di dashboard, simpan tangkapan layar tersamarkan di `screenshots/`, dan perbarui laporan ini.

---

## 4. Temuan, dampak, dan keputusan

| ID | Temuan | Dampak | Tindakan |
| --- | --- | --- | --- |
| F1 | Firebase tidak dapat diinisialisasi tanpa `google-services.json`/project Firebase | Tidak ada telemetry remote pada lingkungan ini | Fallback mode lokal yang transparan; siapkan konfigurasi Firebase lalu uji ulang |
| F2 | Input formulir berpotensi memuat PII/kredensial | Risiko kebocoran data ke monitoring/AI | Validasi `LogSanitizer.containsPii` menolak input; hanya metadata `screen_name` yang dikirim; isi formulir tidak dikirim ke mana pun |
| F3 | Signing release belum tersedia; build lokal memakai debug signing | AAB tidak layak unggah ke Play Console | Tahan distribusi eksternal sampai keystore release dan `key.properties` disiapkan |
| F4 | Belum ada pengujian pada perangkat Android fisik | Perilaku runtime plugin native/Firebase belum terbukti di perangkat | Wajib uji perangkat non-produksi sebelum memperluas beta |

**Dampak:** tidak ada pengguna produksi yang terdampak karena aplikasi belum didistribusikan. Alur utama aplikasi (formulir beta, event lokal, error non-fatal) lolos pengujian otomatis di lingkungan lokal.

**Keputusan rilis:** **TAHAN (hold)** perluasan distribusi ke Closed testing/Production. Kandidat kode layak dilanjutkan sebagai build kandidat lokal, tetapi distribusi eksternal menunggu: (1) konfigurasi Firebase dan verifikasi dashboard, (2) signing release, (3) uji perangkat Android non-produksi oleh tester terdaftar. Penanggung jawab: mahasiswa pemilik repo; versi perbaikan berikutnya `1.0.0+3` setelah temuan ditutup.

**Langkah berikutnya:**

1. Buat project Firebase, jalankan `flutterfire configure`, uji event + error non-fatal + crash fatal (sesuai panduan resmi) di perangkat uji, dan lampirkan bukti tersamarkan.
2. Siapkan keystore release + `android/key.properties`, lalu build ulang AAB dan verifikasi `jarsigner`/Play Console signing.
3. Distribusikan ke Internal testing/Firebase App Distribution, kumpulkan laporan tester, reproduksi temuan, dan putuskan lanjut/tahan berikutnya.
4. Bila temuan sudah nol pada alur utama dan crash-free users/sessions memadai, lanjut ke Closed testing.

---

## 5. Hasil pengujian otomatis

Test suite (`test/`) — **14 test lulus** (`flutter test --reporter expanded`, `+14: All tests passed!`):

- `test/log_sanitizer_test.dart` (3 test) — redaksi email, token Bearer, JWT, nomor HP, NIK, pasangan rahasia; deteksi PII; pembersihan parameter Analytics.
- `test/monitoring_service_test.dart` (6 test) — kontrak event `beta_feedback_sent`, validasi `screen_name`, error non-fatal `fatal: false`, cermin lokal dibatasi 20 event, mode offline jujur, kecocokan label versi `1.0.0+2`.
- `test/widget_test.dart` (5 test) — status offline, penolakan input PII, pencatatan event tanpa membocorkan isi formulir, pembersihan field, validasi input kosong, tombol error non-fatal debug.

Hasil eksekusi final dan artefak AAB dicatat di `docs/evidence/release-manifest.txt`. Kegagalan lingkungan yang pernah muncul saat pengujian (misalnya tabrakan proses build paralel pada `build/unit_test_assets` ketika dua perintah build dijalankan bersamaan) bukan kegagalan kode dan diselesaikan dengan menjalankan ulang perintah secara berurutan sampai `All tests passed!` dan AAB baru berhasil dibangun.

---

## 6. Penggunaan AI

- **Konteks yang diberikan ke AI:** kode proyek Minggu 14, aturan modul, dan log sintetis tanpa data nyata. Tidak ada token, email asli, ID pengguna, URL privat, atau payload sensitif yang dikirim.
- **Log yang disamarkan:** contoh log sensitif dalam dokumentasi/test bersifat sintetis, misalnya sebelum disamarkan `User tester@example.com Bearer abc.def token=secret999` menjadi `User [REDACTED_EMAIL] Bearer [REDACTED_TOKEN] token=[REDACTED]`. Kemampuan penyamaran diverifikasi lewat `test/log_sanitizer_test.dart`.
- **Saran AI dan verifikasi:** AI membantu menyusun layar demo, abstraksi `MonitoringService`, fallback offline, pengujian, dan dokumentasi. Semua saran diverifikasi dengan `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos`, `flutter test`, serta pemeriksaan manual terhadap dokumen modul. AI tidak diminta membuat bukti dashboard/distribusi palsu.

---

## 7. Refleksi

1. **Bukti apa yang diperlukan sebelum memperluas distribusi beta?**
   Pemeriksaan lulus (format, analyze, test), build AAB release dengan signing yang benar, bukti pemasangan dan hasil uji alur utama pada perangkat non-produksi, event Analytics dan error/crash uji terverifikasi di dashboard dengan versi `1.0.0+2`, tidak ada PII/rahasia di laporan, serta tidak ada temuan kritis pada alur utama.
2. **Bagaimana memutuskan menahan atau melanjutkan rilis?**
   Tahan jika ada crash/regresi pada alur utama, data sensitif bocor, signing salah, atau verifikasi dashboard/perangkat belum dilakukan. Lanjutkan hanya jika bukti uji perangkat dan telemetry lengkap, crash-free users/sessions memadai, temuan kecil sudah ditriase dengan pemilik dan rencana perbaikan yang jelas.
3. **Data apa yang tidak perlu dikirim ke layanan monitoring?**
   Isi formulir/teks bebas pengguna, email, nomor HP, NIK, token/kata sandi, ID pengguna, URL privat, serta payload atau stack trace yang memuat kredensial/data pribadi. Cukup event dan parameter generik non-sensitif seperti `screen_name`.
