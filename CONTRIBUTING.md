# Kontribusi

Terima kasih telah mempertimbangkan untuk berkontribusi pada RuangKarya. Dokumen ini adalah ringkasan alur kerja. Panduan lengkap, termasuk standar kode per lapisan dan daftar hal yang tidak diterima, ada di [`docs/KONTRIBUSI.md`](docs/KONTRIBUSI.md).

## Sebelum menulis kode

1. Baca [`docs/ARSITEKTUR.md`](docs/ARSITEKTUR.md) dan [`docs/STRUKTUR_PROJECT.md`](docs/STRUKTUR_PROJECT.md).
2. Untuk perubahan yang terlihat pengguna atau menyentuh skema basis data, buka issue lebih dahulu agar arahnya disepakati.
3. Untuk kerentanan keamanan, jangan membuka issue publik. Ikuti [`SECURITY.md`](SECURITY.md).

## Menyiapkan lingkungan

```bash
git clone https://github.com/hairift/Ruang-Karya-Media.git
cd Ruang-Karya-Media

mix deps.get
mix ecto.setup
mix assets.setup
mix assets.build
mix phx.server
```

Aplikasi berjalan di `http://localhost:4000`. Akun contoh: `nara@ruangkarya.id` dengan kata sandi `Kata-sandi-panjang-123`. Rincian penyiapan ada di [`docs/INSTALASI.md`](docs/INSTALASI.md).

Prasyarat: Elixir 1.17+, Erlang/OTP 27+, MariaDB 11.4+, dan alat kompilasi C untuk NIF `bcrypt_elixir` dan `stb_image`.

## Alur kerja

```bash
git checkout main
git pull origin main
git checkout -b fitur/nama-singkat

# kerjakan perubahan

mix format
mix compile --warnings-as-errors
mix test

git add -p
git commit -m "Menambahkan penyaring tanggal pada daftar laporan"
git push -u origin fitur/nama-singkat
```

Awalan nama cabang: `fitur/`, `perbaikan/`, `dokumentasi/`, `refaktor/`.

## Standar yang dipegang

| Aspek | Aturan |
| --- | --- |
| Bahasa | Komentar, dokumentasi, dan teks antarmuka dalam Bahasa Indonesia |
| Penamaan | Fungsi dan variabel buatan sendiri memakai Bahasa Indonesia; nama pustaka tidak diubah |
| Format | `mix format` sebelum setiap commit |
| Akses data | LiveView dan controller tidak pernah memanggil `Repo` langsung; selalu lewat konteks |
| Otorisasi | Diperiksa di server, bukan dengan menyembunyikan tombol |
| Transaksi | Operasi yang menyentuh lebih dari satu tabel dibungkus `Repo.transact/1` |
| Migrasi | Selalu memiliki `down` yang benar; MySQL/MariaDB tidak mendukung `conflict_target` |
| Uji | Setiap perubahan perilaku disertai uji; jalur gagal ikut diuji |
| Dokumentasi | Diperbarui bersama kode, bukan setelahnya |

## Daftar periksa pull request

- [ ] `mix format` dijalankan
- [ ] `mix compile --warnings-as-errors` lulus
- [ ] `mix test` lulus seluruhnya
- [ ] Uji baru ditambahkan untuk perilaku baru
- [ ] Uji otorisasi ditambahkan untuk aksi yang mengubah data
- [ ] Dokumentasi terkait diperbarui
- [ ] Tidak ada kredensial atau data pribadi di dalam diff
- [ ] Tidak ada berkas sementara atau `IO.inspect` yang tertinggal
- [ ] Migrasi memiliki `down` yang benar

## Yang tidak diterima

- Mengganti Elixir, Phoenix, atau MariaDB dengan teknologi lain
- Mengakses `Repo` langsung dari LiveView atau controller
- Menonaktifkan, menghapus, atau menandai uji sebagai `skip` agar build lulus
- Menyembunyikan tombol sebagai satu-satunya mekanisme otorisasi
- Menyimpan gambar sebagai blob di basis data
- Menyimpan rahasia di repositori
- Teks antarmuka dalam bahasa selain Bahasa Indonesia
- Emoji sebagai ikon antarmuka
- Dependensi baru tanpa penjelasan alasan

## Pesan commit

Kalimat perintah dalam Bahasa Indonesia, tanpa titik di akhir, maksimal sekitar 72 karakter pada baris pertama.

```
Menambahkan penyaring tanggal pada daftar laporan
Memperbaiki komentar yang hilang setelah halaman dimuat ulang
Memindahkan validasi unggahan ke modul Media
```

Hindari `fix`, `update`, `wip`, `final`, atau pesan yang tidak menjelaskan apa yang berubah.

## Lisensi kontribusi

Dengan mengirimkan kontribusi, Anda menyetujui bahwa kontribusi tersebut dilisensikan di bawah GNU Affero General Public License v3.0, sama seperti proyek ini.
