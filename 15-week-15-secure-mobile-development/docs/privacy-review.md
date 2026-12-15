# Privacy Review & Data Minimization — Secure Campus Notes

**Tanggal:** 2026-12-16  
**Acuan:** Prinsip data minimization, UU No. 27 Tahun 2022 tentang Pelindungan Data Pribadi, dan pedoman OWASP MASVS/MASTG untuk penyimpanan serta logging.

## 1. Inventaris data yang diproses

| Data | Sumber | Tujuan | Lokasi penyimpanan | Retensi | Klasifikasi |
| --- | --- | --- | --- | --- | --- |
| Email login | Input pengguna | Identitas login | Hanya di memori/permintaan login; tidak disimpan lokal | Selama sesi | Konfidensial |
| Kata sandi | Input pengguna | Autentikasi | Hanya di memori sementara; field controller dibersihkan setelah submit | Tidak disimpan | Terbatas |
| Access token | Respons login/refresh | Otorisasi API | Secure storage (Keystore/Keychain) | Sampai logout/kedaluwarsa | Terbatas |
| Refresh token | Respons login/refresh | Perpanjangan sesi | Secure storage, dirotasi saat refresh | Sampai logout/revoke | Terbatas |
| Status sesi (panjang token) | Turunan token | Umpan balik UI | Memori | Selama sesi | Internal |
| Log debug | Aplikasi | Diagnosis | Hanya debug, disamarkan `LogSanitizer` | Tidak disimpan permanen | Internal |
| Catatan akademik | Fitur aplikasi | Bukan bagian demo ini | Tidak ada penyimpanan lokal pada demo ini | — | Konfidensial |

Tidak ada analytics, Crashlytics, iklan, atau pengiriman data ke pihak ketiga dalam proyek Minggu 15 ini.

## 2. Prinsip privasi

- **Tujuan terbatas:** data yang dikumpulkan hanya email, password sementara, dan token sesi untuk fungsi autentikasi. Tidak ada data lain yang dikumpulkan "untuk berjaga-jaga".
- **Transparansi:** layar login menjelaskan bahwa mode demo lokal membuat token acak dan menyimpannya di secure storage perangkat, bukan di `SharedPreferences`.
- **Persetujuan & kebijakan:** aplikasi demo tidak mengumpulkan data pengguna nyata; tidak ada endpoint produksi yang dipanggil. Untuk produksi, kebijakan privasi dan dasar hukum pemrosesan wajib disiapkan pengendali data.
- **Retensi:** token dihapus saat logout, refresh gagal, atau data sesi parsial saat aplikasi dibuka. Tidak ada retensi log persisten.
- **Keamanan berlapis:** secure storage, TLS + pinning, `allowBackup=false`, `FLAG_SECURE`, redaksi log, dan validasi input.

## 3. Klasifikasi data dan perlakuan

| Klasifikasi | Contoh di aplikasi | Perlakuan |
| --- | --- | --- |
| Publik | Nama aplikasi, teks bantuan | Boleh ditampilkan; tidak ada cache khusus. |
| Internal | Preferensi non-sensitif (tidak dipakai pada demo) | Boleh penyimpanan lokal terbatas. |
| Konfidensial | Email, catatan akademik (fitur lanjutan) | Tidak disimpan lokal pada demo; produksi wajib enkripsi/akses ketat. |
| Terbatas | Access/refresh token, kata sandi | Secure storage / memori sementara, retensi pendek, redaksi log, tidak pernah tampil di UI. |

## 4. Log, screenshot, dan clipboard

- `SafeLogger` hanya menulis saat `kDebugMode == true` dan meneruskan pesan/field ke `LogSanitizer`.
- `LogSanitizer.sanitize` + `sanitizeField` menyamarkan JWT, Bearer token, pasangan `password/token/secret/api_key`, email, NIK 16 digit, nomor HP Indonesia, dan query bertanda tangan. Field UI menampilkan token hanya sebagai `*** (n karakter)`.
- Tidak ada `print` di `lib/` (diverifikasi `config_and_android_hardening_test.dart`).
- `MainActivity` memasang `FLAG_SECURE` sehingga screenshot/screen recording layar aplikasi dicegah di Android.
- Token tidak disalin ke clipboard; input password dibersihkan setelah submit.
- Tangkapan layar di `screenshots/` dihasilkan dari widget test dengan data sintetis dan tidak memuat token/kredensial asli.

## 5. Kesenjangan dan tindak lanjut

| Kesenjangan | Dampak privasi | Tindakan |
| --- | --- | --- |
| Backend produksi & kebijakan retensi server belum ada | Belum ada bukti pencabutan/penghapusan data di server | Implementasikan revoke/audit log/retensi di backend; uji end-to-end sebelum rilis |
| `FLAG_SECURE` baru di Android | iOS belum memiliki kontrol screenshot setara | Terima sebagai risiko sisa; terapkan kontrol iOS sebelum rilis lintas platform |
| Mode demo lokal membuat token sintetis | Tidak menguji data nyata | Ganti dengan `USE_DEMO_BACKEND=false` + `API_BASE_URL` HTTPS produksi saat backend tersedia |
| Belum ada perangkat fisik untuk uji storage | Bukti runtime perangkat belum ada | Uji pada emulator/perangkat non-produksi; jalankan `adb shell run-as` untuk inventaris `shared_prefs` (lihat langkah di `security-review.md`) |
