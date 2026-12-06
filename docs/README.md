<div align="center">

<img src="assets/logo-ikon.png" alt="Ikon RUANGKARYA" width="112" />

# Dokumentasi RUANGKARYA

**Ruang kerja sosial untuk orang yang membuat sesuatu.**

Platform jejaring sosial untuk pekerja kreatif, dibangun dengan Elixir,
Phoenix LiveView, dan MariaDB.

[![Uji](https://img.shields.io/badge/uji-356%20lulus-2ea44f)](TESTING.md)
[![Cakupan](https://img.shields.io/badge/cakupan-72%2C75%25-1f6feb)](TESTING.md)
[![Lisensi](https://img.shields.io/badge/lisensi-AGPL--3.0-b31b1b)](../LICENSE)

[README utama](../README.md) · [Mulai cepat](MULAI_CEPAT.md) · [Fitur](FITUR.md) · [Panduan pengguna](PANDUAN_PENGGUNA.md)

</div>

---

## Cara memakai dokumentasi ini

Dokumentasi ini ditulis untuk empat pembaca yang berbeda. Tidak semua orang perlu
membaca semuanya, jadi mulailah dari jalur yang paling dekat dengan pekerjaan Anda.

### Jalur 1 — Ingin mencoba aplikasinya

Cukup lima menit, tanpa menyentuh kode.

1. [MULAI_CEPAT.md](MULAI_CEPAT.md) — menjalankan aplikasi dari nol
2. [FITUR.md](FITUR.md) — apa saja yang bisa dilakukan
3. [PANDUAN_PENGGUNA.md](PANDUAN_PENGGUNA.md) — cara memakai setiap layar

### Jalur 2 — Ingin memahami cara kerjanya

Untuk yang menilai arsitektur atau hendak mengubah kode.

1. [ARSITEKTUR.md](ARSITEKTUR.md) — lapisan dan alasan di baliknya
2. [STRUKTUR_PROJECT.md](STRUKTUR_PROJECT.md) — peran setiap direktori
3. [DATABASE.md](DATABASE.md) dan [ERD.md](ERD.md) — model data
4. [REALTIME.md](REALTIME.md) — PubSub, Presence, dan alur pesan
5. [PANDUAN_DEVELOPER.md](PANDUAN_DEVELOPER.md) — konvensi dan cara menambah fitur

### Jalur 3 — Ingin memasang di server

1. [INSTALASI.md](INSTALASI.md) — penyiapan di tiga sistem operasi
2. [KONFIGURASI.md](KONFIGURASI.md) — setiap variabel lingkungan
3. [STORAGE.md](STORAGE.md) — penyimpanan berkas dan penggantian adapter
4. [DEPLOYMENT.md](DEPLOYMENT.md) — rilis OTP, systemd, Nginx, Docker
5. [KEAMANAN.md](KEAMANAN.md) — kendali yang harus diperiksa sebelum dibuka publik

### Jalur 4 — Ingin mengelola komunitas

1. [PANDUAN_ADMIN.md](PANDUAN_ADMIN.md) — panel moderasi langkah demi langkah
2. [KEAMANAN.md](KEAMANAN.md) — model peran dan jejak audit
3. [FAQ.md](FAQ.md) — pertanyaan yang paling sering muncul

## Peta dokumen

### Pengenalan

| Berkas | Isi | Untuk siapa |
| --- | --- | --- |
| [MULAI_CEPAT.md](MULAI_CEPAT.md) | Enam perintah sampai aplikasi berjalan | Semua orang |
| [FITUR.md](FITUR.md) | Setiap kemampuan, cara pakai, dan batasannya | Pengguna, penilai |
| [FAQ.md](FAQ.md) | Pertanyaan umum beserta jawaban singkat | Semua orang |

### Teknis

| Berkas | Isi | Untuk siapa |
| --- | --- | --- |
| [ARSITEKTUR.md](ARSITEKTUR.md) | Lapisan aplikasi, alur permintaan, keputusan desain | Developer |
| [STRUKTUR_PROJECT.md](STRUKTUR_PROJECT.md) | Peran setiap direktori dan berkas | Developer |
| [PANDUAN_DEVELOPER.md](PANDUAN_DEVELOPER.md) | Konvensi kode, pola LiveView, cara menambah fitur | Developer |
| [API.md](API.md) | Rute HTTP, peristiwa LiveView, topik PubSub, batas unggahan | Developer, integrator |
| [DATABASE.md](DATABASE.md) | Setiap tabel, kolom, indeks, dan kunci asing | Developer, DBA |
| [ERD.md](ERD.md) | Diagram relasi entitas | Developer, DBA |
| [AUTENTIKASI.md](AUTENTIKASI.md) | Alur masuk, token, sesi, keamanan akun | Developer, auditor |
| [REALTIME.md](REALTIME.md) | Topik PubSub, Presence, alur pesan | Developer |
| [STORAGE.md](STORAGE.md) | Abstraksi penyimpanan dan validasi berkas | Developer, operator |
| [TESTING.md](TESTING.md) | Strategi uji, struktur berkas, cakupan | Developer |

### Operasional

| Berkas | Isi | Untuk siapa |
| --- | --- | --- |
| [INSTALASI.md](INSTALASI.md) | Penyiapan rinci di Windows, macOS, Linux | Operator |
| [KONFIGURASI.md](KONFIGURASI.md) | Setiap kunci konfigurasi dan variabel lingkungan | Operator |
| [DEPLOYMENT.md](DEPLOYMENT.md) | Rilis OTP, systemd, Nginx, Docker | Operator |
| [KEAMANAN.md](KEAMANAN.md) | Kendali keamanan dan cara memverifikasinya | Operator, auditor |
| [AKSESIBILITAS.md](AKSESIBILITAS.md) | Target WCAG 2.2 AA, pengujian, rasio kontras | Developer, desainer |
| [TROUBLESHOOTING.md](TROUBLESHOOTING.md) | Masalah nyata beserta penyebab dan solusinya | Operator |
| [LISENSI_PIHAK_KETIGA.md](LISENSI_PIHAK_KETIGA.md) | Lisensi setiap dependensi dan aset | Auditor, operator |

### Penggunaan

| Berkas | Isi | Untuk siapa |
| --- | --- | --- |
| [PANDUAN_PENGGUNA.md](PANDUAN_PENGGUNA.md) | Panduan lengkap untuk pengguna akhir | Pengguna |
| [PANDUAN_ADMIN.md](PANDUAN_ADMIN.md) | Panduan untuk moderator dan administrator | Moderator |
| [KONTRIBUSI.md](KONTRIBUSI.md) | Alur kerja, standar kode, pengajuan perubahan | Kontributor |

## Konvensi penulisan

Seluruh dokumentasi mengikuti aturan yang sama agar mudah dirawat:

1. **Bahasa Indonesia.** Istilah teknis yang tidak punya padanan lazim tetap
   ditulis apa adanya (misalnya *LiveView*, *PubSub*, *changeset*), dengan
   penjelasan singkat pada kemunculan pertama.
2. **Setiap klaim dapat diperiksa.** Angka pada dokumen berasal dari kode atau
   dari aplikasi yang berjalan, bukan perkiraan. Bila sesuatu belum dikerjakan,
   dokumen menyebutnya apa adanya.
3. **Tangkapan layar diambil dari aplikasi nyata.** Berkas di
   [`screenshots/`](screenshots/) dihasilkan oleh
   [`test/peramban/ambil-tangkapan.mjs`](../test/peramban/ambil-tangkapan.mjs)
   dari server yang berjalan dengan data contoh.
4. **Nama berkas memakai huruf kapital.** Mengikuti kebiasaan repositori ini:
   `ARSITEKTUR.md`, bukan `arsitektur.md`.
5. **Tautan relatif.** Dokumen saling menautkan lewat nama berkas, bukan URL
   absolut, agar tetap bekerja pada salinan lokal.

## Status dokumentasi

| Aspek | Nilai |
| --- | --- |
| Jumlah dokumen | 24 berkas |
| Tangkapan layar | 30 berkas, semuanya dari aplikasi berjalan |
| Versi yang didokumentasikan | 1.0.2 |
| Terakhir diperiksa terhadap kode | Desember 2026 |

Bila Anda menemukan dokumen yang tidak lagi sesuai dengan kode, itu dianggap
cacat. Laporkan lewat [issue](https://github.com/hairift/Ruang-Karya-Media/issues)
atau kirim perubahan mengikuti [KONTRIBUSI.md](KONTRIBUSI.md).

## Lisensi

Dokumentasi ini, seperti kode sumbernya, dirilis dengan lisensi
[AGPL-3.0](../LICENSE). Anda bebas memakai dan mengubahnya, dengan kewajiban
membuka kembali kode bila versi modifikasi dijalankan sebagai layanan jaringan.

<div align="center">

[← Kembali ke README utama](../README.md)

</div>
