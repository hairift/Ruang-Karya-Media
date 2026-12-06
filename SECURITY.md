# Kebijakan Keamanan

## Versi yang didukung

| Versi | Didukung |
| --- | --- |
| 1.0.x | Ya |
| < 1.0 | Tidak |

Perbaikan keamanan diterbitkan untuk cabang `main` dan versi minor terakhir. Bila Anda menjalankan versi lama, perbarui ke rilis terbaru sebelum melaporkan masalah yang mungkin sudah diperbaiki.

## Melaporkan kerentanan

**Jangan membuka issue publik untuk kerentanan keamanan.** Issue publik dapat dilihat siapa pun sebelum perbaikan tersedia.

Gunakan salah satu jalur berikut:

1. **GitHub Security Advisory** (cara utama)
   Buka `https://github.com/hairift/Ruang-Karya-Media/security/advisories/new`. Laporan melalui jalur ini bersifat privat dan hanya terlihat oleh pemelihara.

2. **Email**
   Bila Anda tidak memiliki akun GitHub, kirim ke alamat yang tercantum pada profil `https://github.com/hairift` dengan subjek yang menyebut "RuangKarya Security".

Sertakan pada laporan:

- Deskripsi kerentanan dan dampaknya.
- Langkah yang tepat untuk mereproduksi, termasuk permintaan HTTP atau urutan klik bila berlaku.
- Versi yang terdampak, serta versi Elixir/OTP dan MariaDB.
- Bukti konsep bila ada. Jangan menyertakan data pribadi pengguna lain.
- Saran perbaikan bila Anda memilikinya.

## Yang diharapkan setelah laporan

| Tahap | Target waktu |
| --- | --- |
| Konfirmasi penerimaan laporan | 3 hari kerja |
| Penilaian awal dan tingkat keparahan | 7 hari kerja |
| Perbaikan untuk kerentanan kritis | 14 hari kerja |
| Perbaikan untuk kerentanan lain | Rilis berikutnya |
| Pengungkapan publik | Setelah perbaikan tersedia, dengan persetujuan pelapor |

Waktu di atas adalah target, bukan jaminan. Bila sebuah laporan membutuhkan perubahan skema atau koordinasi rilis yang lebih luas, pemelihara akan memberi tahu perkembangannya.

## Cakupan

Termasuk dalam cakupan:

- Pengambilalihan akun tanpa kredensial yang sah.
- Eskalasi hak akses, termasuk mencapai panel moderasi tanpa peran yang sesuai.
- Kebocoran data pengguna lain, termasuk akses ke kiriman privat atau pesan yang bukan haknya.
- Eksekusi kode dari jarak jauh, injeksi SQL, atau injeksi perintah.
- Cross-site scripting yang tersimpan maupun yang dipantulkan.
- Cross-site request forgery pada aksi yang mengubah data.
- Bypass otorisasi pada aksi apa pun, termasuk memanggil *event* LiveView secara langsung.
- Melewati pembatasan percobaan masuk atau pembatasan laju.
- Unggahan berkas yang memungkinkan eksekusi atau pembacaan berkas di luar direktori unggahan.
- Kebocoran rahasia, kunci, atau token melalui log, pesan galat, atau respons HTTP.
- Kelemahan pada alur reset kata sandi atau verifikasi email.

Tidak termasuk dalam cakupan:

- Laporan yang hanya berisi keluaran pemindai otomatis tanpa penjelasan dampak.
- Kekurangan pada header yang tidak memiliki dampak nyata (misalnya tidak adanya `x-frame-options` ketika CSP sudah menetapkan `frame-ancestors 'none'`).
- Serangan yang membutuhkan akses fisik ke perangkat pengguna.
- Rekayasa sosial terhadap pengguna atau pemelihara.
- Pengiriman email massal ke akun milik orang lain.
- Serangan penolakan layanan yang membutuhkan lalu lintas dalam jumlah besar.
- Masalah pada layanan pihak ketiga yang tidak dikendalikan proyek ini.
- Konfigurasi penerapan yang salah di sisi pengguna, misalnya `SECRET_KEY_BASE` yang bocor karena disimpan di repositori publik.

## Prinsip yang dipegang

RuangKarya menangani keamanan dengan asumsi bahwa klien tidak dapat dipercaya.

1. **Otorisasi di server.** Setiap aksi yang mengubah data memeriksa hak akses di server. Menyembunyikan tombol di antarmuka adalah kenyamanan, bukan mekanisme keamanan. Memanggil *event* LiveView secara langsung tanpa hak akses tetap ditolak.

