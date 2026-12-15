# AI Prompt Challenge & Refactoring Challenge

**Tanggal:** 2026-12-16  
**Kebijakan:** AI dipakai untuk hipotesis review awal; setiap temuan diverifikasi manual terhadap kode, dokumentasi paket, dan test yang benar-benar dijalankan. Tidak ada token, kredensial, data pribadi, atau URL privat yang dikirim ke AI.

## 1. Prompt yang dipakai

```text
Peran: reviewer keamanan aplikasi mobile.
Konteks: aplikasi Flutter, autentikasi JWT, Dio, penyimpanan lokal.
Tugas: petakan potongan kode berikut ke OWASP Mobile Top 10 (2024).
Untuk setiap temuan, berikan: kategori, alasan, dampak, bukti yang perlu diperiksa,
dan langkah verifikasi. Tandai ketidakpastian. Jangan mengarang API atau perilaku paket.

Kode (sudah disamarkan):
```

## 2. Konteks kode yang disamarkan (baseline review)

Potongan berikut adalah **representasi antipola yang disamarkan** untuk latihan review, bukan kode final dan tidak memuat rahasia nyata:

```dart
// CONTOH TERDISANITASI - bukan kode final
final prefs = await SharedPreferences.getInstance();
await prefs.setString('token', accessToken);
print('login token=$accessToken password=$password');

final dio = Dio(BaseOptions(baseUrl: 'http://api.example.test'));
dio.httpClientAdapter = IOHttpClientAdapter(
  createHttpClient: () => HttpClient()
    ..badCertificateCallback = (_, __, ___) => true,
);

const storage = FlutterSecureStorage(
  aOptions: AndroidOptions(encryptedSharedPreferences: true),
);

Future<void> logout() async {
  await prefs.remove('token');
}
```

## 3. Temuan AI awal dan verifikasi manual

| ID AI | Kategori OWASP Mobile Top 10 (2024) | Hipotesis temuan | Verifikasi manual | Keputusan |
| --- | --- | --- | --- | --- |
| AI-01 | M9 Insecure Data Storage / M1 Improper Credential Usage | Token di `SharedPreferences` dapat dibaca pada perangkat root/backup | Diperiksa: kode final tidak mengimpor `shared_preferences`; `config_and_android_hardening_test.dart` memindai seluruh `lib/` dan lulus. Token dipindah ke `SecureTokenStore` | **Diterima & diperbaiki** |
| AI-02 | M6 Inadequate Privacy Controls | `print` membocorkan token, password, PII | Diperiksa: test statis menolak `print(`; `SafeLogger` hanya debug dan `LogSanitizer` diuji dengan JWT/Bearer/email/NIK/HP | **Diterima & diperbaiki** |
| AI-03 | M5 Insecure Communication | HTTP cleartext + `badCertificateCallback` selalu `true` mematikan TLS | Diperiksa: `AppConfig.validate()` menolak non-HTTPS; `buildPinnedDio` memakai `withTrustedRoots: false` dan callback `false`; uji HTTPS lokal positif/negatif lulus | **Diterima & diperbaiki** |
| AI-04 | M1/M10 | Token/sesi tidak dicabut saat logout; kegagalan refresh meninggalkan token lokal | Diperiksa: `SessionController` memanggil `revoke`, selalu `clear()` di `finally`, dan menghapus token saat refresh gagal; 9 test session lulus | **Diterima & diperbaiki** |
| AI-05 | M8 Security Misconfiguration | Manifest default mengizinkan backup/cleartext; tidak ada network config; screenshot diizinkan | Diperiksa: `AndroidManifest.xml` aktual, `network_security_config.xml`, `MainActivity.kt`; test statis memverifikasi `allowBackup=false`, `usesCleartextTraffic=false`, `FLAG_SECURE` | **Diterima & diperbaiki** |
| AI-06 | M2 Inadequate Supply Chain Security | Dependensi usang berpotensi rentan | Dijalankan `flutter pub outdated` dan `flutter pub deps`; tidak ada paket tanpa sumber jelas; 9 paket punya versi lebih baru tetapi masih kompatibel constraint. Dicatat di risk register, audit dimasukkan ke CI | **Diterima sebagian (dipantau)** |
| AI-07 | M7 Insufficient Binary Protections | Release tanpa obfuscation mudah dibongkar | Diverifikasi dengan build release `--obfuscate --split-debug-info=build/symbols` dan konfigurasi R8/ProGuard di `android/app/build.gradle.kts` | **Diterima & diperbaiki** |

