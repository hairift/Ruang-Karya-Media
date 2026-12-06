# Pemecahan Masalah

Dokumen ini mengumpulkan masalah yang benar-benar muncul saat RuangKarya dikembangkan dan dijalankan, beserta penyebab serta solusinya. Urutan bagian mengikuti alur kerja: penyiapan, basis data, kompilasi, aset, LiveView, unggahan, surel, hingga produksi.

## Penyiapan awal

### `mix` tidak dikenali

**Gejala**

```
bash: mix: command not found
```

**Penyebab.** Elixir belum terpasang atau direktorinya belum masuk `PATH`.

**Solusi.** Pasang Elixir dan Erlang, lalu pastikan keduanya dapat dipanggil:

```bash
elixir --version
mix --version
```

Pada Windows, gunakan installer resmi dari elixir-lang.org atau `scoop install elixir erlang`. Setelah pemasangan, buka ulang terminal agar `PATH` dimuat ulang.

### `mix deps.get` gagal mengunduh `stb_image` atau `bcrypt_elixir`

**Gejala**

```
==> stb_image
make: command not found
```

**Penyebab.** Keduanya memuat NIF (kode C asli) yang harus dikompilasi saat pemasangan.

**Solusi.**

- Linux: `sudo apt install build-essential`
- macOS: `xcode-select --install`
- Windows: pasang Visual Studio Build Tools 2022 dengan beban kerja "Desktop development with C++".

Pada Windows, `mix` harus dijalankan dari lingkungan yang sudah memuat variabel MSVC. Bila memakai skrip lingkungan sendiri:

```bash
source .local/env.sh
mix deps.compile bcrypt_elixir --force
```

### `could not compile dependency :bcrypt_elixir` setelah pindah mesin

**Penyebab.** NIF dikompilasi untuk satu mesin; berkas hasilnya tidak dapat dipindahkan.

**Solusi.**

```bash
mix deps.clean bcrypt_elixir stb_image --build
mix deps.compile bcrypt_elixir stb_image --force
```

### `Bcrypt.Base` tidak ditemukan saat menjalankan seed

**Gejala**

```
** (UndefinedFunctionError) function Bcrypt.Base.hash_password/2 is undefined
```

**Penyebab.** NIF bcrypt belum dikompilasi untuk lingkungan yang sedang dipakai.

**Solusi.**

```bash
mix deps.compile bcrypt_elixir --force
mix ecto.reset
```

## Basis data

### `(MyXQL.Error) Can't connect to MySQL server`

**Penyebab.** MariaDB tidak berjalan, port berbeda, atau kredensial salah.

**Solusi.** Periksa layanan, lalu uji koneksi langsung:

```bash
mysql -u ruangkarya -p -h 127.0.0.1 -P 3306 -e "SELECT VERSION();"
```

Bila MariaDB berjalan pada port lain, sesuaikan `DB_PORT` di `.env` atau `config/dev.exs`.

### `Unknown database 'ruang_karya_dev'`

```bash
mix ecto.create
```

Bila pengguna basis data tidak memiliki hak `CREATE`, minta admin membuatkan basis data secara manual, lalu jalankan `mix ecto.migrate`.

### `(MyXQL.Error) Incorrect string value: '\xF0\x9F\x8E\xA8'`

**Penyebab.** Kolom atau tabel memakai `utf8` (tiga bita), bukan `utf8mb4`. Emoji membutuhkan empat bita.

**Solusi.** Pastikan basis data, tabel, dan koneksi memakai `utf8mb4`:

```sql
ALTER DATABASE ruang_karya_dev
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
```

Lalu periksa kolom teks:

```sql
SELECT table_name, column_name, character_set_name
FROM information_schema.columns
WHERE table_schema = 'ruang_karya_dev'
  AND character_set_name IS NOT NULL
  AND character_set_name <> 'utf8mb4';
```

### `MySQL does not support the :conflict_target option`

**Gejala**

```
** (ArgumentError) MySQL adapter does not support the :conflict_target option
```

**Penyebab.** Pola `Repo.insert(changeset, on_conflict: :replace_all, conflict_target: [...])` adalah idiomatik PostgreSQL. MySQL tidak memiliki `ON CONFLICT ... DO UPDATE` dengan penyebut kolom.

**Solusi.** Gunakan `on_conflict: :nothing` tanpa `conflict_target`, atau `insert_all`:

```elixir
Repo.insert(changeset, on_conflict: :nothing)
Repo.insert_all(Like, [%{user_id: id_pengguna, post_id: id_kiriman}], on_conflict: :nothing)
```

