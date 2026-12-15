# Mini Project / Industry Challenge — Security Review Skenario Klinik Kampus

**Skenario:** Aplikasi mobile **Klinik Sehat Polinema** untuk mahasiswa melihat jadwal layanan, mengisi keluhan awal, dan menerima pengingat obat. Review disusun dalam satu sprint (5 hari kerja) sebelum rilis internal.

## 1. Tiga aset paling kritis dan ancamannya

| Aset kritis | Mengapa kritis | Ancaman utama | Dampak jika gagal |
| --- | --- | --- | --- |
| **Rekam keluhan & riwayat kunjungan** | Data kesehatan termasuk kategori data pribadi spesifik (UU PDP) | Akses tidak sah dari perangkat hilang/root, backup terbuka, screenshot, atau IDOR pada endpoint riwayat | Kebocoran data kesehatan, sanksi hukum, kehilangan kepercayaan pasien |
| **Token sesi mahasiswa/petugas klinik** | Memberi akses ke data medis dan aksi jadwal | Pencurian token dari storage/log, sesi tidak dicabut saat logout, refresh token tidak dirotasi | Pengambilalihan akun, akses data pasien lain |
| **Ketersediaan jadwal & pengingat obat** | Kesalahan jadwal dapat membahayakan kesehatan | Manipulasi respons API (MITM), cache lokal kedaluwarsa ditampilkan sebagai jadwal aktif | Kesalahan konsumsi obat, keluhan medis |

## 2. Dua kontrol wajib

1. **Secure storage + siklus hidup token di server:** token hanya di Keystore/Keychain, tidak pernah di `SharedPreferences`/log; access token berumur pendek, refresh dirotasi dan dicabut saat logout/ganti perangkat; otorisasi dan rate limit ditegakkan di backend (bukan hanya menyembunyikan tombol).
2. **TLS ketat + certificate pinning dengan rotasi + hardening Android:** wajib HTTPS, `network_security_config` menolak cleartext dan CA pengguna, Dio pinning ke CA yang dikelola, `allowBackup=false`, `FLAG_SECURE`, serta build release ter-obfuscate dengan `--split-debug-info`.

## 3. Dua risiko yang secara sadar diterima

| Risiko diterima | Alasan keputusan | Kompensasi / syarat |
| --- | --- | --- |
| **Tidak ada anti-root/anti-tamper penuh pada MVP** | Biaya engineering dan false positive pada perangkat mahasiswa tinggi untuk sprint pertama; tidak ada solusi anti-root yang tahan lama | Data medis tidak di-cache lokal, `FLAG_SECURE`, token berumur pendek, deteksi anomali/rate limit di server, audit log akses; evaluasi ulang sebelum fitur rekam medis lengkap |
| **Pinning tidak diterapkan untuk endpoint pihak ketiga (mis. peta/jadwal eksternal)** | Sertifikat pihak ketiga tidak dikendalikan dan rotasinya di luar kendali tim; pinning salah dapat memutus layanan saat sertifikat berganti | Endpoint pihak ketiga hanya menerima data non-sensitif; data medis hanya lewat API sendiri yang dipin; dokumentasikan daftar domain dan review kuartalan |

## 4. Rencana verifikasi satu sprint

| Hari | Aktivitas | Output / kriteria lulus |
| --- | --- | --- |
| 1 | Inventaris aset, endpoint, permission, dependensi; perbarui threat model | Threat model + risk register disetujui reviewer |
| 2 | Review statis kode & konfigurasi (manifest, network config, signer, `.gitignore`, secret scan) | `flutter analyze --fatal-infos` bersih; 0 secret hardcoded; temuan tercatat |
| 3 | Implementasi kontrol wajib: secure storage, refresh/revoke, pinning, `FLAG_SECURE` | Unit test storage/sesi/pinning lulus; test negatif CA tidak dipin lulus |
| 4 | Uji perangkat non-produksi: `adb shell run-as` inventaris `shared_prefs`, uji logout/refresh gagal, screenshot diblokir, uji jaringan MITM dengan proxy | Bukti tersamarkan di `screenshots/`; tidak ada token di `shared_prefs`/log |
| 5 | Regresi alur utama, build release ter-obfuscate, perbarui risk register | `flutter test` lulus, build release berhasil, keputusan risiko sisa ditandatangani pemilik produk |

## 5. Trade-off keamanan, kegunaan, dan jadwal

- **Keamanan vs kegunaan:** pinning dan `FLAG_SECURE` hampir tidak terasa pengguna; sebaliknya, mewajibkan biometrik setiap membuka rekam medis menambah friksi dan berisiko menurunkan adopsi. Untuk sprint pertama, biometrik ditunda dan diganti token berumur pendek + login ulang saat sesi berakhir.
- **Keamanan vs jadwal:** menambah proses rotasi pin dan keystore release membutuhkan koordinasi ops; dikerjakan paralel dengan pengembangan fitur dan tidak memblokir rilis internal selama CA produksi dan signing sudah disiapkan. Build release tanpa `key.properties` hanya untuk verifikasi lokal, bukan distribusi.
- **Keamanan vs biaya operasional:** audit dependensi dan rotasi pin dijadwalkan di CI/kuartalan; tanpa itu, kontrol akan cepat usang. Keputusan sadar: menerima dua risiko di atas dengan kompensasi, bukan mengabaikannya.
