# Threat Model — Secure Campus Notes (Minggu 15)

**Tanggal review:** 2026-12-16  
**Pemilik:** Muhammad Faiq Nabil Saputra (244107020025)  
**Ruang lingkup:** aplikasi Flutter `15-week-15-secure-mobile-development`, konfigurasi Android, dependensi, dan alur autentikasi/token. Backend produksi belum tersedia; mode demo lokal memakai `DemoAuthRepository` dan mode HTTP memakai `HttpAuthRepository` dengan Dio yang dipin.

## 1. Tujuan dan batas kepercayaan

Aplikasi mobile berjalan di perangkat yang tidak sepenuhnya dikuasai pengembang. Model ancaman ini memakai asumsi:

- Klien tidak dipercaya; keputusan otorisasi akhir tetap di server.
- Perangkat dapat hilang, di-root/jailbreak, atau memiliki backup yang dapat diakses.
- Jaringan publik dapat disadap; penyerang dapat mencoba MITM.
- Kode klien dan binary release dapat dibongkar; obfuscation hanya menaikkan biaya serangan.
- Backend, CA produksi, keystore release, dan perangkat fisik belum tersedia pada lingkungan praktikum ini.

**Batas kepercayaan:**

| Zona | Komponen | Catatan |
| --- | --- | --- |
| Perangkat | UI Flutter, secure storage, memori proses | Token dan input pengguna berada di sini; token disimpan lewat Keystore/Keychain. |
| Jaringan | HTTPS ke API | Wajib TLS; Dio memvalidasi CA yang dipin dan menolak sertifikat lain. |
| Backend | Autentikasi, otorisasi, rate limit, audit | Belum diimplementasikan pada repo ini; kontrak API ada di `HttpAuthRepository`. |
| Rantai pasok | pub.dev, Gradle/Maven, toolchain | Dikelola lewat `pubspec.lock`, audit dependensi, dan CI. |

## 2. Inventaris aset dan ancaman

Skala: **L** = likelihood (Rendah/Sedang/Tinggi), **I** = impact (Rendah/Sedang/Tinggi). Risiko awal = kombinasi L × I sebelum hardening minggu ini.

| ID | Aset | Ancaman relevan | Kontrol yang ada setelah hardening | L awal | I awal | Risiko awal |
| --- | --- | --- | --- | :---: | :---: | :---: |
| A1 | Access token & refresh token | Dibaca dari SharedPreferences/file/backup pada perangkat root; bocor lewat log atau screenshot | `SecureTokenStore` (Keystore/Keychain via `flutter_secure_storage 11.2.0`), `AndroidOptions()` RSA-OAEP + AES-GCM, `IOSOptions(first_unlock_this_device)`, `allowBackup=false`, token tidak pernah ditampilkan/dilog, `FLAG_SECURE` | Sedang | Tinggi | **Tinggi** |
| A2 | Kredensial login (email & kata sandi) | Keylogger, phishing, password tersimpan di log/autofill, dikirim lewat HTTP | Password hanya di memori sementara dan dibersihkan setelah submit, `obscureText`, `autocorrect=false`, validasi panjang minimal, tidak dilog, transport HTTPS + pinning | Sedang | Tinggi | **Tinggi** |
| A3 | Data akademik/catatan pengguna | File cache/backup terbaca, screenshot layar sensitif, retensi berlebih | Tidak ada cache lokal untuk data akademik; `allowBackup=false`, `fullBackupContent=false`, `FLAG_SECURE` pada `MainActivity`; data minimization di `docs/privacy-review.md` | Sedang | Tinggi | **Tinggi** |
| A4 | Komunikasi API & sertifikat TLS | MITM dengan sertifikat palsu, downgrade ke cleartext, trust CA pengguna | `usesCleartextTraffic=false`, `network_security_config.xml` menolak cleartext dan hanya mempercayai CA sistem, `buildPinnedDio` memakai `SecurityContext(withTrustedRoots: false)`, `badCertificateCallback` selalu `false`, uji negatif CA tidak dipin | Sedang | Tinggi | **Tinggi** |
| A5 | Secrets & konfigurasi build (API key, keystore) | Hardcoded di kode, `.env` ter-commit, keystore ikut Git, nilai tercetak di log CI | `AppConfig` hanya membaca `API_BASE_URL` lewat `String.fromEnvironment`, `key.properties`/`*.jks`/`*.keystore`/`.env` di `.gitignore`, `config/dart_define.example.json`, secret scan di CI dan test statis | Rendah | Tinggi | **Sedang** |
| A6 | Binary/aplikasi release | Reverse engineering, modifikasi, membaca simbol/string | `--obfuscate --split-debug-info=build/symbols`, R8/ProGuard (`isMinifyEnabled`, `isShrinkResources`, `proguard-rules.pro`), signing release dibaca dari `android/key.properties` bila tersedia | Sedang | Sedang | **Sedang** |
| A7 | Log, screenshot, clipboard, telemetry | Token/PII bocor lewat log debug, screenshot, clipboard, atau analytics | `SafeLogger` hanya aktif di debug dan memanggil `LogSanitizer`; `LogSanitizer` menyamarkan JWT/Bearer/password/email/NIK/no. HP/query; tidak ada clipboard token; `FLAG_SECURE`; tidak ada analytics | Sedang | Tinggi | **Tinggi** |
| A8 | Sesi yang sudah logout/kedaluwarsa | Token lama masih berlaku di server, refresh gagal tetapi token lokal tertinggal | `SessionController`: refresh sukses merotasi token, refresh gagal membersihkan storage dan mengakhiri sesi, logout memanggil `revoke` dan selalu `clear()` di blok `finally` | Sedang | Tinggi | **Tinggi** |

