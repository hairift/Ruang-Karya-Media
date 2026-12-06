# Arsitektur RUANGKARYA

Dokumen ini menjelaskan bagaimana aplikasi disusun, mengapa pembagiannya
demikian, dan bagaimana satu permintaan mengalir dari peramban sampai ke basis
data.

## Ringkasan

RUANGKARYA adalah aplikasi web monolit berbasis Phoenix. Satu proses BEAM
melayani halaman HTML, koneksi LiveView, dan kanal WebSocket. Tidak ada layanan
terpisah, antrean pesan eksternal, maupun basis data tambahan. Pilihan ini
disengaja: platform kreatif dengan trafik moderat tidak membutuhkan kompleksitas
sistem terdistribusi, dan satu proses BEAM sudah mampu menangani ribuan koneksi
secara bersamaan.

| Lapisan | Teknologi | Tanggung jawab |
| --- | --- | --- |
| Antarmuka | HEEx, Tailwind CSS v4, LiveView | Merender HTML, menangani interaksi, aksesibilitas |
| Interaksi waktu nyata | Phoenix LiveView, Channels, PubSub, Presence | Umpan langsung, pesan, notifikasi, indikator mengetik |
| Logika aplikasi | Context Elixir | Aturan bisnis, otorisasi, transaksi |
| Data | Ecto, MyXQL, MariaDB | Skema, migrasi, query |
| Berkas | `RuangKarya.Storage` | Abstraksi penyimpanan gambar |
| Latar belakang | Task, GenServer | Pemrosesan gambar, pembersihan pembatas laju |

## Struktur lapisan

```
Peramban
   │  HTTP / WebSocket
   ▼
Endpoint (RuangKaryaWeb.Endpoint)
   │
   ├─ Pipeline :browser  →  Router  →  Controller (halaman statis, sesi)
   │                             └──→  LiveView (mayoritas halaman)
   ▼
Context (RuangKarya.Accounts, Posts, Projects, ...)
   │
   ▼
Ecto.Repo (MyXQL)  →  MariaDB
```

Aturan pemisahan yang dipegang di seluruh proyek:

1. **LiveView tidak memanggil `Repo` secara langsung.** Seluruh akses data
   melewati context. Dengan begitu aturan visibilitas dan otorisasi hanya
   ditulis satu kali dan tetap berlaku baik untuk LiveView, controller, maupun
   pengujian.
2. **Context tidak mengetahui keberadaan LiveView.** Context mengembalikan data
   atau `{:error, alasan}`; penyajian pesan ke pengguna adalah urusan lapisan
   web.
3. **Skema Ecto tidak menyimpan logika bisnis yang bergantung pada konteks.**
   Changeset hanya memvalidasi bentuk data. Keputusan seperti "boleh atau tidak"
   berada di context.

## Context dan tanggung jawabnya

| Context | Berkas | Cakupan |
| --- | --- | --- |
| `Accounts` | `lib/ruang_karya/accounts.ex` | Pendaftaran, sesi, token, peran, status akun |
| `Profiles` | `lib/ruang_karya/profiles.ex` | Profil, keahlian, tautan sosial, pengaturan tampilan |
| `Social` | `lib/ruang_karya/social.ex` | Mengikuti, memblokir, membisukan |
| `Posts` | `lib/ruang_karya/posts.ex` | Postingan, umpan, komentar, suka, simpanan, tagar |
| `Projects` | `lib/ruang_karya/projects.ex` | Proyek, galeri, tonggak, anggota, catatan |
| `Collaborations` | `lib/ruang_karya/collaborations.ex` | Peluang kolaborasi dan lamaran |
| `Messaging` | `lib/ruang_karya/messaging.ex` | Percakapan, pesan, lampiran, reaksi |
| `Notifications` | `lib/ruang_karya/notifications.ex` | Notifikasi dan preferensinya |
| `Moderation` | `lib/ruang_karya/moderation.ex` | Laporan, tindakan, catatan audit |
| `Search` | `lib/ruang_karya/search.ex` | Pencarian lintas entitas |
| `Media` | `lib/ruang_karya/media.ex` | Validasi dan pengolahan gambar |
| `Storage` | `lib/ruang_karya/storage.ex` | Antarmuka penyimpanan berkas |
| `RateLimiter` | `lib/ruang_karya/rate_limiter.ex` | Pembatas laju berbasis ETS |

## Alur satu permintaan

Contoh: pengguna membuka `/feed`.

1. `RuangKaryaWeb.Endpoint` menerima permintaan dan menjalankan pipeline
   `:browser`: menerima HTML, menyiapkan sesi, memuat pesan kilat, memasang tata
   letak akar, memeriksa token CSRF, memasang header keamanan dan CSP, lalu
   memuat cakupan pengguna.
