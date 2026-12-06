# Mulai cepat

Dokumen ini menuntun Anda dari repositori kosong sampai aplikasi berjalan di
peramban, dengan data contoh yang siap dicoba. Perkiraan waktu: lima menit bila
Elixir dan MariaDB sudah terpasang.

Bila Anda belum memasang apa pun, mulai dari
[INSTALASI.md](INSTALASI.md) yang menjelaskan pemasangan di Windows, macOS, dan
Linux secara rinci.

## Ringkasan perintah

Bagi yang sudah berpengalaman, ini seluruh isinya:

```bash
git clone https://github.com/hairift/Ruang-Karya-Media.git
cd Ruang-Karya-Media
mix deps.get
cp .env.example .env          # sesuaikan kredensial basis data
set -a; source .env; set +a
mix ecto.setup
mix phx.server
```

Buka <http://localhost:4000> dan masuk sebagai `nara@ruangkarya.id` dengan kata
sandi `Kata-sandi-panjang-123`.

Sisanya di bawah menjelaskan setiap langkah beserta hal yang sering salah.

## 1. Periksa prasyarat

| Perangkat | Versi minimum | Perintah pemeriksaan |
| --- | --- | --- |
| Elixir | 1.17 | `elixir --version` |
| Erlang/OTP | 26 | ikut keluaran perintah di atas |
| MariaDB | 10.6 | `mariadb --version` |
| Node.js | 18 | `node --version` |

Node.js hanya dipakai untuk memasang Tailwind dan esbuild. Aplikasinya sendiri
tidak memerlukan Node.js saat berjalan.

## 2. Ambil kode dan dependensi

```bash
git clone https://github.com/hairift/Ruang-Karya-Media.git
cd Ruang-Karya-Media
mix deps.get
```

Dua dependensi berisi kode C dan harus dikompilasi: `bcrypt_elixir` (hashing
kata sandi) dan `stb_image` (pengolahan gambar). Pada Linux pasang
`build-essential`; pada macOS jalankan `xcode-select --install`; pada Windows
pasang Visual Studio Build Tools dengan komponen *Desktop development with C++*.

## 3. Siapkan basis data

Masuk sebagai administrator MariaDB, lalu jalankan:

```sql
CREATE DATABASE ruang_karya CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE DATABASE ruang_karya_test CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER 'ruangkarya'@'localhost' IDENTIFIED BY 'kata-sandi-kuat';
GRANT ALL PRIVILEGES ON ruang_karya.* TO 'ruangkarya'@'localhost';
GRANT ALL PRIVILEGES ON ruang_karya_test.* TO 'ruangkarya'@'localhost';
FLUSH PRIVILEGES;
```

`utf8mb4` wajib. Tanpa itu emoji pada reaksi pesan akan ditolak basis data.

## 4. Atur variabel lingkungan

```bash
cp .env.example .env
```

Sunting `.env` dan samakan `DB_USER`, `DB_PASSWORD`, serta `DB_NAME` dengan yang
Anda buat pada langkah 3. Berkas ini tidak pernah masuk repositori.

Muat ke sesi shell Anda:

```bash
# bash / zsh
set -a; source .env; set +a
```

```powershell
# PowerShell
Get-Content .env | ForEach-Object {
  if ($_ -match '^\s*([^#][^=]+)=(.*)$') {
    [Environment]::SetEnvironmentVariable($matches[1], $matches[2])
  }
}
```

Daftar lengkap variabel beserta artinya ada di [KONFIGURASI.md](KONFIGURASI.md).

## 5. Buat skema dan isi data contoh

```bash
mix ecto.setup
```

Satu perintah ini melakukan tiga hal: membuat basis data bila belum ada,
menjalankan seluruh migrasi, lalu menjalankan `priv/repo/seeds.exs`.

Data contoh yang dihasilkan:

| Isi | Jumlah |
| --- | --- |
| Akun pengguna | 6 (5 anggota, 1 administrator) |
| Postingan terbit | 12 |
| Proyek portofolio | 4 |
| Peluang kolaborasi | 3 |
| Percakapan | pribadi dan grup |
| Laporan moderasi | 3 |

## 6. Jalankan

```bash
mix phx.server
```

Buka <http://localhost:4000>. Tailwind dan esbuild berjalan sebagai pengamat di
latar belakang, jadi perubahan CSS dan JavaScript langsung terlihat tanpa
menjalankan ulang server.

Untuk konsol interaktif:

```bash
iex -S mix phx.server
```

## Akun contoh

Kata sandi seluruh akun sama: `Kata-sandi-panjang-123`.

| Surel | Nama pengguna | Peran |
| --- | --- | --- |
| `nara@ruangkarya.id` | `narapradipta` | anggota |
| `bagas@ruangkarya.id` | `bagaspratama` | anggota |
| `sinta@ruangkarya.id` | `sintalarasati` | anggota |
| `damar@ruangkarya.id` | `damarwijaya` | anggota |
| `soraya@ruangkarya.id` | `sorayahadi` | anggota |
| `admin@ruangkarya.id` | `adminruang` | administrator |

Akun `admin@ruangkarya.id` membuka panel di `/admin`. Akun anggota tidak dapat
membukanya meskipun alamatnya diketik langsung; pemeriksaan dilakukan di server.

## Alamat bantu saat pengembangan

| Alamat | Kegunaan |
| --- | --- |
| <http://localhost:4000/dev/mailbox> | Kotak surat surel, untuk melihat tautan verifikasi dan atur ulang sandi |
| <http://localhost:4000/dev/dashboard> | Phoenix LiveDashboard: proses, basis data, permintaan |

## Daftar periksa setelah berjalan

Bila semuanya benar, Anda akan melihat:

- [ ] Halaman muka tampil dengan logo, sorotan proyek, dan tagar populer
- [ ] Pengalih tema di bilah atas mengubah terang dan gelap tanpa memuat ulang
- [ ] Masuk sebagai `nara@ruangkarya.id` mengarah ke `/feed`
- [ ] Bilah samping muncul setelah masuk, dan hilang setelah keluar
- [ ] Halaman `/explore` menampilkan isi berbeda untuk tamu dan anggota
- [ ] Avatar pengguna tampil sebagai foto, bukan inisial
- [ ] `/dev/mailbox` berisi surel verifikasi akun baru

## Bila macet

| Gejala | Penyebab paling sering |
| --- | --- |
| `failed to load NIF library: bcrypt_nif` | Kompilasi ulang: `mix deps.compile bcrypt_elixir --force` dari lingkungan yang punya compiler C |
| `(1045) Access denied for user` | `DB_USER` atau `DB_PASSWORD` pada `.env` tidak cocok |
| `(1049) Unknown database` | Langkah 3 terlewat, atau `DB_NAME` berbeda |
| Port 4000 dipakai | `PORT=4001 mix phx.server` |
| CSS tidak berubah | Hentikan server, jalankan `mix assets.build`, mulai lagi |
| Halaman kosong setelah `git pull` | `mix deps.get && mix ecto.migrate` |

Daftar lengkap ada di [TROUBLESHOOTING.md](TROUBLESHOOTING.md).

## Langkah berikutnya

- [FITUR.md](FITUR.md) — apa saja yang bisa dicoba
- [PANDUAN_PENGGUNA.md](PANDUAN_PENGGUNA.md) — cara memakai setiap layar
- [ARSITEKTUR.md](ARSITEKTUR.md) — bagaimana aplikasi disusun
- [PANDUAN_DEVELOPER.md](PANDUAN_DEVELOPER.md) — mulai mengubah kode