## 3. Aktor dan jalur serangan

| Aktor | Motivasi | Jalur serangan | Kontrol utama |
| --- | --- | --- | --- |
| Penyerang dengan akses fisik | Mencuri sesi/data | Membaca storage/backup, screenshot, membuka aplikasi tanpa izin | Secure storage, `allowBackup=false`, `FLAG_SECURE`, logout membersihkan token |
| Penyerang jaringan (MITM) | Menyadap/memalsukan respons API | Sertifikat palsu, HTTP cleartext, DNS spoofing | TLS + certificate pinning, network security config, validasi `https` di `AppConfig` |
| Penyerang rantai pasok | Menyisipkan kode berbahaya | Dependensi usang/tidak jelas, paket transfer | Versi terkunci, `flutter pub outdated`, audit CI, review izin paket |
| Penyerang yang membongkar binary | Mengambil logika/rahasia | Decompile, string dump, baca simbol | Obfuscation, split debug info, R8, tidak ada secret di klien |
| Insider/CI yang tidak sengaja | Membocorkan kredensial | Commit `.env`, mencetak secret di pipeline | `.gitignore`, secret scan, dokumentasi variabel tanpa nilai |
| Pengguna jahat di perangkat root | Memodifikasi aplikasi/membaca memori | Frida, patching, dump memori | Tidak ada kontrol anti-tamper penuh; risiko sisa diterima/dicatat di `risk-register.md` |

## 4. Kebutuhan kontrol dan prioritas

1. **Prioritas tinggi (wajib sebelum rilis):** secure storage token, siklus hidup token (refresh/revoke/clear), TLS + certificate pinning, konfigurasi Android (`allowBackup`, `usesCleartextTraffic`, network security config, `FLAG_SECURE`), redaksi log.
2. **Prioritas sedang:** signing release dari `key.properties`, obfuscation + R8, higiene secrets, audit dependensi.
3. **Prioritas rendah / operasional:** monitoring kepatuhan, review berkala `pub outdated`, rotasi CA pin dan dokumentasi pemilik sertifikat.

## 5. Asumsi dan risiko residual

- Pin yang dibundel adalah **CA demo** untuk pengujian lokal, bukan CA produksi. Rotasi dan kepemilikan sertifikat dicatat di `risk-register.md`.
- Tanpa perangkat/emulator Android, demo `adb shell run-as` tidak dapat dijalankan; verifikasi pengganti dilakukan lewat unit test platform secure storage, uji HTTPS lokal, dan test statis konfigurasi Android (lihat `security-review.md`).
- Otorisasi dan rate limiting di server berada di luar repo ini dan tetap wajib diimplementasikan sebelum produksi.
