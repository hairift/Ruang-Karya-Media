# Struktur Proyek

Dokumen ini menjelaskan susunan berkas dan alasan di baliknya, sehingga
kontributor baru dapat menemukan tempat yang tepat untuk perubahan.

## Gambaran tingkat atas

```
ruang-karya/
├── assets/                 Aset frontend
│   ├── css/app.css         Tailwind dan token desain
│   ├── js/app.js           Titik masuk JavaScript
│   ├── js/hooks.js         Hook LiveView
│   └── vendor/topbar.js    Bilah kemajuan navigasi
├── config/                 Konfigurasi Elixir
├── docs/                   Dokumentasi dan tangkapan layar
├── lib/
│   ├── ruang_karya/        Lapisan domain (context dan skema)
│   └── ruang_karya_web/    Lapisan web (router, LiveView, komponen)
├── priv/
│   ├── gettext/            Terjemahan
│   ├── repo/
│   │   ├── migrations/     Migrasi basis data
│   │   └── seeds.exs       Data contoh
│   └── static/             Berkas statis, termasuk unggahan
├── test/                   Pengujian ExUnit
├── mix.exs                 Definisi proyek dan dependensi
└── .env.example            Contoh variabel lingkungan
```

## Lapisan domain: `lib/ruang_karya/`

Setiap context memiliki satu berkas utama dan satu direktori berisi skema Ecto.

| Berkas | Isi |
| --- | --- |
| `accounts.ex` | Pendaftaran, sesi, token, peran, status akun |
| `profiles.ex` | Profil, keahlian, tautan, pengaturan tampilan |
| `social.ex` | Mengikuti, memblokir, membisukan |
| `posts.ex` | Postingan, umpan, komentar, suka, simpanan, tagar |
| `projects.ex` | Proyek, galeri, tonggak, anggota, catatan |
| `collaborations.ex` | Peluang kolaborasi dan lamaran |
| `messaging.ex` | Percakapan, pesan, lampiran, reaksi |
| `notifications.ex` | Notifikasi dan preferensi |
| `moderation.ex` | Laporan, tindakan, catatan audit |
| `search.ex` | Pencarian lintas entitas |
| `media.ex` | Validasi dan pengolahan gambar |
| `storage.ex` | Antarmuka penyimpanan berkas |
| `rate_limiter.ex` | Pembatas laju berbasis ETS |
| `kategori.ex` | Katalog kategori bersama |
| `slug.ex` | Pembuatan slug yang aman dari tabrakan |
| `text.ex` | Pengolahan teks: ekstraksi tagar, penyebutan, peringkasan |

Skema Ecto berada di subdirektori sesuai context, misalnya
`lib/ruang_karya/posts/post.ex` dan `lib/ruang_karya/posts/comment.ex`.

## Lapisan web: `lib/ruang_karya_web/`

```
ruang_karya_web/
├── components/
│   ├── core_components.ex   Komponen dasar: tombol, input, modal, tabel
│   ├── icon.ex              Ikon Lucide sebagai SVG sebaris
│   ├── layouts.ex           Tata letak aplikasi dan pengalih tema
│   ├── layouts/root.html.heex  Kerangka HTML
│   └── ui.ex                Komponen khusus: kartu postingan, avatar, tagar
├── controllers/
│   ├── page_controller.ex   Halaman publik: beranda dan tentang
│   └── user_session_controller.ex  Masuk dan keluar
├── live/
│   ├── admin_live/          Panel moderasi dan administrasi
│   ├── collaboration_live/  Daftar, detail, formulir peluang
│   ├── message_live/        Daftar percakapan dan ruang pesan
│   ├── post_live/           Formulir dan detail postingan
│   ├── profile_live/        Profil publik, pengikut, penyuntingan
│   ├── project_live/        Daftar, detail, formulir proyek
│   ├── user_live/           Pendaftaran, masuk, konfirmasi, reset sandi
│   ├── shell.ex             Aksi bersama dan data tata letak
│   ├── feed_live/           Beranda berumpan
│   ├── bookmark_live/       Simpanan
│   ├── notification_live/   Notifikasi
│   ├── feedback_live/       Permintaan umpan balik
│   ├── explore_live/        Jelajah
│   ├── search_live/         Pencarian
│   └── settings_live.ex     Pengaturan akun
├── plugs/keamanan.ex        Nonce dan Content Security Policy
├── presence.ex              Kehadiran dan indikator mengetik
├── router.ex                Peta rute
├── user_auth.ex             Plug dan on_mount autentikasi
└── endpoint.ex              Titik masuk HTTP
```

