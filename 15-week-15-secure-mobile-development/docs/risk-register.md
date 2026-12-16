# Risk Register — Secure Campus Notes (Minggu 15)

**Tanggal:** 2026-12-16  
**Owner:** Muhammad Faiq Nabil Saputra (244107020025)  
**Skala:** L = likelihood, I = impact; level = Rendah / Sedang / Tinggi.

## 1. Ringkasan keputusan risiko

| ID | Risiko / temuan | L | I | Level | Keputusan | Justifikasi / rencana |
| --- | --- | :---: | :---: | :---: | --- | --- |
| R-01 | CA pin yang dibundel adalah CA demo lokal (`assets/certs/demo_api_ca.pem`), bukan CA produksi | Sedang | Tinggi | Sedang | **Diterima sementara (wajib diganti sebelum rilis)** | Diperlukan agar demo pinning dapat diuji tanpa backend. Sebelum rilis: ganti dengan CA produksi, catat masa berlaku, pemilik, dan prosedur rotasi (termasuk backup pin) |
| R-02 | `android/app/build.gradle.kts` memakai fallback debug signing bila `android/key.properties` tidak ada | Sedang | Tinggi | Sedang | **Diterima untuk verifikasi lokal; dilarang untuk distribusi** | Keystore release tidak tersedia di lingkungan praktikum. Build lokal hanya bukti kompilasi; distribusi wajib menyiapkan keystore + `key.properties` (di-ignore Git) |
| R-03 | Demo `adb shell run-as`/observasi `shared_prefs` pada perangkat tidak dijalankan karena tidak ada perangkat/emulator Android terhubung | Tinggi (belum terbukti) | Sedang | Sedang | **Terbuka — alternatif terdokumentasi** | Bukti pengganti: test `TestFlutterSecureStoragePlatform`, test statis manifest, test HTTPS pinning lokal, widget test + screenshot. Jalankan demo perangkat pada emulator/perangkat non-produksi sebelum rilis |
| R-04 | Otorisasi, rate limiting, audit log, dan revoke token di backend belum diimplementasikan di repo ini | Sedang | Tinggi | **Tinggi** | **Terbuka — tanggung jawab backend** | `HttpAuthRepository` sudah memiliki kontrak endpoint; aplikasi tidak boleh dianggap aman penuh tanpa kontrol server. Wajib uji IDOR/401/403/rate limit sebelum produksi |
| R-05 | Mode demo lokal memakai `DemoAuthRepository` dengan token sintetis, bukan backend nyata | Tinggi | Rendah | Sedang | **Diterima untuk demo akademik** | `USE_DEMO_BACKEND=false` + `API_BASE_URL` HTTPS mengaktifkan `HttpAuthRepository` dengan Dio terpin; demo tidak mengklaim autentikasi nyata |
| R-06 | Obfuscation dan R8 bukan enkripsi; penyerang dengan akses perangkat/root tetap dapat menganalisis binary atau memodifikasi aplikasi | Sedang | Sedang | Sedang | **Diterima (residual risk)** | Tidak ada enkripsi yang melindungi dari perangkat yang dikompromikan. Pertahankan token berumur pendek, verifikasi server, dan review berkala; anti-tamper penuh dinilai di luar cakupan minggu ini |
| R-07 | Kontrol screenshot (`FLAG_SECURE`) baru diterapkan di Android; iOS belum memiliki kontrol setara | Sedang | Sedang | Sedang | **Diterima sebagai batasan platform** | Lingkungan build/uji hanya Android; terapkan kontrol iOS (mis. blur saat app switcher) sebelum rilis iOS |
| R-08 | 9 paket memiliki versi lebih baru di luar constraint; belum ada audit CVE otomatis | Sedang | Sedang | Sedang | **Diterima sambil dipantau** | Dijalankan `flutter pub outdated`/`pub deps`; yang dipakai adalah versi terkunci terbaru yang kompatibel (`dio 5.11.1`, `flutter_secure_storage 11.2.0`). Audit dependensi sudah dimasukkan ke `.github/workflows/security-ci.yml` (root monorepo, aktif); review berkala setiap sprint |
| R-09 | Test otomatis tidak membuktikan keamanan runtime perangkat (hanya logika, kontrak, dan konfigurasi statis) | Sedang | Sedang | Sedang | **Diterima dengan uji manual terjadwal** | Test unit/widget/pinning lokal + verifikasi perangkat non-produksi pada sprint berikut; jangan memakai kredensial produksi di test otomatis |
| R-10 | `docs/evidence` dan screenshot dibuat dari test lokal, bukan dashboard/perangkat eksternal | Rendah | Rendah | Rendah | **Diterima dengan transparansi** | Semua bukti diberi label sumbernya; tidak ada klaim pengujian perangkat atau backend yang tidak dilakukan |

## 2. Risiko yang benar-benar diterima (keputusan sadar)

1. **R-06 — residual risk pasca-hardening:** aplikasi tidak mengklaim tahan terhadap perangkat root atau reverse engineering penuh. Justifikasi: obfuscation, R8, `FLAG_SECURE`, dan secure storage sudah menaikkan biaya serangan; anti-tamper penuh berbiaya tinggi dan dapat menimbulkan false positive pada perangkat mahasiswa. Kompensasi: token berumur pendek, otorisasi server wajib, tidak ada data sensitif di cache.
2. **R-07 — cakupan kontrol screenshot Android-only:** menerima bahwa iOS belum dilindungi screen capture pada iterasi ini. Justifikasi: target rilis praktikum dan pengujian hanya Android; dicatat sebagai pekerjaan wajib sebelum rilis iOS.
3. **R-05 — mode demo lokal:** risiko token sintetis diterima karena tidak ada kredensial/data nyata; aplikasi menampilkan mode demo secara eksplisit dan menyediakan jalur konfigurasi produksi.

## 3. Rencana penutupan risiko terbuka

| ID | Pemilik | Target | Kriteria selesai |
| --- | --- | --- | --- |
| R-01 | Mahasiswa + ops backend | Sebelum rilis | CA produksi diganti, dokumentasi masa berlaku/pemilik/rotasi + backup pin diperbarui, uji pinning ulang |
| R-02 | Mahasiswa | Sebelum unggah Play Console | `key.properties` + keystore release tersedia di luar repo; build release ditandatangani release; AAB diverifikasi `apksigner` |
| R-03 | Mahasiswa | Sprint berikut | Emulator/perangkat non-produksi terhubung; `adb shell run-as ... cat shared_prefs/FlutterSharedPreferences.xml` tidak memuat token; screenshot diblokir; bukti disamarkan |
| R-04 | Tim backend | Sebelum produksi | Endpoint login/refresh/logout memiliki rate limit, validasi input, otorisasi objek, audit log, dan revoke token; uji 401/403/IDOR lulus |
| R-08 | Mahasiswa | Setiap sprint | `flutter pub outdated` ditinjau; dependensi kritis diperbarui dengan test regresi |

## 4. Catatan keputusan

Tidak ada risiko tinggi yang dibiarkan tanpa rencana. R-04 adalah satu-satunya risiko tinggi terbuka dan secara eksplisit berada di luar kode klien; aplikasi tidak boleh dipublikasikan sebagai layanan produksi sebelum kontrol server dan item R-01/R-02/R-03 ditutup. Keputusan ini disetujui oleh pemilik repo pada 2026-12-16.