## 4. Koreksi terhadap rekomendasi AI / modul

| Rekomendasi awal | Alasan ditolak/dikoreksi | Bukti verifikasi |
| --- | --- | --- |
| `AndroidOptions(encryptedSharedPreferences: true)` | Opsi tersebut sudah dihapus pada `flutter_secure_storage 11.2.0`; memakai opsi itu tidak akan mengompilasi. Paket versi ini menyediakan default `AndroidOptions()` dengan RSA-OAEP + AES-GCM | Dibaca dari `README.md` dan `lib/options/android_options.dart` paket 11.2.0 di pub cache; kode final memakai `AndroidOptions(resetOnError: true, migrateOnAlgorithmChange: true, preferencesKeyPrefix: 'secure_campus_notes')` dan `flutter analyze` bersih |
| Memakai `badCertificateCallback = ... => true` saat debug agar HTTPS lokal jalan | Membatalkan manfaat TLS dan berisiko terbawa ke release | Uji negative pinning memakai CA lokal terpisah; callback final selalu `false` dan diuji dengan CA tidak dipin (ditolak) serta CA dipin (diterima) |
| Cukup `allowBackup=false` untuk melindungi data | Backup saja tidak menutup cleartext, screenshot, atau CA pengguna | Ditambahkan `network_security_config.xml`, `usesCleartextTraffic=false`, `FLAG_SECURE`, test statis, dan uji pinning |
| Menyimpan refresh token hanya di memori | Menghilangkan persistensi sesi yang wajar dan tidak menyelesaikan risiko storage; lebih baik secure storage + rotasi + clear saat gagal/logout | Diuji di `session_controller_test.dart` dan `secure_token_store_test.dart` |
| Menambah `encryptedSharedPreferences` atau enkripsi buatan sendiri untuk data | Kriptografi buatan sendiri berisiko (M10); gunakan mekanisme OS melalui paket terpelihara | `SecureTokenStore` hanya membungkus `FlutterSecureStorage`; tidak ada implementasi cipher manual di `lib/` |

## 5. Refactoring Challenge

**Temuan prioritas tinggi yang dipilih:** SEC-001 (token di penyimpanan biasa) dan SEC-004/SEC-003 (logging dan konfigurasi jaringan/Android) dari `security-review.md`.

**Refactor yang dilakukan:**

1. **Penyimpanan:** `TokenStore` dijadikan `abstract interface class`; `SecureTokenStore` membungkus `FlutterSecureStorage` dengan opsi platform eksplisit dan hanya menghapus dua key milik aplikasi. `FakeTokenStore` dipakai di test.
2. **Siklus hidup sesi:** `SessionController` memisahkan login/refresh/logout; token tidak pernah diekspos ke UI (hanya `LogSanitizer.redactToken`); refresh gagal menghapus token; logout mencabut lalu tetap membersihkan lokal.
3. **Redaksi log:** `SafeLogger` (debug-only, injectable sink) + `LogSanitizer` (`sanitize`, `sanitizeField`, `sanitizeMap`, `redactToken`).
4. **Jaringan & platform:** `buildPinnedDio` dengan CA dari aset; `AndroidManifest.xml`, `network_security_config.xml`, `MainActivity.kt`, dan `build.gradle.kts` diperkeras.

**Bukti verifikasi:**

- `test/log_sanitizer_test.dart` — 7 test (redaksi token/PII, logger disabled, field sensitif).
- `test/secure_token_store_test.dart` — 3 test (simpan/baca, clear selektif, opsi platform).
- `test/session_controller_test.dart` — 9 test (restore, validasi, login, refresh sukses/gagal, logout sukses/gagal revoke).
- `test/pinned_dio_test.dart` — 3 test (CA dipin diterima, CA tidak dipin ditolak, CA kosong ditolak).
- `test/config_and_android_hardening_test.dart` — 7 test (URL HTTPS, manifest, network config, `FLAG_SECURE`, `.gitignore`, tidak ada SharedPreferences/callback longgar/print/secret hardcoded).
- `test/widget_test.dart` — 2 test (alur login/refresh/logout tanpa token mentah, restore sesi).

**Keputusan akhir:** seluruh rekomendasi yang lolos verifikasi diterapkan; rekomendasi yang tidak sesuai versi paket/berisiko ditolak dan dicatat di atas. Tidak ada AI-generated code yang dianggap benar tanpa dijalankan melalui `dart format`, `flutter analyze --fatal-infos`, dan `flutter test`.