Keduanya diterjemahkan menjadi `INSERT IGNORE`.

Perhatikan konsekuensinya: `INSERT IGNORE` mengembalikan `{:ok, struct}` dengan `id` bernilai `nil` bila baris tidak disisipkan. Karena itu, kode yang menaikkan penghitung harus memeriksa keberadaan baris lebih dahulu, bukan mengandalkan hasil `insert`.

### `mix ecto.reset` menghapus semua data

Itu memang perilakunya. Jangan pernah menjalankannya pada basis data yang berisi data nyata. Untuk lingkungan pengembangan, ini cara tercepat mengembalikan keadaan bersih:

```bash
mix ecto.reset   # drop, create, migrate, seed
```

## Kompilasi

### `function ... is undefined (module ... is not available)`

**Penyebab.** Modul belum dikompilasi, atau nama modul salah ketik.

**Solusi.**

```bash
mix compile --force
```

Bila tetap gagal, periksa nama modul dan alias pada berkas terkait.

### `** (CompileError) cannot compile module ... because it is already defined`

**Penyebab.** Dua berkas mendefinisikan modul yang sama, biasanya sisa berkas lama setelah penggantian nama.

**Solusi.** Cari definisinya:

```bash
grep -rn "defmodule NamaModul" lib/
```

Hapus berkas yang tidak terpakai.

### `warning: variable "x" is unused`

Proyek menerapkan `compile --warnings-as-errors` pada `mix precommit`. Ganti nama variabel menjadi `_x` bila memang tidak dipakai, atau hapus bila berlebih.

### `** (RuntimeError) cannot invoke defp ... inside function`

Terjadi bila `defp` didefinisikan di tengah badan fungsi. Pindahkan semua `defp` ke luar fungsi, biasanya ke akhir modul.

## Aset dan tampilan

### Halaman tampil tanpa gaya (CSS tidak termuat)

**Penyebab.** Aset belum dibangun.

**Solusi.**

```bash
mix assets.build
```

Untuk produksi:

```bash
mix assets.deploy
```

### Perubahan Tailwind tidak muncul

**Penyebab.** Kelas baru berada di berkas yang tidak dipindai, atau proses Tailwind belum berjalan.

**Solusi.**

1. Pastikan `mix phx.server` berjalan; Tailwind berjalan sebagai *watcher* di lingkungan `dev`.
2. Pada Tailwind v4, kelas yang disusun secara dinamis (misalnya `"text-#{warna}-500"`) tidak terdeteksi. Tulis kelas lengkap secara literal.
3. Muat ulang paksa dengan `Ctrl+Shift+R` untuk melewati cache peramban.

### Mode gelap tidak berubah

**Penyebab.** Tema disimpan di `localStorage` dengan kunci `tema` dan nilainya harus `"dark"` atau `"light"`, bukan `"gelap"` atau `"terang"`. CSS memakai varian `[data-theme="dark"]`.

**Solusi.** Periksa nilai tersimpan:

```js
localStorage.getItem("tema")
document.documentElement.dataset.theme
```

Bila nilainya tidak sesuai, set ulang:

```js
localStorage.setItem("tema", "dark");
document.documentElement.dataset.theme = "dark";
```

### Ikon tidak muncul

Ikon dirender sebagai SVG sebaris lewat `RuangKaryaWeb.Components.Icon`. Bila nama ikon salah, tidak ada yang dirender dan tidak ada galat. Periksa daftar nama yang tersedia di modul tersebut.

## LiveView

### Halaman kosong atau tidak diperbarui setelah klik

**Penyebab paling umum.** Koneksi *WebSocket* gagal terbentuk, biasanya karena *reverse proxy* tidak meneruskan header `Upgrade`.

**Solusi.** Pada Nginx, tambahkan:

```nginx
proxy_http_version 1.1;
proxy_set_header Upgrade    $http_upgrade;
proxy_set_header Connection "upgrade";
```

Periksa juga konsol peramban: galat `WebSocket connection failed` menandakan masalah ini.

### `** (exit) no process: the process is not alive`

**Penyebab.** Proses LiveView berhenti karena galat yang tidak tertangani, atau karena *timeout* setelah peramban ditutup.

**Solusi.** Jalankan dengan log lengkap:

```bash
mix phx.server
```

Lalu reproduksi. Pesan galat asli biasanya muncul beberapa baris di atas pesan `exit`.

### `Detected a form with phx-change but missing id`

**Gejala.** Peringatan di log saat pengujian:

```
warning: Detected a form with phx-change but missing an id attribute
```