2. Router mencocokkan rute dengan `live_session :pengguna`. `on_mount`
   `:require_authenticated` menghentikan permintaan bila pengguna belum masuk.
3. `RuangKaryaWeb.Live.Shell` menambahkan jumlah notifikasi dan pesan belum
   dibaca ke socket.
4. `FeedLive.Index.handle_params/3` membaca `?tab=` dan `?kategori=`, lalu
   memanggil `Posts.feed_for_you/2`, `feed_following/2`, `feed_latest/1`, atau
   `feed_trending/1`.
5. Query memakai `scope_visible/2` untuk menyaring postingan yang boleh dilihat
   pengunjung, `only_published/1` untuk membuang draf, dan `exclude_blocked/2`
   untuk membuang akun yang diblokir.
6. Hasil dirender menjadi HEEx. Setelah halaman terhubung, perubahan berikutnya
   dikirim sebagai diff melalui WebSocket.

## Interaksi waktu nyata

Tiga mekanisme dipakai, masing-masing untuk kebutuhan berbeda:

| Mekanisme | Dipakai untuk | Topik |
| --- | --- | --- |
| PubSub | Notifikasi baru, pesan baru, perubahan percakapan | `notifikasi:<user_id>`, `percakapan:<conversation_id>` |
| Presence | Daftar pengguna daring dan indikator mengetik | `presence:percakapan:<id>` |
| LiveView diff | Perubahan tampilan akibat aksi pengguna sendiri | Kanal internal LiveView |

Notifikasi disiarkan ke topik per pengguna sehingga satu sesi tidak pernah
menerima notifikasi milik orang lain. Pesan disiarkan ke topik percakapan, dan
setiap proses yang berlangganan tetap memeriksa keanggotaan sebelum menampilkan
isi.

## Pengolahan gambar

Unggahan tidak pernah menyentuh sistem berkas secara langsung dari LiveView.
Alurnya:

1. LiveView menerima `%Plug.Upload{}` melalui `allow_upload`.
2. `Media.proses/2` membaca isi berkas, memeriksa ukuran, mendeteksi jenis dari
   magic bytes, mendekode dengan `StbImage`, memperkecil bila melebihi batas,
   lalu menyandikan ulang.
3. `Storage.simpan/3` menulis berkas dengan nama acak.
4. LiveView menyimpan jalur hasilnya ke basis data.

Penyandian ulang membuang metadata EXIF dan data yang tidak terpakai. Nama
berkas asli tidak pernah dipakai sebagai jalur.

## Keputusan desain yang perlu diketahui

**Mengapa MariaDB, bukan PostgreSQL.** Sesuai batasan proyek. Konsekuensinya
nyata: MySQL tidak mendukung `conflict_target` pada `insert`/`insert_all`,
sehingga seluruh penyisipan idempoten memakai `on_conflict: :nothing` yang
diterjemahkan menjadi `INSERT IGNORE`. Selain itu `INSERT IGNORE` melaporkan
jumlah baris yang sama untuk baris baru dan baris yang dilewati, sehingga
penghitung tidak boleh dinaikkan berdasarkan jumlah baris yang terpengaruh.
Semua tempat yang menaikkan penghitung memeriksa keberadaan baris terlebih
dahulu di dalam transaksi.

**Mengapa penghitung disimpan di tabel `posts`.** Umpan menampilkan puluhan
postingan sekaligus. Menghitung suka dan komentar dengan agregasi pada setiap
render akan mahal. Nilainya disimpan sebagai kolom dan diperbarui dalam
transaksi yang sama dengan penyisipan baris relasi.

**Mengapa umpan "Untuk Anda" sederhana.** Algoritma ini heuristik dan dapat
dijelaskan: postingan publik tujuh hari terakhir diprioritaskan, lalu diurutkan
berdasarkan `like + komentar x 2 + repost x 3`. Tidak ada model pembelajaran
mesin. Pendekatan ini cukup untuk platform baru dan mudah diaudit.

**Mengapa pembatas laju berbasis ETS.** Cukup untuk satu node, tanpa
ketergantungan tambahan. Bila aplikasi dijalankan pada beberapa node, modul ini
dapat diganti dengan penyimpanan bersama tanpa mengubah pemanggilnya.

## Batasan yang diketahui

- Pembatas laju tidak dibagi antar node.
- Pemrosesan gambar berjalan di dalam VM; berkas berukuran besar menempati
  memori selama pemrosesan.
- Pencarian memakai `LIKE` pada MariaDB. Untuk data besar, indeks penuh
  (misalnya `FULLTEXT` atau mesin pencarian terpisah) perlu ditambahkan.
- Tidak ada antrean pekerjaan; tugas berat dijalankan di proses pemanggil.
- Umpan bersifat tarik per halaman, bukan aliran tanpa akhir.
