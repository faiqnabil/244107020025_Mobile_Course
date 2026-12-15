# Panduan Deployment & Monitoring — Minggu 14

Panduan praktis untuk menyiapkan kandidat rilis beta, mendistribusikannya, serta memantau crash dan penggunaan fitur secara aman.

## 1. Menyiapkan kandidat rilis

1. Pastikan commit kandidat bersih dan lulus pemeriksaan.
2. Naikkan build number di `pubspec.yaml` untuk setiap unggahan baru. Proyek ini memakai `1.0.0+2` (versi `1.0.0`, build `2`).
3. Kaitkan kandidat dengan commit/tag Git, misalnya tag `v1.0.0-beta.2`.
4. Jalankan pemeriksaan lengkap:

```powershell
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test
flutter build appbundle --release
```

5. AAB berada di `build/app/outputs/bundle/release/app-release.aab`. Simpan catatan versi, commit/tag, SHA-256 artefak, dan hasil pemeriksaan. Jangan commit AAB, keystore, `key.properties`, `google-services.json`, atau token.

### Signing release

Buat keystore di luar repository dan isi `android/key.properties` (sudah diabaikan `.gitignore`). Tanpa itu, `android/app/build.gradle.kts` memakai signing debug agar build lokal tetap berjalan. **Build dengan signing debug tidak boleh diunggah ke Play Console.**

## 2. Distribusi beta

### Opsi A — Google Play Internal testing

1. Buka Play Console → aplikasi → **Testing** → **Internal testing**.
2. Tambahkan tester lewat daftar email/grup yang diizinkan.
3. Buat rilis, unggah AAB release yang sudah ditandatangani dengan benar, isi catatan rilis, tinjau peringatan.
4. Publikasikan ke internal testing dan bagikan tautan opt-in hanya kepada tester.
5. Minta tester memasang aplikasi di perangkat non-produksi dan menguji alur utama.

### Opsi B — Firebase App Distribution (alternatif privat)

1. Siapkan project Firebase dan aplikasi Android dengan application ID yang sama seperti di `android/app/build.gradle.kts`.
2. Jalankan `flutterfire configure` (membuat `lib/firebase_options.dart` dan konfigurasi platform; file konfigurasi tidak di-commit).
3. Unggah AAB/APK ke Firebase Console → **App Distribution**, atau gunakan Firebase CLI.
4. Undang tester terdaftar, catat versi build yang diterima, dan minta bukti pemasangan/pengujian.

> Jika belum ada akses Play Console/Firebase, dokumentasikan keterbatasan dan demonstrasi lokal secara jujur. Jangan membuat tangkapan layar dashboard atau bukti distribusi palsu.

## 3. Konfigurasi monitoring

Paket yang dipakai (lihat `pubspec.yaml`/`pubspec.lock`): `firebase_core`, `firebase_crashlytics`, `firebase_analytics`.

Setelah konfigurasi platform selesai:

1. Inisialisasi Firebase di `main()` melalui `initializeMonitoring()`.
2. Pasang handler Crashlytics:

```dart
FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
PlatformDispatcher.instance.onError = (error, stack) {
  FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
  return true;
};
```

3. Catat event Analytics non-sensitif:

```dart
await FirebaseAnalytics.instance.logEvent(
  name: 'beta_feedback_sent',
  parameters: {'screen_name': 'home'},
);
```

### Kontrak event dan data yang dilarang

| Event | Parameter | Pemicu | Data sensitif |
| --- | --- | --- | --- |
| `beta_feedback_sent` | `screen_name: 'home'` | Tombol **Kirim masukan beta** pada input non-sensitif | Tidak ada |
| `non_fatal_error_reported` (cermin lokal) | `reason: 'beta_diagnostics'`, `error_type` | Tombol debug error non-fatal | Pesan error/stack tidak ditampilkan di cermin lokal |

Jangan pernah mengirim isi formulir, email, nomor HP, NIK, token, kata sandi, ID pengguna, atau URL privat ke Analytics, Crashlytics, maupun alat AI. `LogSanitizer` menyediakan fungsi `containsPii`, `sanitize`, dan `sanitizeParameters` untuk membantu menjaga batas ini.

## 4. Verifikasi telemetry

1. Jalankan build uji di perangkat uji non-produksi.
2. Picu event `beta_feedback_sent`; periksa parameter hanya `screen_name`.
3. Kirim satu error non-fatal buatan melalui tombol debug (hanya tampil di build debug/flag uji).
4. Untuk uji crash fatal, ikuti panduan resmi Firebase dan gunakan perangkat uji saja.
5. Tunggu pemrosesan, lalu periksa event, versi aplikasi, perangkat, dan stack trace di dashboard.
6. Pastikan tidak ada kredensial/data pribadi pada laporan; simpan bukti yang sudah disamarkan di `screenshots/` dan rujuk di laporan rilis.

## 5. Triage dan keputusan rilis

- Bandingkan crash-free users/sessions, issue baru, pengguna terdampak, versi, dan laporan tester.
- Data agregat adalah sinyal, bukan bukti tunggal akar masalah. Reproduksi bug dan cocokkan dengan stack trace.
- Jika alur utama terganggu atau berisiko bagi pengguna, tahan perluasan distribusi dan ikuti prosedur penghentian/rollback track. Catat alasan, bukti, penanggung jawab, dan versi perbaikan.

## 6. Penggunaan AI untuk log

Sebelum meminta bantuan AI menganalisis log, hapus token, email, ID pengguna, URL privat, dan payload sensitif. Contoh:

```text
Sebelum: User tester@example.com Bearer abc.def token=secret999
Sesudah: User [REDACTED_EMAIL] Bearer [REDACTED_TOKEN] token=[REDACTED]
```

Minta hipotesis beserta bukti dan langkah reproduksi, lalu verifikasi dengan kode, test, dan perangkat. Catat penggunaan AI di `docs/release-report.md`.