**Penyebab.** Formulir dengan `phx-change` memerlukan atribut `id` agar pemulihan formulir setelah terputus dapat bekerja.

**Solusi.** Tambahkan `id` unik pada elemen `<form>`:

```heex
<form id="form-saring-kategori" phx-change="saring_kategori">
```

### `BadBooleanError` pada `and`/`or`

**Gejala**

```
** (BadBooleanError) expected a boolean on left-side of "and", got: "..."
```

**Penyebab.** Operator `and`/`or` mensyaratkan boolean di sisi kiri. Nilai teks atau `nil` akan memicunya.

**Solusi.** Gunakan `&&`/`||`, atau bandingkan secara eksplisit:

```elixir
# salah
<p :if={pesan.body and !pesan.deleted_at}>

# benar
<p :if={pesan.body && !pesan.deleted_at}>
```

### Rute LiveView selalu mengarah ke halaman 404

**Penyebab.** Urutan deklarasi rute. Phoenix mencocokkan rute sesuai urutan penulisan, sehingga `/projects/:slug` yang dideklarasikan lebih dahulu akan menangkap `/projects/new` dengan `slug = "new"`.

**Solusi.** Deklarasikan rute statis sebelum rute dinamis:

```elixir
live "/projects/new", ProjectLive.Form, :new      # statis lebih dahulu
live "/projects/:slug", ProjectLive.Show, :show
```

### `CastError` saat menyunting proyek

**Gejala**

```
** (Ecto.Query.CastError) ... cannot be cast to id: "proyek-contoh-1572"
```

**Penyebab.** Fungsi `get_project!/1` menerima `id`, tetapi yang dikirim adalah `slug`.

**Solusi.** Gunakan fungsi yang tepat:

```elixir
Projects.get_project_by_slug(slug)   # bukan get_project!(slug)
```

### `FunctionClauseError` pada data terkait yang belum dimuat

**Gejala**

```
** (FunctionClauseError) no function clause matching in .../1
```

dengan argumen berupa `%Ecto.Association.NotLoaded{}`.

**Penyebab.** Setelah operasi tulis, struct yang dipegang masih memiliki asosiasi yang belum dimuat.

**Solusi.** Muat ulang dari basis data dengan `preload`, atau ambil ulang record:

```elixir
assign(:laporan, Moderation.get_report!(laporan.id))
```

## Unggahan berkas

### `Berkas terlalu besar`

Batas ukuran adalah 8 MB per berkas. Batas ini juga harus dinaikkan pada *reverse proxy*:

```nginx
client_max_body_size 10m;
```

### `Jenis berkas tidak dikenali`

Jenis ditentukan dari *magic byte*, bukan dari ekstensi atau `Content-Type`. Berkas yang ekstensinya diubah tetap dikenali sebagai jenis aslinya. Bila muncul galat ini pada berkas yang sah, periksa apakah berkas benar-benar utuh dan bukan hasil konversi yang rusak.

### Unggahan hilang setelah kontainer dibuat ulang

**Penyebab.** Direktori `priv/static/uploads` berada di dalam lapisan kontainer, bukan volume.

**Solusi.** Pasang volume:

```bash
-v ruangkarya_uploads:/app/priv/static/uploads
```

### Galat izin menulis unggahan pada systemd

**Gejala**

```
** (File.Error) could not write to file "priv/static/uploads/...": permission denied
```

**Penyebab.** `ProtectSystem=strict` membuat seluruh sistem berkas hanya-baca.

**Solusi.** Kecualikan direktori unggahan:

```ini
ReadWritePaths=/opt/ruangkarya/priv/static/uploads
```

Pastikan juga kepemilikan direktori sesuai pengguna layanan:

```bash
sudo chown -R ruangkarya:ruangkarya /opt/ruangkarya/priv/static/uploads
```

## Surel

### Surel tidak terkirim di pengembangan

Itu perilakunya. Adapter `Swoosh.Adapters.Local` menahan surel di memori. Lihat isinya di:

```
http://localhost:4000/dev/mailbox
```

### `environment variable DATABASE_URL is missing`

Muncul saat `MIX_ENV=prod` tanpa variabel lingkungan. `config/runtime.exs` sengaja gagal keras agar tidak pernah berjalan di produksi dengan konfigurasi setengah jadi.

**Solusi.**

```bash
export DATABASE_URL="ecto://ruangkarya:sandi@127.0.0.1/ruangkarya_prod"
export SECRET_KEY_BASE="$(mix phx.gen.secret)"
export PHX_HOST="ruangkarya.id"
export PHX_SERVER=true
```

