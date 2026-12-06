# Pengujian

Dokumen ini menjelaskan strategi pengujian RuangKarya, struktur berkas uji, cara menjalankan, serta cakupan yang sudah diverifikasi.

## Ringkasan

| Aspek | Nilai |
| --- | --- |
| Kerangka uji | ExUnit (bawaan Elixir) + `Phoenix.LiveViewTest` + `Phoenix.ConnTest` |
| Basis data uji | MariaDB, basis data `ruang_karya_test` |
| Berkas uji | 30 berkas |
| Jumlah uji | 356 uji |
| Cakupan baris | 72,75 persen, dengan ambang minimum 70 persen yang ditegakkan `mix test --cover` |
| Status | Seluruh uji lulus, tanpa peringatan kompilasi |
| Isolasi | Setiap uji berjalan dalam transaksi yang di-*rollback* (sandbox Ecto) |

Cakupan 72,75 persen dihitung atas seluruh modul, termasuk templat HEEx yang dirender LiveView. Angka ini bukan tujuan akhir: ambang 70 dipilih agar penurunan cakupan yang tidak disengaja menggagalkan CI, tanpa memaksa penulisan uji yang hanya mengejar angka. Modul inti seperti `Accounts`, `Posts`, `Messaging`, `Notifications`, `FeedLive`, `UserAuth`, dan `Plugs.Keamanan` berada di atas 90 persen.

Uji tidak pernah di-*skip* atau dikosongkan untuk membuat hasil tampak hijau. Setiap uji menyentuh kode produksi melalui API publik konteks, *controller*, atau LiveView.

## Menjalankan pengujian

```bash
# Seluruh suite (membuat basis data uji bila belum ada, lalu migrasi)
mix test

# Satu berkas
mix test test/ruang_karya/posts_test.exs

# Satu uji tertentu berdasarkan nomor baris
mix test test/ruang_karya/posts_test.exs:42

# Hanya uji yang ditandai tertentu
mix test --only realtime

# Laporan cakupan (menghasilkan cover/excoveralls.html)
mix test --cover
```

Alias `mix test` pada `mix.exs` sudah menjalankan `ecto.create --quiet` dan `ecto.migrate --quiet` lebih dahulu, sehingga basis data uji selalu siap.

Untuk menjalankan seluruh pemeriksaan sebelum *commit*:

```bash
mix precommit
```

Alias tersebut menjalankan `compile --warnings-as-errors`, `deps.unlock --unused`, `format`, dan `test`.

## Struktur berkas uji

```
test/
├── ruang_karya/                     # uji lapisan domain (context, skema, media)
│   ├── accounts_test.exs            # 42 uji
│   ├── collaborations_test.exs      # 10 uji
│   ├── media_test.exs               # 15 uji
│   ├── messaging_test.exs           # 14 uji
│   ├── notifications_test.exs       # 14 uji
│   ├── posts_test.exs               # 23 uji
│   ├── projects_test.exs            # 14 uji
│   └── social_test.exs              # 12 uji
├── ruang_karya_web/
│   ├── controllers/
│   │   ├── error_html_test.exs      # 2 uji
│   │   ├── error_json_test.exs      # 2 uji
│   │   ├── page_controller_test.exs # 4 uji
│   │   └── user_session_controller_test.exs # 10 uji
│   ├── live/
│   │   ├── admin_live_test.exs      # 15 uji
│   │   ├── bookmark_live_test.exs   # 4 uji
│   │   ├── collaboration_live_test.exs # 11 uji
│   │   ├── feed_live_test.exs       # 15 uji
│   │   ├── feedback_live_test.exs   # 4 uji
│   │   ├── message_live_test.exs    # 11 uji
│   │   ├── notification_live_test.exs # 7 uji
│   │   ├── post_live_test.exs       # 13 uji
│   │   ├── profile_live_test.exs    # 13 uji
│   │   ├── project_live_test.exs    # 10 uji
│   │   ├── search_live_test.exs     # 9 uji
│   │   └── user_live/
│   │       ├── confirmation_test.exs # 4 uji
│   │       ├── login_test.exs        # 7 uji
│   │       ├── registration_test.exs # 8 uji
│   │       └── settings_test.exs     # 14 uji
│   ├── keamanan_test.exs            # 15 uji
│   └── user_auth_test.exs           # 28 uji
├── support/
│   ├── conn_case.ex                 # helper koneksi + login pengguna
│   ├── data_case.ex                 # helper sandbox basis data
│   └── fixtures/                    # data bangkitan untuk uji
└── test_helper.exs
```

