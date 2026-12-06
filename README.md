<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/logo-lengkap-gelap.png">
  <img src="docs/assets/logo-lengkap-terang.png" alt="RUANGKARYA — Your Space to Create" width="320">
</picture>

# RUANGKARYA

**Ruang kerja sosial untuk orang yang membuat sesuatu.**

Platform jejaring sosial untuk pekerja kreatif: tempat memperlihatkan karya,
menerima kritik yang membangun, membangun portofolio proyek, dan menemukan
kolaborator.

[![Elixir](https://img.shields.io/badge/Elixir-1.20-4B275F?logo=elixir&logoColor=white)](https://elixir-lang.org/)
[![Phoenix](https://img.shields.io/badge/Phoenix-1.8-FD4F00?logo=phoenixframework&logoColor=white)](https://www.phoenixframework.org/)
[![LiveView](https://img.shields.io/badge/Phoenix%20LiveView-1.2-6E4AFF)](https://hexdocs.pm/phoenix_live_view)
[![MariaDB](https://img.shields.io/badge/MariaDB-11.4%2B-003545?logo=mariadb&logoColor=white)](https://mariadb.org/)
[![Tailwind CSS](https://img.shields.io/badge/Tailwind%20CSS-4-06B6D4?logo=tailwindcss&logoColor=white)](https://tailwindcss.com/)
[![Uji](https://img.shields.io/badge/uji-356%20lulus-2ea44f)](#12-pengujian)
[![Cakupan](https://img.shields.io/badge/cakupan-72%2C75%25-1f6feb)](#12-pengujian)
[![Lisensi](https://img.shields.io/badge/lisensi-AGPL--3.0-b31b1b)](LICENSE)

[Fitur](#3-fitur) · [Tangkapan layar](#2-tangkapan-layar) · [Instalasi](#8-instalasi) · [Dokumentasi](docs/README.md) · [Kontribusi](#20-kontribusi)

</div>

---

Antarmuka berbahasa Indonesia, dengan mode terang dan gelap yang dirancang
terpisah, bukan hasil pembalikan warna.

![Beranda RuangKarya](docs/screenshots/beranda.png)


## Daftar isi

1. [Ringkasan](#1-ringkasan)
2. [Tangkapan layar](#2-tangkapan-layar)
3. [Fitur](#3-fitur)
4. [Tumpukan teknologi](#4-tumpukan-teknologi)
5. [Arsitektur](#5-arsitektur)
6. [Struktur direktori](#6-struktur-direktori)
7. [Persyaratan sistem](#7-persyaratan-sistem)
8. [Instalasi](#8-instalasi)
9. [Konfigurasi](#9-konfigurasi)
10. [Basis data](#10-basis-data)
11. [Akun contoh](#11-akun-contoh)
12. [Pengujian](#12-pengujian)
13. [Penyimpanan berkas](#13-penyimpanan-berkas)
14. [Realtime](#14-realtime)
15. [Keamanan](#15-keamanan)
16. [Aksesibilitas](#16-aksesibilitas)
17. [Tema dan identitas visual](#17-tema-dan-identitas-visual)
18. [Dokumentasi](#18-dokumentasi)
19. [Deployment](#19-deployment)
20. [Kontribusi](#20-kontribusi)
21. [Lisensi](#21-lisensi)

## 1. Ringkasan

RuangKarya adalah aplikasi web lengkap untuk komunitas kreatif. Bukan purwarupa, bukan kerangka kosong: setiap tombol yang terlihat berfungsi, setiap halaman memiliki keadaan memuat, kosong, dan galat, dan setiap aksi yang mengubah data diperiksa otorisasinya di server.

Yang membedakannya dari jejaring sosial umum:

- **Umpan balik terstruktur.** Kiriman dapat secara eksplisit meminta masukan dengan jenis tertentu: UI/UX, tinjauan kode, kritik desain, tinjauan fotografi. Masukan yang membantu dapat ditandai, dan permintaan dapat ditutup setelah cukup.
- **Portofolio sebagai warga kelas satu.** Proyek punya galeri, tonggak pencapaian, anggota dengan peran, dan pembaruan berkala. Bukan sekadar kumpulan gambar.
- **Kolaborasi dengan alur.** Peluang dibuka, lamaran dikirim, diterima atau ditolak, dan anggota tim dikelola. Semua tercatat.
- **Realtime yang sungguh realtime.** Pesan, indikator menulis, tanda dibaca, dan notifikasi berjalan lewat WebSocket, bukan polling.

## 2. Tangkapan layar

Seluruh tangkapan layar diambil dari aplikasi yang benar-benar berjalan dengan data contoh, bukan dari gambar rancangan.

### Halaman publik

| Beranda publik | Masuk | Daftar |
| --- | --- | --- |
| ![Beranda publik](docs/screenshots/beranda-publik.png) | ![Masuk](docs/screenshots/masuk.png) | ![Daftar](docs/screenshots/daftar.png) |

| Tentang | Tentang (mode gelap) |
| --- | --- |
| ![Halaman tentang](docs/screenshots/tentang.png) | ![Halaman tentang mode gelap](docs/screenshots/tentang-gelap.png) |

### Umpan dan penemuan

| Beranda | Mode gelap | Jelajah |
| --- | --- | --- |
| ![Beranda](docs/screenshots/beranda.png) | ![Mode gelap](docs/screenshots/beranda-gelap.png) | ![Jelajah](docs/screenshots/jelajah.png) |

| Pencarian | Umpan balik | Simpanan |
| --- | --- | --- |
| ![Pencarian](docs/screenshots/pencarian.png) | ![Umpan balik](docs/screenshots/umpan-balik.png) | ![Simpanan](docs/screenshots/simpanan.png) |

### Karya dan profil

| Profil | Menyunting profil | Detail kiriman |
| --- | --- | --- |
| ![Profil](docs/screenshots/profil.png) | ![Menyunting profil](docs/screenshots/profil-sunting.png) | ![Detail kiriman](docs/screenshots/postingan-detail.png) |

| Editor kiriman | Daftar proyek | Detail proyek |
| --- | --- | --- |
| ![Editor kiriman](docs/screenshots/postingan-baru.png) | ![Daftar proyek](docs/screenshots/proyek.png) | ![Detail proyek](docs/screenshots/proyek-detail.png) |

### Kolaborasi dan komunikasi

| Kolaborasi | Pesan | Percakapan |
| --- | --- | --- |
| ![Kolaborasi](docs/screenshots/kolaborasi.png) | ![Pesan](docs/screenshots/pesan.png) | ![Percakapan](docs/screenshots/percakapan.png) |

| Notifikasi | Pengaturan |
| --- | --- |
| ![Notifikasi](docs/screenshots/notifikasi.png) | ![Pengaturan](docs/screenshots/pengaturan.png) |

### Tampilan seluler

| Beranda seluler | Pesan seluler |
| --- | --- |
| ![Beranda seluler](docs/screenshots/seluler-beranda.png) | ![Pesan seluler](docs/screenshots/seluler-pesan.png) |

### Panel moderasi

| Dasbor | Laporan | Pengguna |
| --- | --- | --- |
| ![Dasbor admin](docs/screenshots/admin-dasbor.png) | ![Laporan](docs/screenshots/admin-laporan.png) | ![Pengguna](docs/screenshots/admin-pengguna.png) |

| Konten | Jejak audit |
| --- | --- |
| ![Konten](docs/screenshots/admin-konten.png) | ![Jejak audit](docs/screenshots/admin-audit.png) |

## 3. Fitur

### Autentikasi

Pendaftaran dengan verifikasi email, masuk dengan opsi "ingat saya", keluar, lupa dan atur ulang kata sandi, ubah kata sandi, manajemen sesi, penonaktifan dan penghapusan akun. Nama pengguna dan email unik. Kata sandi 12–72 bita disimpan sebagai hash bcrypt. Pembatasan percobaan masuk 5 kali per 5 menit, dan pesan galat yang setara untuk email tidak dikenal maupun kata sandi salah sehingga tidak dapat dipakai menebak keberadaan akun.

### Profil

Avatar, gambar sampul, bio, lokasi, situs web, tautan sosial berlabel, keahlian, dan status ketersediaan. Statistik pengikut, yang diikuti, karya, dan proyek. Profil dapat disetel publik atau privat, dan karya pada profil privat hanya terlihat oleh pengikut.

### Umpan sosial

Lima tab: Untuk Anda, Mengikuti, Terbaru, Populer, dan Jelajah. Penyaring kategori, halaman tagar, dan pemuatan bertahap. Draf tidak pernah muncul di umpan mana pun, termasuk umpan pemiliknya.

### Kiriman

Teks, satu gambar, galeri, pembaruan proyek, pameran karya, dan permintaan umpan balik. Draf, terbit, tagar, sebutan, kategori, visibilitas, sematkan, bagikan ulang, simpan. Setiap gambar wajib memiliki teks alternatif.

### Interaksi sosial

Suka, komentar, balasan bersarang hingga tiga tingkat, sebutan, bagikan ulang, simpan, ikuti, daftar pengikut dan yang diikuti, penanda saling mengikuti, blokir, dan bisukan. Blokir bersifat dua arah dan menyeluruh; bisukan bersifat senyap dan satu arah.

### Umpan balik kreatif

Enam jenis permintaan masukan, penandaan masukan yang membantu, dan penutupan permintaan setelah selesai. Halaman `/feedback` mengumpulkan seluruh permintaan yang masih terbuka.

### Portofolio proyek

Empat status proyek, galeri gambar, tonggak pencapaian berurutan, anggota dengan peran Pemilik/Pemelihara/Kontributor, dan pembaruan berkala. Hak kelola diperiksa per peran di server.

### Kolaborasi

Peluang dengan peran, keahlian yang diharapkan, dan kuota. Lamaran dengan pesan pengantar. Penerimaan menambahkan pelamar sebagai anggota proyek; penolakan dan pembatalan tercatat. Kuota tim ditegakkan.

### Pesan realtime

Percakapan langsung dan grup, status daring lewat Phoenix Presence, indikator sedang menulis, tanda dibaca, hitungan belum dibaca, reaksi, balasan berkutip, lampiran gambar, penghapusan pesan dengan penanda, dan percakapan yang diblokir.

### Notifikasi realtime

Sembilan jenis notifikasi, hitungan belum dibaca pada bilah atas, penandaan dibaca satu per satu atau seluruhnya, preferensi per jenis, dan penggabungan notifikasi sejenis yang berulang. Aksi terhadap diri sendiri tidak pernah menghasilkan notifikasi.

### Pencarian dan penemuan

Pencarian gabungan untuk kiriman, proyek, dan pengguna, dengan hasil dikelompokkan. Pencarian tagar lewat `#` dan pengguna lewat `@`. Halaman jelajah menampilkan karya pilihan, proyek aktif, dan akun yang sedang berkarya.

### Pelaporan dan moderasi

Pelaporan pengguna, kiriman, komentar, dan pesan. Panel moderasi dengan dasbor, antrean laporan berpenyaring, detail laporan dengan riwayat, tindakan pengguna (batasi, tangguhkan, larang, pulihkan), peninjauan konten, dan jejak audit yang tidak dapat disunting.

### Pengaturan

Visibilitas profil, siapa yang dapat mengirim pesan, siapa yang dapat menyebut, preferensi notifikasi per jenis, perubahan email dengan konfirmasi, perubahan kata sandi dengan verifikasi kata sandi saat ini, dan daftar sesi aktif.

## 4. Tumpukan teknologi

| Lapisan | Teknologi | Keterangan |
| --- | --- | --- |
| Bahasa | Elixir 1.17+ | Diuji pada 1.20.5 |
| Runtime | Erlang/OTP 27+ | Diuji pada OTP 29 |
| Web | Phoenix 1.8 | Endpoint, router, controller, channel |
| Antarmuka | Phoenix LiveView 1.2 | Seluruh halaman interaktif, tanpa SPA terpisah |
| Templat | HEEx | HTML dengan validasi saat kompilasi |
| Gaya | Tailwind CSS 4 | Token warna lewat `@theme`, varian gelap lewat `data-theme` |
| JavaScript | Esbuild, minimal | Hanya untuk *hook* LiveView: salin tautan, gulir otomatis, pratinjau gambar, hitung karakter |
| Basis data | MariaDB 11.4+ | Satu-satunya basis data, lewat Ecto dan MyXQL |
| Realtime | Phoenix PubSub, Phoenix Presence | Topik per pengguna dan per percakapan |
| Surel | Swoosh | Adapter Local di pengembangan, SMTP atau API di produksi |
| Gambar | stb_image | Resize dan thumbnail lewat NIF, tanpa ImageMagick |
| Sandi | bcrypt_elixir | Hash adaptif |
| Uji | ExUnit | 350 uji pada 29 berkas |
| Ikon | Lucide | SVG sebaris, bukan font ikon |
| Huruf | Inter, Fraunces | Woff2 yang dihosting sendiri, lisensi SIL OFL |

Tidak ada Redis, tidak ada Node.js saat berjalan, tidak ada layanan eksternal wajib.

## 5. Arsitektur

```
Peramban
   │  HTTP + WebSocket
   ▼
Phoenix Endpoint  ──►  Plug Keamanan (CSP + nonce)
   │
   ├─► Controller        (halaman publik, autentikasi sesi)
   └─► LiveView          (seluruh antarmuka interaktif)
            │
            ▼
        Context           (Posts, Social, Profiles, Projects,
                           Collaborations, Messaging, Notifications,
                           Moderation, Accounts, Search, Media)
            │
            ▼
          Ecto  ──►  MyXQL  ──►  MariaDB
            │
            └─►  PubSub  ──►  LiveView lain (notifikasi, pesan)
```

Aturan yang dipegang:

1. LiveView dan controller tidak pernah menyentuh `Repo` secara langsung. Semua akses data lewat konteks.
2. Otorisasi diperiksa di server. Menyembunyikan tombol adalah tambahan kenyamanan, bukan mekanisme keamanan.
3. Operasi yang menyentuh lebih dari satu tabel dibungkus transaksi.
4. Penyimpanan berkas melewati abstraksi `RuangKarya.Storage`, sehingga penggantian ke object storage tidak menyentuh kode domain.

Penjelasan lengkap ada di `docs/ARSITEKTUR.md`.

## 6. Struktur direktori

```
ruang-karya/
├── assets/
│   ├── css/app.css              Token warna, tipografi, komponen dasar
│   ├── js/app.js                Inisialisasi hook LiveView
│   └── vendor/                  Pustaka JS sebaris
├── config/
│   ├── config.exs               Konfigurasi umum
│   ├── dev.exs                  Basis data lokal, watcher aset
│   ├── test.exs                 Basis data uji, adapter surel Test
│   ├── prod.exs                 force_ssl, digest aset
│   └── runtime.exs              Variabel lingkungan saat runtime
├── docs/                        Dokumentasi lengkap + tangkapan layar
├── lib/
│   ├── ruang_karya/             Lapisan domain
│   │   ├── accounts/            Skema pengguna, token, sesi
│   │   ├── posts/               Kiriman, komentar, suka, tagar
│   │   ├── profiles/            Profil, keahlian, tautan
│   │   ├── projects/            Proyek, tonggak, anggota, pembaruan
│   │   ├── collaborations/      Peluang, lamaran
│   │   ├── messaging/           Percakapan, pesan, reaksi
│   │   ├── notifications/       Notifikasi, preferensi
│   │   ├── moderation/          Laporan, tindakan, audit
│   │   ├── storage/             Adapter penyimpanan lokal
│   │   └── *.ex                 Konteks dan utilitas
│   └── ruang_karya_web/
│       ├── components/          Komponen inti, ikon, tata letak
│       ├── controllers/         Halaman publik, sesi
│       ├── live/                Seluruh LiveView
│       ├── plugs/               Plug keamanan (CSP)
│       ├── user_auth.ex         Hook autentikasi dan otorisasi
│       └── router.ex            Peta rute
├── priv/
│   ├── repo/migrations/         9 migrasi, 34 tabel
│   ├── repo/seeds.exs           Data contoh
│   └── static/                  Aset terbangun, unggahan, huruf
├── test/                        350 uji
├── .env.example                 Templat variabel lingkungan
├── Dockerfile
├── docker-compose.yml
└── mix.exs
```

Rincian per direktori ada di `docs/STRUKTUR_PROJECT.md`.

## 7. Persyaratan sistem

| Komponen | Versi minimum | Catatan |
| --- | --- | --- |
| Elixir | 1.17 | Diuji pada 1.20.5 |
| Erlang/OTP | 27 | Diuji pada 29 |
| MariaDB | 11.4 | Diuji pada 13.0 |
| Alat kompilasi C | — | `build-essential` atau Visual Studio Build Tools, untuk NIF |
| RAM | 1 GB | 2 GB lebih nyaman |

Tidak diperlukan Node.js. Tailwind dan Esbuild diunduh sebagai binari mandiri oleh `mix`.

## 8. Instalasi

```bash
git clone https://github.com/hairift/Ruang-Karya-Media.git
cd Ruang-Karya-Media

mix deps.get
mix ecto.setup          # create, migrate, seed
mix assets.setup
mix assets.build
mix phx.server
```

Buka `http://localhost:4000`.

Satu perintah alternatif:

```bash
mix setup               # deps.get, ecto.setup, assets.setup, assets.build
mix phx.server
```

### Menyiapkan MariaDB

```sql
CREATE DATABASE ruang_karya_dev
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE USER 'ruangkarya'@'localhost' IDENTIFIED BY 'ruangkarya_dev';
GRANT ALL PRIVILEGES ON ruang_karya_dev.* TO 'ruangkarya'@'localhost';
GRANT ALL PRIVILEGES ON ruang_karya_test.* TO 'ruangkarya'@'localhost';
FLUSH PRIVILEGES;
```

`utf8mb4` wajib. Tanpa itu, emoji dan aksara di luar Basic Multilingual Plane akan gagal disimpan.

Langkah lengkap untuk Windows, macOS, dan Linux ada di `docs/INSTALASI.md`.

## 9. Konfigurasi

Konfigurasi pengembangan berada di `config/dev.exs`. Untuk produksi, seluruh nilai sensitif dibaca dari variabel lingkungan lewat `config/runtime.exs`.

| Variabel | Wajib di produksi | Keterangan |
| --- | --- | --- |
| `DATABASE_URL` | Ya | `ecto://pengguna:sandi@host/basisdata` |
| `SECRET_KEY_BASE` | Ya | Hasil `mix phx.gen.secret` |
| `PHX_HOST` | Ya | Domain publik |
| `PHX_SERVER` | Ya (rilis) | `true` untuk menyalakan endpoint |
| `PORT` | Tidak | Bawaan `4000` |
| `POOL_SIZE` | Tidak | Bawaan `10` |
| `ECTO_IPV6` | Tidak | `true` bila basis data hanya IPv6 |
| `DNS_CLUSTER_QUERY` | Tidak | Untuk clustering multi-node |
| `STORAGE_ADAPTER` | Tidak | Modul adapter penyimpanan |

Salin `.env.example` menjadi `.env` lalu sesuaikan. Berkas `.env` sudah dikecualikan oleh `.gitignore`.

Rincian setiap kunci ada di `docs/KONFIGURASI.md`.

## 10. Basis data

MariaDB adalah satu-satunya basis data. Skema terdiri dari 34 tabel dalam 9 migrasi.

| Kelompok | Tabel |
| --- | --- |
| Autentikasi | `users`, `users_tokens` |
| Profil | `profiles`, `profile_skills`, `profile_links`, `follows`, `blocks`, `mutes` |
| Kiriman | `posts`, `post_media`, `comments`, `likes`, `bookmarks`, `hashtags`, `post_hashtags`, `reposts` |
| Proyek | `projects`, `project_media`, `project_milestones`, `project_members`, `project_updates` |
| Kolaborasi | `collaboration_opportunities`, `collaboration_requests` |
| Pesan | `conversations`, `conversation_participants`, `messages`, `message_reactions`, `message_reads` |
| Notifikasi | `notifications`, `notification_preferences` |
| Moderasi | `reports`, `moderation_actions`, `audit_logs` |

Prinsip yang dipegang:

- Kunci asing dinyatakan dengan `on_delete` yang dipilih sadar, bukan dibiarkan bawaan.
- Kolom unik memakai indeks unik di tingkat basis data, bukan hanya validasi di changeset.
- Indeks gabungan untuk kueri yang sering dipakai, misalnya `(user_id, inserted_at)` pada `notifications`.
- Gambar tidak pernah disimpan sebagai *blob*; hanya jalur relatif yang disimpan.
- Penghapusan pengguna memakai `on_delete: :delete_all` pada tabel anak agar tidak ada data yatim.

ERD lengkap ada di `docs/ERD.md`; penjelasan setiap kolom ada di `docs/DATABASE.md`.

### Catatan khusus MariaDB

MySQL dan MariaDB tidak mendukung opsi `conflict_target` milik PostgreSQL. Pola yang benar:

```elixir
Repo.insert(changeset, on_conflict: :nothing)
Repo.insert_all(Like, [%{user_id: id_pengguna, post_id: id_kiriman}], on_conflict: :nothing)
```

Keduanya diterjemahkan menjadi `INSERT IGNORE`. Konsekuensinya, hasil `{:ok, struct}` dapat memiliki `id` bernilai `nil` bila baris tidak disisipkan, sehingga kode yang menaikkan penghitung harus memeriksa keberadaan baris lebih dahulu.

## 11. Akun contoh

`priv/repo/seeds.exs` membuat enam akun, dua belas kiriman, empat proyek, tiga peluang kolaborasi, tiga percakapan, dan data moderasi.

| Email | Nama pengguna | Peran |
| --- | --- | --- |
| `nara@ruangkarya.id` | `narapradipta` | member |
| `bagas@ruangkarya.id` | `bagaspratama` | member |
| `sinta@ruangkarya.id` | `sintalarasati` | member |
| `damar@ruangkarya.id` | `damarwijaya` | member |
| `soraya@ruangkarya.id` | `sorayahadi` | member |
| `admin@ruangkarya.id` | `adminruang` | admin |

Kata sandi seluruh akun: `Kata-sandi-panjang-123`.

Skrip seed bersifat idempoten: bila akun `nara@ruangkarya.id` sudah ada, skrip dilewati tanpa mengubah apa pun.

Jangan menjalankan seed pada basis data produksi yang berisi data nyata. Akun contoh memakai kata sandi yang diketahui publik.

## 12. Pengujian

```bash
mix test                 # 350 uji, 29 berkas
mix test --cover         # laporan cakupan
mix test path/to/file.exs:42
mix precommit            # format, compile --warnings-as-errors, test
```

| Lapisan | Berkas | Uji |
| --- | --- | --- |
| Domain (konteks, skema) | 8 | 144 |
| Controller | 4 | 18 |
| LiveView | 15 | 138 |
| Autentikasi | 2 | 35 |
| Keamanan | 1 | 15 |
| **Total** | **29** | **350** |

Cakupan baris 72,36 persen, dengan ambang minimum 70 persen yang ditegakkan oleh `mix test --cover`. Angka ini dihitung atas seluruh modul, termasuk templat HEEx. Modul inti seperti `Accounts`, `Posts`, `Messaging`, `Notifications`, `FeedLive`, `UserAuth`, dan `Plugs.Keamanan` berada di atas 90 persen.

Cakupan mencakup jalur berhasil dan jalur gagal, otorisasi dari sisi pemilik dan bukan pemilik, validasi unggahan berbasis *magic byte*, header CSP dengan nonce per permintaan, pembatasan percobaan masuk, dan perlindungan IDOR.

Tidak ada uji yang di-*skip* untuk membuat hasil tampak hijau.

Rincian ada di `docs/TESTING.md`.

## 13. Penyimpanan berkas

Berkas disimpan secara lokal di `priv/static/uploads`, di belakang abstraksi `RuangKarya.Storage`. Kontraknya empat fungsi: `simpan/3`, `hapus/1`, `baca/1`, dan `url/1`. Mengganti ke penyimpanan objek kompatibel S3 berarti menambah satu modul adapter dan mengubah satu baris konfigurasi; tidak ada kode domain yang perlu disentuh.

Yang ditangani otomatis:

- Validasi jenis berdasarkan *magic byte*, bukan ekstensi atau `Content-Type`.
- Batas 8 MB untuk gambar dan 10 MB untuk dokumen lampiran pesan.
- Lampiran pesan menerima gambar serta dokumen PDF, DOC, DOCX, XLS, XLSX, PPT, PPTX, TXT, CSV, dan ZIP, paling banyak empat berkas per pesan.
- Penyajian berkas lewat `Plug.Static`, dengan direktori `uploads` terdaftar pada `static_paths/0` agar gambar tidak tampil rusak.
- Resize hingga sisi terpanjang 1600 piksel, dengan versi 640 piksel dan 400 piksel.
- Nama berkas aman, bebas dari upaya *path traversal*.
- Pembersihan berkas ketika kiriman atau avatar diganti.

Catatan kuota: penyimpanan lokal berbagi ruang dengan sistem berkas aplikasi. Pada penerapan dengan banyak unggahan, pantau penggunaan disk, dan pertimbangkan penyimpanan objek sebelum ruang menipis. Rincian ada di `docs/STORAGE.md`.

## 14. Realtime

Realtime dibangun di atas Phoenix PubSub dan Phoenix Presence, tanpa layanan tambahan.

| Fitur | Mekanisme |
| --- | --- |
| Notifikasi | Topik `pengguna:<id>`, dikirim saat suka, komentar, balasan, pengikut baru, sebutan, kolaborasi, dan tindakan moderasi |
| Pesan | Topik `percakapan:<id>`, dengan pembaruan hitungan belum dibaca |
| Indikator menulis | Pesan sementara pada topik percakapan, kedaluwarsa otomatis |
| Tanda dibaca | Baris pada `message_reads`, disiarkan ke peserta lain |
| Status daring | Phoenix Presence pada topik percakapan |
| Hitungan pada bilah atas | Dihitung ulang lewat PubSub, bukan polling |

Notifikasi sejenis yang berulang dalam jendela waktu singkat digabung, sehingga sepuluh suka pada satu kiriman tidak menghasilkan sepuluh baris.

Rincian ada di `docs/REALTIME.md`.

## 15. Keamanan

| Area | Penanganan |
| --- | --- |
| Kata sandi | bcrypt dengan biaya adaptif, 12–72 bita |
| Sesi | Token bertanda tangan, 14 hari dengan "ingat saya", dapat diakhiri per perangkat |
| CSRF | `protect_from_forgery` pada seluruh pipeline peramban |
| XSS | HEEx meng-*escape* secara bawaan; `raw/1` tidak dipakai pada masukan pengguna |
| SQL injection | Ecto dengan *query* berparameter; tidak ada SQL yang dirakit dari string |
| CSP | Nonce per permintaan, `default-src 'self'`, `frame-ancestors 'none'` |
| Header | `x-content-type-options: nosniff`, `referrer-policy`, HSTS di produksi |
| Otorisasi | Diperiksa di server pada setiap aksi yang mengubah data |
| IDOR | Setiap akses berdasarkan id memverifikasi kepemilikan atau peran |
| Percobaan masuk | 5 kali per 5 menit per kombinasi IP dan email |
| Reset kata sandi | 3 kali per 15 menit |
| Enumerasi akun | Pesan setara untuk email terdaftar dan tidak |
| Unggahan | Validasi *magic byte*, batas ukuran, nama berkas aman |
| Rahasia | Hanya dari variabel lingkungan; `.env` dikecualikan dari repositori |
| Pesan galat | Tidak membocorkan detail internal pada produksi |

Rincian dan cara verifikasinya ada di `docs/KEAMANAN.md`. Untuk melaporkan kerentanan, ikuti `SECURITY.md`.

## 16. Aksesibilitas

Target WCAG 2.2 AA.

- HTML semantik: `header`, `nav`, `main`, `article`, `aside`, `footer`, dengan hierarki judul yang benar.
- Tautan "Lewati ke konten utama" sebagai elemen pertama pada setiap halaman.
- Seluruh fungsi dapat dicapai dengan papan tunas, dengan garis fokus yang terlihat.
- Setiap gambar memiliki teks alternatif; teks alternatif wajib diisi saat mengunggah.
- Dialog dan menu memiliki perangkap fokus, penutupan dengan `Esc`, dan pengembalian fokus.
- Status tidak disampaikan lewat warna saja; selalu disertai teks atau ikon.
- `prefers-reduced-motion` dihormati.
- Tata letak bertahan pada perbesaran teks 200%.
- `aria-live` dipakai untuk pembaruan yang tidak dipicu pengguna, seperti hitungan notifikasi.
- Responsif dari 360 px hingga 1440 px, dengan bilah navigasi bawah khusus seluler.

Rincian pengujian dan rasio kontras ada di `docs/AKSESIBILITAS.md`.

## 17. Tema dan identitas visual

Arah desain: platform sosial editorial modern. Minimalis, tenang, dan profesional. Tanpa gradien berlebihan, tanpa efek kaca, tanpa emoji sebagai ikon antarmuka.

| Peran | Terang | Gelap |
| --- | --- | --- |
| Latar utama | Warm Canvas `#F5F3EE` | Midnight Navy `#202B43` |
| Teks utama | Midnight Navy `#202B43` | Warm Canvas `#F5F3EE` |
| Aksen utama | Lavender `#A58AE0` | Lavender `#A58AE0` |
| Aksen sekunder | Soft Clay `#D7A77A` | Soft Clay `#D7A77A` |
| Status positif | Sage Green `#718D82` | Sage Green `#718D82` |

Mode gelap bukan hasil pembalikan warna. Latar memakai navy gelap, permukaan dinaikkan dengan variasi kecerahan, dan kontras teks diukur ulang terhadap latar barunya.

Dua keluarga huruf: **Inter** untuk antarmuka dan **Fraunces** untuk judul. Keduanya berlisensi SIL Open Font License dan dihosting sendiri, tanpa permintaan ke pihak ketiga.

Ikon memakai Lucide sebagai SVG sebaris, sehingga warnanya mengikuti `currentColor` dan tidak memerlukan permintaan jaringan tambahan.

## 18. Dokumentasi

Seluruh dokumentasi berada di `docs/`, dalam Bahasa Indonesia. Mulailah dari
[`docs/README.md`](docs/README.md) yang memetakan setiap dokumen menurut jalur
pembaca: yang ingin mencoba, yang ingin memahami kode, yang ingin memasang di
server, dan yang mengelola komunitas.

### Pengenalan

| Berkas | Isi |
| --- | --- |
| [`README.md`](docs/README.md) | Indeks dokumentasi dan jalur baca |
| [`MULAI_CEPAT.md`](docs/MULAI_CEPAT.md) | Enam perintah sampai aplikasi berjalan |
| [`FITUR.md`](docs/FITUR.md) | Daftar fitur dan cara memakainya |
| [`FAQ.md`](docs/FAQ.md) | Pertanyaan umum beserta jawaban singkat |

### Teknis

| Berkas | Isi |
| --- | --- |
| [`ARSITEKTUR.md`](docs/ARSITEKTUR.md) | Lapisan aplikasi, alasan desain, alur data |
| [`STRUKTUR_PROJECT.md`](docs/STRUKTUR_PROJECT.md) | Peran setiap direktori dan berkas |
| [`PANDUAN_DEVELOPER.md`](docs/PANDUAN_DEVELOPER.md) | Konvensi kode, pola LiveView, cara menambah fitur |
| [`API.md`](docs/API.md) | Rute HTTP, peristiwa LiveView, topik PubSub, batas unggahan |
| [`DATABASE.md`](docs/DATABASE.md) | Setiap tabel dan kolom, indeks, kunci asing |
| [`ERD.md`](docs/ERD.md) | Diagram relasi entitas |
| [`AUTENTIKASI.md`](docs/AUTENTIKASI.md) | Alur masuk, token, sesi, keamanan akun |
| [`REALTIME.md`](docs/REALTIME.md) | Topik PubSub, Presence, alur pesan |
| [`STORAGE.md`](docs/STORAGE.md) | Abstraksi penyimpanan, validasi, penggantian adapter |
| [`TESTING.md`](docs/TESTING.md) | Strategi uji, struktur berkas, cakupan |

### Operasional

| Berkas | Isi |
| --- | --- |
| [`INSTALASI.md`](docs/INSTALASI.md) | Penyiapan di Windows, macOS, dan Linux |
| [`KONFIGURASI.md`](docs/KONFIGURASI.md) | Setiap kunci konfigurasi dan variabel lingkungan |
| [`DEPLOYMENT.md`](docs/DEPLOYMENT.md) | Rilis OTP, systemd, Nginx, Docker |
| [`KEAMANAN.md`](docs/KEAMANAN.md) | Kendali keamanan dan cara memverifikasinya |
| [`AKSESIBILITAS.md`](docs/AKSESIBILITAS.md) | Target WCAG, pengujian, rasio kontras |
| [`TROUBLESHOOTING.md`](docs/TROUBLESHOOTING.md) | Masalah nyata dan solusinya |
| [`LISENSI_PIHAK_KETIGA.md`](docs/LISENSI_PIHAK_KETIGA.md) | Lisensi setiap dependensi dan aset |

### Penggunaan

| Berkas | Isi |
| --- | --- |
| [`PANDUAN_PENGGUNA.md`](docs/PANDUAN_PENGGUNA.md) | Panduan untuk pengguna akhir |
| [`PANDUAN_ADMIN.md`](docs/PANDUAN_ADMIN.md) | Panduan untuk moderator dan administrator |
| [`KONTRIBUSI.md`](docs/KONTRIBUSI.md) | Alur kerja, standar kode, pengajuan perubahan |

## 19. Deployment

```bash
export MIX_ENV=prod
export SECRET_KEY_BASE=$(mix phx.gen.secret)

mix deps.get --only prod
mix compile
mix assets.deploy
mix release
```

Jalankan migrasi sebelum menyalakan rilis:

```bash
bin/ruang_karya eval "RuangKarya.Release.migrate()"
bin/ruang_karya start
```

Persyaratan minimum di depan aplikasi:

- `PHX_SERVER=true`
- `DATABASE_URL`, `SECRET_KEY_BASE`, `PHX_HOST`
- *Reverse proxy* yang meneruskan `Upgrade`, `Connection`, dan `X-Forwarded-Proto`
- `proxy_read_timeout` panjang agar WebSocket tidak terputus setiap 60 detik
- Volume persisten untuk `priv/static/uploads`

Tersedia `Dockerfile` dua tahap dan `docker-compose.yml` untuk lingkungan percobaan:

```bash
docker compose up -d
docker compose exec app bin/ruang_karya eval "RuangKarya.Release.migrate()"
```

Langkah lengkap, termasuk unit systemd, konfigurasi Nginx, dan daftar periksa sebelum go-live, ada di `docs/DEPLOYMENT.md`.

## 20. Kontribusi

```bash
git checkout -b fitur/nama-singkat
# kerjakan perubahan
mix format
mix compile --warnings-as-errors
mix test
git commit -m "Menambahkan penyaring tanggal pada daftar laporan"
```

Aturan pokok:

- Komentar, dokumentasi, dan teks antarmuka dalam Bahasa Indonesia.
- Nama fungsi dan variabel buatan sendiri memakai Bahasa Indonesia; nama pustaka tidak diubah.
- Setiap perubahan perilaku disertai uji.
- LiveView tidak mengakses `Repo` secara langsung.
- Otorisasi diperiksa di server.
- Dokumentasi diperbarui bersama kode.

Rincian ada di `docs/KONTRIBUSI.md` dan `CONTRIBUTING.md`.

## 21. Lisensi

Hak cipta (C) 2026 Muhammad Arif Triyana.

Dirilis di bawah GNU Affero General Public License v3.0. Teks lengkap ada di `LICENSE`.

Lisensi ini mewajibkan siapa pun yang menjalankan versi modifikasi dari perangkat lunak ini sebagai layanan jaringan untuk menyediakan kode sumbernya kepada pengguna layanan tersebut.

### Atribusi aset

| Aset | Lisensi | Sumber |
| --- | --- | --- |
| Inter | SIL Open Font License 1.1 | rsms.me/inter |
| Fraunces | SIL Open Font License 1.1 | undesign.xyz |
| Lucide Icons | ISC | lucide.dev |
| Tailwind CSS | MIT | tailwindcss.com |
| Phoenix Framework | MIT | phoenixframework.org |
