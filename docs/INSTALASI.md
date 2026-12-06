# Instalasi

Panduan ini menjelaskan cara menjalankan RUANGKARYA dari nol pada Linux, macOS,
dan Windows. Seluruh langkah menggunakan perintah `mix`; tidak ada langkah yang
memerlukan alat tambahan di luar Elixir, Erlang, dan MariaDB.

Bila Anda hanya ingin mencoba aplikasinya secepat mungkin, lihat
[MULAI_CEPAT.md](MULAI_CEPAT.md). Dokumen ini menjelaskan hal yang sama dengan
lebih rinci, termasuk hal yang sering salah pada masing-masing sistem operasi.

## Prasyarat

| Perangkat | Versi minimum | Catatan |
| --- | --- | --- |
| Elixir | 1.17 | Proyek diuji pada 1.20.5 |
| Erlang/OTP | 26 | Proyek diuji pada OTP 29 |
| MariaDB | 10.6 | Proyek diuji pada 13.0 |
| Node.js | 18 | Hanya untuk memasang Tailwind dan esbuild |

Pemeriksaan cepat:

```bash
elixir --version
mariadb --version
node --version
```

Bila `mix` belum tersedia, pasang Elixir melalui [asdf](https://asdf-vm.com),
[mise](https://mise.jdx.dev), atau pengelola paket sistem. Untuk Windows,
pemasang resmi Elixir dari elixir-lang.org sudah menyertakan Erlang.

## 1. Mengambil kode

```bash
git clone https://github.com/hairift/Ruang-Karya-Media.git
cd Ruang-Karya-Media
```

## 2. Memasang dependensi

```bash
mix deps.get
```

Beberapa dependensi berisi kode C yang perlu dikompilasi:

- `bcrypt_elixir` untuk hashing kata sandi,
- `stb_image` untuk pengolahan gambar.

Pada Linux, pasang alat bangun terlebih dahulu:

```bash
sudo apt install build-essential
```

Pada macOS, pasang Command Line Tools:

```bash
xcode-select --install
```

Pada Windows, pasang **Visual Studio Build Tools** dengan komponen *Desktop
development with C++*. Setelah itu jalankan `mix deps.compile` dari
*Developer Command Prompt* agar variabel lingkungan compiler tersedia.

## 3. Menyiapkan basis data

Masuk ke MariaDB sebagai administrator:

```bash
sudo mariadb
```

Buat basis data dan pengguna khusus aplikasi:

```sql
CREATE DATABASE ruang_karya CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE ruang_karya_test CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE USER 'ruangkarya'@'localhost' IDENTIFIED BY 'kata-sandi-kuat';
GRANT ALL PRIVILEGES ON ruang_karya.* TO 'ruangkarya'@'localhost';
GRANT ALL PRIVILEGES ON ruang_karya_test.* TO 'ruangkarya'@'localhost';
FLUSH PRIVILEGES;
```

Charser `utf8mb4` diperlukan agar emoji pada reaksi pesan dan isi postingan
tersimpan dengan benar.

## 4. Mengatur variabel lingkungan

Salin berkas contoh:

```bash
cp .env.example .env
```

Sunting `.env` dan sesuaikan kredensial basis data. Variabel dibaca oleh
`config/runtime.exs` saat aplikasi mulai. Daftar lengkap variabel beserta
artinya ada di [KONFIGURASI.md](KONFIGURASI.md).

Cara memuat `.env` bergantung pada shell:

```bash
# bash / zsh
set -a; source .env; set +a
```

```powershell
# PowerShell
Get-Content .env | ForEach-Object {
  if ($_ -match '^\s*([^#][^=]+)=(.*)$') { [Environment]::SetEnvironmentVariable($matches[1], $matches[2]) }
}
```

## 5. Membuat skema dan data contoh

```bash
mix ecto.setup
```

Perintah ini menjalankan tiga hal: membuat basis data bila belum ada,
menjalankan seluruh migrasi, lalu menjalankan `priv/repo/seeds.exs`.

Data contoh berisi enam akun, dua belas postingan, empat proyek, tiga peluang
kolaborasi, percakapan pribadi dan grup, notifikasi, serta tiga laporan
moderasi. Kata sandi seluruh akun contoh adalah `Kata-sandi-panjang-123`.

| Nama pengguna | Peran | Surel |
| --- | --- | --- |
| `narapradipta` | anggota | nara@ruangkarya.id |
| `bagaspratama` | anggota | bagas@ruangkarya.id |
| `sintalarasati` | anggota | sinta@ruangkarya.id |
| `damarwijaya` | anggota | damar@ruangkarya.id |
| `sorayahadi` | anggota | soraya@ruangkarya.id |
| `adminruang` | administrator | admin@ruangkarya.id |

Untuk memulai dari basis data kosong tanpa data contoh, gunakan
`mix ecto.reset` lalu `mix ecto.migrate`.

## 6. Menjalankan aplikasi

```bash
mix phx.server
```

Buka <http://localhost:4000>. Pada lingkungan pengembangan, kotak surat surel
tersedia di <http://localhost:4000/dev/mailbox> dan dasbor Phoenix LiveDashboard
di <http://localhost:4000/dev/dashboard>.

Untuk menjalankan dengan konsol interaktif:

```bash
iex -S mix phx.server
```

## 7. Memeriksa hasil pemasangan

Jalankan seluruh pengujian. Perintah ini juga membuat basis data uji bila belum
ada.

```bash
MIX_ENV=test mix ecto.create
mix test
```

Keluaran yang diharapkan berakhir dengan baris seperti:

```
Result: 356 passed
```

Bila jumlahnya berbeda, tidak masalah selama tidak ada kegagalan. Jumlah
pengujian bertambah seiring waktu.

## Memperbarui pemasangan yang sudah ada

```bash
git pull
mix deps.get
mix ecto.migrate
```

Bila dependensi yang mengandung kode C diperbarui, jalankan
`mix deps.compile --force`.

## Menghapus dan memulai ulang

```bash
mix ecto.drop      # menghapus basis data pengembangan
mix ecto.setup     # membuat ulang beserta data contoh
```

## Masalah umum saat pemasangan

**`failed to load NIF library: bcrypt_nif`**
Kompilasi ulang dependensi dari lingkungan yang memiliki compiler C:
`mix deps.compile bcrypt_elixir --force`. Pada Windows, jalankan dari
*Developer Command Prompt*.

**`(1045) Access denied for user 'ruangkarya'`**
Kredensial pada `.env` tidak cocok dengan pengguna MariaDB. Periksa kembali
`DATABASE_USER` dan `DATABASE_PASSWORD`, lalu pastikan pengguna dibuat untuk
host yang benar (`localhost` dan `127.0.0.1` diperlakukan berbeda).

**`(1049) Unknown database 'ruang_karya'`**
Jalankan `mix ecto.create` atau buat basis data secara manual seperti pada
langkah 3.

**Port 4000 sudah dipakai**
Jalankan `mix phx.server` dengan port lain:
`PORT=4001 mix phx.server`.

**Aset tidak termuat setelah perubahan CSS**
Tailwind berjalan sebagai pembangun terpisah. Hentikan server, jalankan
`mix assets.build`, lalu mulai kembali.

Daftar masalah lain beserta penyebabnya ada di
[TROUBLESHOOTING.md](TROUBLESHOOTING.md).