## Lapisan pengujian

### 1. Uji skema dan perubahan (changeset)

Menguji validasi pada tingkat skema tanpa menyentuh basis data: panjang kata sandi, format email, keunikan nama pengguna, nilai enum, dan normalisasi masukan.

Contoh yang dicakup:

- Kata sandi 12–72 bita; di bawah 12 dan di atas 72 ditolak.
- Email harus berbentuk alamat surel yang sah dan unik tanpa membedakan huruf besar/kecil.
- Nama pengguna hanya boleh huruf, angka, dan garis bawah.
- `availability` hanya menerima `open_to_work`, `open_to_collab`, `not_available`.
- Status proyek hanya menerima `draft`, `in_progress`, `completed`, `archived`.

### 2. Uji konteks (domain)

Menguji perilaku bisnis melalui API publik konteks, termasuk efek samping ke tabel lain.

| Konteks | Perilaku yang diuji |
| --- | --- |
| `Accounts` | Registrasi, konfirmasi, masuk/keluar, ubah kata sandi, hapus akun, penonaktifan |
| `Posts` | Buat/ubah/hapus, suka, komentar bersarang, simpan, repost, sematkan, visibilitas, umpan |
| `Social` | Ikuti/berhenti mengikuti, daftar pengikut, teman bersama, blokir, bisukan |
| `Projects` | Status, galeri, tonggak, anggota, pembaruan, hak kelola |
| `Collaborations` | Peluang, lamaran, terima/tolak/batal, kuota tim |
| `Messaging` | Percakapan langsung dan grup, anggota, pesan, tanda baca, reaksi |
| `Notifications` | Sembilan jenis notifikasi, tanpa duplikat, hitungan belum dibaca |
| `Media` | Deteksi *magic byte*, berkas menyamar, batas ukuran, jalur traversal |

### 3. Uji controller

Menguji permintaan HTTP nyata terhadap endpoint: kode status, pengalihan, isi HTML, dan *flash message*.

- `page_controller_test.exs` — halaman publik dapat diakses tanpa masuk, pengalihan ke `/feed` bila sudah masuk.
- `user_session_controller_test.exs` — masuk berhasil/gagal, pesan galat setara untuk email tidak dikenal dan kata sandi salah, keluar menghapus sesi.
- `error_html_test.exs` / `error_json_test.exs` — halaman galat 404 dan 500.

### 4. Uji LiveView

Menguji siklus hidup penuh: `mount`, render awal, interaksi (`render_click`, `render_change`, `render_submit`), dan pembaruan DOM.

Contoh cakupan:

- `feed_live_test.exs` — tab For You/Following/Latest/Trending, draf tidak muncul di umpan, saring kategori lewat `phx-change`, suka/batal suka, simpan, repost, sematkan, hapus hanya oleh pemilik, tombol muat lebih banyak.
- `post_live_test.exs` — pengalihan untuk kiriman privat dan khusus pengikut, komentar bersarang dengan batas kedalaman, komentar dikunci, tandai membantu, selesaikan umpan balik.
- `profile_live_test.exs` — profil privat menyembunyikan karya, ikuti/berhenti, blokir, laporkan, tambah keahlian dan tautan.
- `message_live_test.exs` — daftar percakapan, buat grup lewat dialog, kirim pesan, reaksi dengan `phx-value-emoji`, hitungan belum dibaca.
- `admin_live_test.exs` — dasbor, saring laporan, tinjau/selesaikan laporan, tangguhkan pengguna, jejak audit.

### 5. Uji otorisasi

Setiap aksi yang mengubah data diuji dari dua sisi: pemilik berhasil, bukan pemilik ditolak. Penolakan diverifikasi pada lapisan server, bukan hanya pada ada/tidaknya tombol di HTML.

Pola yang dipakai:

```elixir
# Tombol tidak dirender untuk bukan pemilik
refute has_element?(view, "button[phx-click='delete_post']")

# Memanggil event secara langsung tetap ditolak
html = render_click(view, "delete_post", %{"id" => post.id})
assert html =~ "Tidak berhak"
```