## Konvensi penamaan

| Hal | Konvensi | Contoh |
| --- | --- | --- |
| Nama modul | PascalCase | `RuangKarya.Posts` |
| Fungsi dan variabel | snake_case Bahasa Indonesia | `buat_postingan/2`, `daftar_umpan` |
| Kolom basis data | snake_case Bahasa Inggris | `published_at`, `likes_count` |
| Nama tabel | jamak Bahasa Inggris | `posts`, `conversation_members` |
| Atribut HTML kustom | kebab-case | `data-phx-theme` |
| Kunci terjemahan | Bahasa Indonesia | `"Berhasil masuk."` |

Nama pustaka dan kerangka kerja tidak diterjemahkan. Istilah teknis yang sudah
mapan seperti `changeset`, `socket`, `assign`, dan `preload` juga dibiarkan.

## Komponen bersama

`RuangKaryaWeb.Live.Shell` menyimpan penanganan aksi yang dipakai lebih dari
satu LiveView: suka, simpan, bagikan ulang, sematkan, hapus, dan bagikan. Dengan
begitu aturan otorisasi hanya ditulis satu kali. LiveView yang membutuhkannya
memanggil `import RuangKaryaWeb.Live.Shell` dan meneruskan event ke
`tangani_aksi_postingan/3`.

`RuangKaryaWeb.Components.UI` menyimpan komponen tampilan yang muncul di banyak
halaman: kartu postingan, avatar, chip kategori, teks kaya, galeri media, dan
status kosong.

## Aset

`assets/css/app.css` memuat Tailwind v4 dan mendefinisikan token desain:

```css
@theme inline {
  --color-canvas: ...;
  --color-ink: ...;
  --color-accent: ...;
}
```

Warna gelap didefinisikan pada blok `[data-theme="dark"]`, bukan dengan
membalikkan warna terang. Setiap token memiliki padanan gelap yang dipilih
secara terpisah agar kontras tetap memenuhi WCAG AA.

`assets/js/hooks.js` hanya berisi empat hook: menyalin tautan, menggulir ke
bawah, pratinjau gambar, dan menghitung karakter. Seluruh interaksi lain
ditangani LiveView tanpa JavaScript tambahan.

## Pengujian

```
test/
├── ruang_karya/            Pengujian context
├── ruang_karya_web/
│   ├── controllers/        Pengujian controller
│   ├── live/               Pengujian LiveView
│   ├── keamanan_test.exs   Pengujian lapis keamanan
│   └── user_auth_test.exs  Pengujian plug autentikasi
└── support/
    ├── conn_case.ex        Basis pengujian dengan koneksi
    ├── data_case.ex        Basis pengujian basis data
    └── fixtures/           Pembantu pembuatan data
```

Berkas bantu berada di `test/support/` dan hanya dikompilasi pada lingkungan
pengujian, sesuai pengaturan `elixirc_paths/1` pada `mix.exs`.

## Berkas yang tidak masuk repositori

`.gitignore` mengecualikan:

- `_build/` dan `deps/` (hasil kompilasi dan dependensi),
- `priv/static/assets/` (hasil build Tailwind dan esbuild),
- `.env` (rahasia lingkungan),
- `priv/static/uploads/` (berkas unggahan pengguna),
- `*.ez`, `erl_crash.dump`, dan berkas sementara lain.

Berkas unggahan tidak pernah masuk repositori karena berisi data pengguna.

## Di mana menambahkan sesuatu

| Kebutuhan | Tempat |
| --- | --- |
| Aturan bisnis baru | Context terkait di `lib/ruang_karya/` |
| Kolom baru | Migrasi baru di `priv/repo/migrations/`, lalu skema dan changeset |
| Halaman baru | LiveView di `lib/ruang_karya_web/live/`, lalu rute di `router.ex` |
| Komponen tampilan yang dipakai ulang | `components/ui.ex` |
| Komponen dasar | `components/core_components.ex` |
| Ikon baru | `components/icon.ex` |
| Interaksi peramban | Hook di `assets/js/hooks.js` |
| Pengujian context | `test/ruang_karya/` |
| Pengujian halaman | `test/ruang_karya_web/live/` |