2. **Tidak ada SQL yang dirakit dari string.** Seluruh kueri memakai Ecto dengan parameter terikat. Tidak ada `fragment` yang menyisipkan masukan pengguna.

3. **Escape secara bawaan.** HEEx meng-*escape* seluruh nilai yang disisipkan ke templat. `raw/1` tidak dipakai pada data yang berasal dari pengguna.

4. **Rahasia hanya dari lingkungan.** Tidak ada kredensial di dalam kode atau repositori. `.env` dikecualikan oleh `.gitignore`, dan `.env.example` hanya memuat nama variabel tanpa nilai nyata.

5. **Galat tidak membocorkan detail.** Pada produksi, galat internal tidak ditampilkan ke pengguna. Pesan untuk pengguna bersifat umum; detailnya masuk ke log.

6. **Validasi masukan berlapis.** Changeset memvalidasi bentuk data; basis data menegakkan keunikan dan integritas lewat indeks dan kunci asing. Keduanya diperlukan.

7. **Pesan setara untuk mencegah enumerasi.** Baik email terdaftar maupun tidak, pesan pada alur masuk dan reset kata sandi tetap sama.

8. **Berkas divalidasi berdasarkan isi.** Jenis berkas ditentukan dari *magic byte*, bukan ekstensi atau `Content-Type` yang dapat dipalsukan.

## Kendali yang sudah diterapkan

| Area | Kendali |
| --- | --- |
| Kata sandi | bcrypt dengan biaya adaptif; panjang 12–72 bita |
| Sesi | Token bertanda tangan; 14 hari dengan "ingat saya"; dapat diakhiri per perangkat |
| CSRF | `protect_from_forgery` pada seluruh pipeline peramban |
| CSP | Nonce per permintaan; `default-src 'self'`; `frame-ancestors 'none'`; `object-src 'none'` |
| Header | `x-content-type-options: nosniff`; `referrer-policy: strict-origin-when-cross-origin`; HSTS di produksi |
| Pembatasan laju | Masuk: 5 percobaan per 5 menit per IP+email. Reset kata sandi: 3 per 15 menit |
| Token | Verifikasi email 15 menit; reset kata sandi 15 menit; sesi 14 hari |
| Unggahan | Validasi *magic byte*; batas 8 MB; nama berkas aman; tidak ada eksekusi dari direktori unggahan |
| Otorisasi | Diperiksa di server pada setiap aksi; IDOR diuji pada kiriman dan proyek |
| Audit | Jejak audit menambah-saja untuk seluruh tindakan moderasi |
| Dependensi | `mix deps.audit` dan `mix hex.audit` dijalankan berkala; Dependabot aktif |

Rincian teknis dan cara memverifikasi setiap kendali ada di `docs/KEAMANAN.md`.

## Yang dapat Anda lakukan sebagai operator

Keamanan juga bergantung pada cara aplikasi diterapkan.

- Jangan pernah menjalankan `mix ecto.reset` atau `priv/repo/seeds.exs` pada basis data produksi.
- Simpan `SECRET_KEY_BASE` di pengelola rahasia, bukan di berkas yang dapat terbaca publik. Bila bocor, ganti dan pahami bahwa seluruh sesi lama akan berakhir.
- Jalankan di belakang *reverse proxy* dengan TLS. Jangan melayani aplikasi langsung lewat HTTP.
- Batasi akses jaringan ke MariaDB; jangan buka port 3306 ke internet.
- Perbarui dependensi secara berkala dan ikuti pengumuman keamanan Erlang/Elixir.
- Pantau log untuk pola percobaan masuk yang gagal berulang.
- Cadangkan basis data dan direktori unggahan, lalu uji pemulihannya.

## Pengungkapan

Setelah perbaikan tersedia, pemelihara akan:

1. Menerbitkan rilis perbaikan.
2. Menulis catatan pada `CHANGELOG.md` tanpa detail eksploitasi.
3. Menerbitkan GitHub Security Advisory.
4. Menyebutkan pelapor pada advisory bila diinginkan.

Mohon jangan mengungkapkan detail kerentanan secara publik sebelum perbaikan tersedia. Bila Anda merasa laporan tidak ditangani dalam waktu yang wajar, kirim pengingat sebelum mempertimbangkan pengungkapan.

## Terima kasih

Laporan yang bertanggung jawab membuat perangkat lunak ini lebih aman bagi semua orang yang memakainya untuk memperlihatkan karya.