Untuk halaman yang dialihkan sebelum dirender, `live/2` mengembalikan bentuk galat:

```elixir
assert {:error, {:live_redirect, %{to: "/feed"}}} = live(conn, ~p"/posts/#{post.id}")
```

### 6. Uji realtime

Menguji jalur PubSub dan Presence:

- Notifikasi terkirim ke topik `pengguna:<id>` saat ada suka, komentar, balasan, dan pengikut baru.
- Aksi terhadap diri sendiri tidak menghasilkan notifikasi.
- Pesan baru muncul pada penerima tanpa memuat ulang halaman.
- Indikator sedang menulis dan tanda dibaca diperbarui.

### 7. Uji keamanan

`test/ruang_karya_web/keamanan_test.exs` memverifikasi:

- Header `content-security-policy` ada, memuat nonce, dan nonce berbeda pada setiap permintaan.
- Header `x-content-type-options: nosniff` dan `referrer-policy` terpasang.
- Pembatasan percobaan masuk: lima kegagalan diizinkan, percobaan keenam dalam jendela lima menit diblokir.
- Penghitung direset setelah masuk berhasil.
- Kesetaraan pesan galat sehingga tidak bisa dipakai menebak keberadaan akun.
- HTML berbahaya pada isi kiriman ter-*escape*, bukan dieksekusi.
- Perlindungan IDOR pada penyuntingan kiriman dan proyek milik pengguna lain.
- Sesi benar-benar berakhir setelah keluar.

### 8. Uji unggahan berkas

`test/ruang_karya/media_test.exs` memverifikasi:

- Jenis berkas ditentukan dari *magic byte*, bukan dari ekstensi atau `Content-Type`.
- Berkas yang menyamarkan ekstensi (misalnya PNG bernama `.jpg`) tetap dikenali dan diproses benar.
- Berkas melebihi 8 MB ditolak dengan pesan yang jelas.
- Avatar tidak menghasilkan thumbnail (hanya versi 400 px).
- Nama berkas berbahaya seperti `../../evil.png` tidak dapat keluar dari direktori unggahan.
- Ekstensi di luar daftar putih ditolak.

## Data uji

Data uji dibuat lewat *fixtures* di `test/support/fixtures/` dan lewat API konteks, bukan dengan menyisipkan baris mentah. Pendekatan ini memastikan uji ikut gagal bila validasi berubah.

```elixir
# Membuat pengguna terkonfirmasi
pengguna = pengguna_fixture(%{username: "nara"})

# Membuat kiriman milik pengguna tersebut
kiriman = kiriman_fixture(pengguna, %{body: "Studi tipografi"})

# Masuk sebagai pengguna pada koneksi uji
conn = masuk_sebagai(conn, pengguna)
```

Sandbox Ecto berjalan dalam mode `:manual` untuk uji LiveView yang membutuhkan proses terpisah, dan mode `:shared` untuk uji yang memerlukan akses lintas proses.

## Cakupan yang belum diotomatiskan

Beberapa hal diverifikasi secara manual dan didokumentasikan, bukan lewat ExUnit:

| Aspek | Cara verifikasi |
| --- | --- |
| Tampilan responsif 360–1440 px | Tangkapan layar di `docs/screenshots/`, termasuk `seluler-beranda.png` dan `seluler-pesan.png` |
| Mode gelap | `beranda-gelap.png` dibandingkan dengan `beranda.png` |
| Kontras warna WCAG 2.2 AA | Pengukuran rasio kontras, lihat `docs/AKSESIBILITAS.md` |
| Navigasi papan tunas | Uji manual dengan Tab, Shift+Tab, Enter, Spasi, Escape |
| Pembaca layar | Uji manual dengan NVDA di Windows dan VoiceOver di macOS |

## Pengujian dua peramban untuk fitur waktu-nyata

ExUnit memverifikasi pesan PubSub sampai ke proses LiveView, tetapi tidak dapat
membuktikan bahwa dua orang yang berbeda benar-benar saling melihat pesan di
layar tanpa memuat ulang. Untuk itu dipakai pengujian peramban dengan dua
konteks terpisah yang masing-masing masuk sebagai pengguna berbeda.