## Keamanan dan sesi

### `Terlalu banyak percobaan masuk`

Pembatasan berjalan di memori dengan jendela 5 menit dan batas 5 percobaan per kombinasi alamat IP dan email. Selama pengembangan, penghitung dapat direset dengan memulai ulang server:

```bash
# hentikan server, lalu jalankan lagi
mix phx.server
```

Bila ini terjadi di produksi, tunggu jendela berakhir, atau periksa apakah ada upaya percobaan masuk massal di log.

### Selalu keluar sendiri setelah beberapa menit

Periksa `SECRET_KEY_BASE`. Bila nilainya berubah setiap kali server dinyalakan (misalnya dibuat acak saat mulai), semua sesi lama menjadi tidak sah. Nilai ini harus tetap sepanjang umur penerapan.

### `content-security-policy` memblokir skrip

CSP memakai nonce per permintaan. Skrip sebaris harus membawa nonce:

```heex
<script nonce={assigns[:csp_nonce]}>
```

Skrip dari domain luar tidak diizinkan. Bila membutuhkan sumber luar, tambahkan domain tersebut secara eksplisit pada `lib/ruang_karya_web/plugs/keamanan.ex`, bukan dengan melonggarkan ke `'unsafe-inline'`.

### Unggahan ditolak meski jenis berkas benar

Pastikan `Content-Type` pada permintaan multipart tidak diubah oleh *reverse proxy*. Validasi tetap memakai *magic byte*, sehingga `Content-Type` yang salah tidak menggagalkan unggahan, tetapi `client_max_body_size` yang terlalu kecil akan memotong permintaan sebelum sampai ke aplikasi.

## Produksi

### Aplikasi berjalan tetapi tidak dapat diakses

1. Pastikan `PHX_SERVER=true`. Tanpa variabel ini, rilis tidak menyalakan endpoint HTTP.
2. Periksa `PORT` dan pastikan sama dengan yang dituju *reverse proxy*.
3. Periksa log: `journalctl -u ruangkarya -n 100`.

### Pengalihan tak berujung antara HTTP dan HTTPS

**Penyebab.** `force_ssl` aktif, tetapi *reverse proxy* tidak mengirim `X-Forwarded-Proto`, sehingga aplikasi mengira permintaan masih HTTP dan mengalihkan lagi.

**Solusi.**

```nginx
proxy_set_header X-Forwarded-Proto $scheme;
```

### Koneksi terputus setiap 60 detik

**Penyebab.** `proxy_read_timeout` bawaan Nginx memutus *WebSocket* yang menganggur.

**Solusi.**

```nginx
proxy_read_timeout 3600s;
proxy_send_timeout 3600s;
```

### Pesan realtime tidak sampai ke pengguna di node lain

**Penyebab.** PubSub hanya menyebar di dalam satu node. Tanpa *clustering*, setiap node adalah pulau terpisah.

**Solusi.** Aktifkan *clustering* lewat DNS:

```bash
export DNS_CLUSTER_QUERY=ruangkarya.internal
```

Seluruh node harus berada pada jaringan yang sama dan nama DNS harus mengembalikan alamat semua node.

### Memori terus naik

Periksa jumlah koneksi basis data dan jumlah proses LiveView. Setiap pengguna aktif memegang satu proses LiveView per tab. Bila jumlahnya jauh melebihi jumlah pengguna, kemungkinan ada tab yang tidak pernah ditutup atau klien yang terus menyambung ulang. Periksa juga `POOL_SIZE` terhadap `max_connections` MariaDB.

### `too many connections` dari MariaDB

Jumlah koneksi maksimum terlampaui. Kurangi `POOL_SIZE`, atau naikkan `max_connections` pada MariaDB:

```ini
max_connections = 200
```

## Alat bantu diagnosis

```bash
# Riwayat migrasi
mix ecto.migrations

# Status migrasi pada rilis produksi
bin/ruang_karya eval "RuangKarya.Release.status()"

# Periksa format tanpa mengubah berkas
mix format --check-formatted

# Kompilasi dengan peringatan sebagai galat
mix compile --warnings-as-errors

# Seluruh pemeriksaan sebelum commit
mix precommit

# Analisis statis
mix credo --strict
```

Untuk masalah yang tidak tercakup di sini, sertakan pada laporan: versi Elixir dan OTP (`elixir --version`), versi MariaDB, keluaran lengkap galat, dan langkah yang sudah dicoba. Tanpa itu, masalah sulit direproduksi.