Skrip berada di `test/peramban/`. Direktori itu terpisah dari `mix test` karena
membutuhkan Node.js dan Chromium. Lihat `test/peramban/README.md` untuk cara
menyiapkannya. Alurnya:

1. Dua konteks peramban masuk sebagai `nara@ruangkarya.id` dan
   `bagas@ruangkarya.id`, keduanya membuka percakapan yang sama.
2. Setiap halaman diberi penanda `window.__tanpaMuatUlang`. Penanda ini hilang
   bila halaman dimuat ulang, sehingga dapat dipakai sebagai bukti bahwa
   pembaruan datang lewat soket, bukan lewat navigasi.
3. Nara mengirim pesan, lalu skrip menunggu teks itu muncul di layar Bagas.
4. Bagas membalas, lalu skrip menunggu teks balasan muncul di layar Nara.
5. Indikator mengetik diperiksa dengan cara yang sama.
6. Nara menyukai karya baru milik Bagas. Skrip memastikan `aria-pressed` pada
   tombol suka berubah dari `false` menjadi `true` tanpa muat ulang, dan lencana
   notifikasi di layar Bagas bertambah tanpa muat ulang.
7. Tombol simpan, tombol bagikan, pengalih bunyi, dan pengalih tema diuji dengan
   pola yang sama.

Hasil terakhir: 15 dari 15 pemeriksaan lulus. Untuk mengulang, jalankan
`mix phx.server`, lalu `node test/peramban/uji-realtime.mjs`. Skrip menerbitkan
sendiri satu karya baru atas nama Bagas setiap kali dijalankan, agar notifikasi
yang diuji benar-benar baru.

Pengujian serupa untuk unggahan berkas (`test/peramban/uji-unggah.mjs`) memeriksa bahwa
gambar yang diunggah bukan hanya muncul di DOM, tetapi benar-benar termuat,
dibuktikan dengan `naturalWidth` lebih besar dari nol.

## Integrasi berkelanjutan

Berkas `.github/workflows/ci.yml` menjalankan pada setiap *push* dan *pull request*:

1. Menyiapkan MariaDB 11 sebagai *service*.
2. Memasang Elixir/OTP dengan cache dependensi.
3. `mix deps.get` dan `mix ecto.create`/`mix ecto.migrate`.
4. `mix format --check-formatted`.
5. `mix compile --warnings-as-errors`.
6. `mix test --cover`, dengan ambang cakupan 70 persen.
7. Laporan cakupan diunggah sebagai artefak.

Kegagalan pada langkah mana pun menggagalkan alur kerja. Tidak ada langkah yang dibuat selalu lulus.

## Menulis uji baru

Panduan singkat:

1. Letakkan uji domain di `test/ruang_karya/`, uji web di `test/ruang_karya_web/`.
2. Gunakan `RuangKarya.DataCase` untuk uji domain, `RuangKaryaWeb.ConnCase` untuk uji web.
3. Buat data lewat *fixture* atau konteks; jangan menyisipkan baris mentah.
4. Uji jalur gagal, bukan hanya jalur berhasil.
5. Untuk aksi yang mengubah data, tambahkan uji otorisasi.
6. Beri nama uji dalam Bahasa Indonesia yang menjelaskan perilaku, misalnya `"pengguna lain tidak dapat menghapus kiriman"`.
7. Jalankan `mix format` sebelum *commit*.

## Pemecahan masalah umum

| Gejala | Penyebab | Solusi |
| --- | --- | --- |
| `(MyXQL.Error) Unknown database 'ruang_karya_test'` | Basis data uji belum dibuat | `MIX_ENV=test mix ecto.create` |
| `cannot find ownership process` | Uji LiveView tanpa mode sandbox yang tepat | Gunakan `ConnCase`, yang sudah mengatur `:shared` |
| Uji lulus sendiri tetapi gagal berurutan | Ketergantungan pada status global (ETS *rate limiter*) | Reset penghitung di `setup`, atau pakai kunci unik per uji |
| `function ... is undefined` pada `bcrypt` | NIF belum dikompilasi untuk lingkungan saat ini | `mix deps.compile bcrypt_elixir --force` |
| Uji gagal karena batas percobaan masuk | Uji sebelumnya menghabiskan kuota | Gunakan email berbeda per uji, atau `RuangKarya.RateLimiter.reset/1` di `setup` |
