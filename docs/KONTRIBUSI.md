# Panduan Kontribusi

Terima kasih atas minat Anda. Dokumen ini menjelaskan cara berkontribusi pada RuangKarya: menyiapkan lingkungan, standar kode, alur pengajuan perubahan, dan hal-hal yang perlu disepakati sebelum menulis kode.

## Sebelum memulai

Baca tiga dokumen ini lebih dahulu:

1. `docs/ARSITEKTUR.md` — bagaimana lapisan aplikasi disusun dan mengapa.
2. `docs/STRUKTUR_PROJECT.md` — di mana setiap jenis berkas berada.
3. `docs/KONTRIBUSI.md` — dokumen ini.

Bila akan mengubah perilaku yang terlihat pengguna, buka *issue* lebih dahulu. Diskusi singkat sebelum menulis kode menghemat waktu semua pihak, terutama untuk perubahan yang menyentuh skema basis data atau kebijakan akses.

## Menyiapkan lingkungan

```bash
git clone https://github.com/hairift/Ruang-Karya-Media.git
cd Ruang-Karya-Media

# Dependensi dan basis data
mix deps.get
mix ecto.setup          # create, migrate, seed

# Aset
mix assets.setup
mix assets.build

# Jalankan
mix phx.server
```

Buka `http://localhost:4000`. Akun contoh dari seed:

| Email | Kata sandi | Peran |
| --- | --- | --- |
| `nara@ruangkarya.id` | `Kata-sandi-panjang-123` | member |
| `admin@ruangkarya.id` | `Kata-sandi-panjang-123` | admin |

Rincian penyiapan lengkap, termasuk pemasangan MariaDB, ada di `docs/INSTALASI.md`.

### Prasyarat

| Komponen | Versi |
| --- | --- |
| Elixir | 1.17 atau lebih baru (proyek diuji pada 1.20.5) |
| Erlang/OTP | 27 atau lebih baru (proyek diuji pada 29) |
| MariaDB | 11.4 atau lebih baru |
| Alat kompilasi C | `build-essential` / Visual Studio Build Tools |

Alat kompilasi C diperlukan karena `bcrypt_elixir` dan `stb_image` memuat NIF.

## Alur kerja

```bash
# 1. Buat cabang dari main
git checkout main
git pull origin main
git checkout -b fitur/nama-singkat

# 2. Kerjakan perubahan

# 3. Jalankan pemeriksaan
mix format
mix compile --warnings-as-errors
mix test

# 4. Commit
git add -p
git commit -m "Menambahkan penyaring tanggal pada daftar laporan"

# 5. Push dan buka pull request
git push -u origin fitur/nama-singkat
```

Nama cabang:

| Awalan | Kegunaan | Contoh |
| --- | --- | --- |
| `fitur/` | Fitur baru | `fitur/penyaring-tanggal` |
| `perbaikan/` | Perbaikan bug | `perbaikan/komentar-hilang` |
| `dokumentasi/` | Dokumentasi saja | `dokumentasi/panduan-storage` |
| `refaktor/` | Perapian tanpa mengubah perilaku | `refaktor/pisahkan-helper` |

## Standar kode

### Bahasa

Seluruh komentar, dokumentasi modul (`@moduledoc`), dokumentasi fungsi (`@doc`), pesan galat yang dilihat pengguna, dan teks antarmuka ditulis dalam **Bahasa Indonesia**.

Nama variabel, fungsi, dan modul juga memakai Bahasa Indonesia bila merupakan buatan sendiri:

```elixir
# Benar
def hitung_jumlah_pengikut(pengguna)
defp naikkan_penghitung(id_kiriman, :likes_count, 1)

# Hindari
def calculate_follower_count(user)
```

Pengecualian:

- Nama pustaka, modul pihak ketiga, dan fungsi bawaannya tidak diubah: `Repo.insert/2`, `Phoenix.LiveView`, `Ecto.Changeset`.
- Nama kolom basis data dan nama *field* skema mengikuti konvensi Ecto: `inserted_at`, `user_id`, `likes_count`.
- Nama *event* LiveView dan parameter mengikuti konvensi yang sudah ada di proyek: `phx-click="suka"`, `phx-submit="simpan"`.
- Istilah teknis yang sudah mapan tetap dalam bentuk aslinya: *changeset*, *context*, *preload*, *hook*, *sandbox*.

### Gaya Elixir

```bash
mix format
```

Format dijalankan sebelum setiap *commit*. Jangan mengubah `.formatter.exs` untuk menghindari reformat besar-besaran yang menyulitkan peninjauan.

Aturan tambahan:

- Baris maksimum sekitar 98 karakter (batas bawaan formatter).
- Utamakan *pipe* untuk transformasi berurutan lebih dari dua langkah.
- Setiap fungsi publik memiliki `@doc`. Setiap modul memiliki `@moduledoc` yang menjelaskan tanggung jawabnya, bukan mengulang nama modul.
- Hindari `if` bersarang; gunakan *pattern matching* pada kepala fungsi.
- Gunakan `with` untuk rantai operasi yang dapat gagal.
- Jangan menangkap semua galat dengan `rescue` kecuali benar-benar tahu cara memulihkannya.

### Konvensi konteks

Konteks adalah batas domain. Aturan yang dipegang:

1. LiveView dan *controller* tidak pernah memanggil `Repo` secara langsung. Semua akses data lewat konteks.
2. Satu konteks tidak memanggil konteks lain secara berantai lebih dari satu tingkat. Bila sebuah operasi menyentuh dua domain, letakkan orkestrasinya pada fungsi konteks yang paling bertanggung jawab.
3. Fungsi yang mengubah lebih dari satu tabel dibungkus `Repo.transact/1`.
4. Fungsi yang mengambil data dengan filter menerima `opts` berupa *keyword list*, bukan argumen posisional yang panjang.

```elixir
# Benar
Posts.list_posts(kategori: "illustration", urut: :terbaru, batas: 20)

# Hindari
Posts.list_posts("illustration", :terbaru, 20, nil, nil)
```

### Konvensi LiveView

- Nama berkas mengikuti modul: `FeedLive.Index` → `lib/ruang_karya_web/live/feed_live/index.ex`.
- Setiap formulir dengan `phx-change` wajib memiliki atribut `id`.
- Jangan menaruh logika bisnis di dalam `handle_event`. Panggil konteks, lalu tangani hasilnya.
- Gunakan `assign` seminimal mungkin; jangan menaruh seluruh tabel ke dalam *socket*.
- Untuk daftar panjang, gunakan `stream` agar memori tetap terkendali.
- Aksi yang mengubah data harus memeriksa otorisasi di server, bukan hanya menyembunyikan tombol.

### Konvensi basis data

- Setiap migrasi harus memiliki fungsi `down` yang benar-benar dapat membalik perubahan.
- Indeks untuk kolom yang sering dipakai pada `WHERE` dan `JOIN`.
- Kunci asing wajib dinyatakan, dengan `on_delete` yang dipilih secara sadar.
- Kolom unik memakai indeks unik di tingkat basis data, bukan hanya validasi di changeset.
- Migrasi yang menghapus kolom didahulukan satu rilis yang berhenti menulis ke kolom tersebut.
- MySQL/MariaDB tidak mendukung `conflict_target`; gunakan `on_conflict: :nothing`.

### Konvensi CSS

- Gunakan token warna dan jarak yang sudah didefinisikan pada `assets/css/app.css`. Jangan menulis nilai heksadesimal langsung di template.
- Varian gelap memakai `dark:` dengan selektor `[data-theme="dark"]` yang sudah dikonfigurasi.
- Kelas Tailwind harus ditulis lengkap secara literal. Kelas yang disusun dinamis tidak terdeteksi oleh pemindai.
- Ikon memakai `RuangKaryaWeb.Components.Icon` (Lucide), bukan emoji dan bukan gambar.

## Pengujian

Setiap perubahan perilaku harus disertai uji.

```bash
mix test
mix test test/ruang_karya/posts_test.exs:42
mix test --cover
```

Yang diharapkan pada sebuah *pull request*:

| Jenis perubahan | Uji yang diperlukan |
| --- | --- |
| Fungsi konteks baru | Uji unit pada `test/ruang_karya/` |
| Perubahan perilaku | Uji yang gagal sebelum perubahan dan lulus sesudahnya |
| Halaman atau interaksi baru | Uji LiveView dengan `render_click`/`render_submit` |
| Aksi yang mengubah data | Uji otorisasi: pemilik berhasil, bukan pemilik ditolak |
| Perbaikan bug | Uji regresi yang mereproduksi bug tersebut |
| Perubahan keamanan | Uji pada `test/ruang_karya_web/keamanan_test.exs` |

Jangan menonaktifkan atau menghapus uji yang ada untuk membuat *build* lulus. Bila sebuah uji ternyata salah, perbaiki ujinya dan jelaskan alasannya pada deskripsi *pull request*.

Rincian strategi pengujian ada di `docs/TESTING.md`.

## Dokumentasi

Dokumentasi adalah bagian dari definisi selesai, bukan tambahan.

- Fitur baru → perbarui `docs/FITUR.md`.
- Tabel atau kolom baru → perbarui `docs/DATABASE.md` dan `docs/ERD.md`.
- Perubahan konfigurasi → perbarui `docs/KONFIGURASI.md` dan `.env.example`.
- Perubahan perilaku yang terlihat pengguna → perbarui `docs/PANDUAN_PENGGUNA.md`.
- Perubahan alur moderasi → perbarui `docs/PANDUAN_ADMIN.md`.
- Perubahan keamanan → perbarui `docs/KEAMANAN.md`.

Tangkapan layar berada di `docs/screenshots/` dan dirujuk dengan jalur relatif dari dalam `docs/`. Bila antarmuka berubah secara visual, perbarui tangkapan layar yang terdampak.

## Commit

Format pesan commit: kalimat perintah dalam Bahasa Indonesia, tanpa titik di akhir.

```
Menambahkan penyaring tanggal pada daftar laporan
Memperbaiki komentar yang hilang setelah halaman dimuat ulang
Memindahkan validasi unggahan ke modul Media
Memperbarui dokumentasi konfigurasi surel
```

Yang perlu diperhatikan:

- Satu commit untuk satu perubahan logis. Jangan mencampur perbaikan bug dengan perapian kode.
- Baris pertama maksimal sekitar 72 karakter.
- Bila perlu penjelasan, tambahkan setelah satu baris kosong, dibungkus pada 72 karakter.
- Rujuk *issue* terkait pada baris terakhir: `Refs #42`.

Hindari: `fix`, `update`, `wip`, `perbaikan`, `update lagi`, `final`, `final fix`.

## Pull request

Isi deskripsi *pull request*:

```markdown
## Ringkasan
Satu paragraf: apa yang berubah dan mengapa.

## Perubahan
- Poin konkret tentang apa yang diubah
- Berkas atau modul utama yang tersentuh

## Pengujian
- Uji baru yang ditambahkan
- Perintah yang dijalankan dan hasilnya

## Dampak
- Perubahan skema basis data: ya/tidak
- Perubahan konfigurasi: ya/tidak
- Perubahan yang terlihat pengguna: ya/tidak

## Catatan untuk peninjau
Hal yang perlu perhatian khusus, atau keputusan desain yang perlu disepakati.
```

Kriteria yang harus dipenuhi sebelum *pull request* siap ditinjau:

- [ ] `mix format` dijalankan.
- [ ] `mix compile --warnings-as-errors` lulus.
- [ ] `mix test` lulus seluruhnya.
- [ ] Uji baru ditambahkan untuk perilaku baru.
- [ ] Dokumentasi terkait diperbarui.
- [ ] Tidak ada kredensial, kunci API, atau data pribadi di dalam diff.
- [ ] Tidak ada berkas sementara, hasil *debug*, atau `IO.inspect` yang tertinggal.
- [ ] Migrasi memiliki `down` yang benar.

## Yang tidak diterima

- Perubahan yang mengganti Elixir, Phoenix, atau MariaDB dengan teknologi lain.
- Menambahkan dependensi yang tidak diperlukan. Setiap dependensi baru harus dijelaskan alasannya.
- Kode yang mengakses `Repo` langsung dari LiveView atau *controller*.
- Menonaktifkan uji, menghapus uji, atau menandai uji sebagai `@tag :skip` agar *build* lulus.
- Menyembunyikan tombol sebagai satu-satunya mekanisme otorisasi.
- Menyimpan gambar sebagai *blob* di basis data.
- Menyimpan rahasia di repositori.
- Teks antarmuka dalam bahasa selain Bahasa Indonesia.
- Emoji sebagai ikon antarmuka.
- Perubahan besar yang belum didiskusikan pada *issue*.

## Melaporkan bug

Sertakan:

1. Langkah yang tepat untuk mereproduksi.
2. Yang diharapkan terjadi dan yang benar-benar terjadi.
3. Versi Elixir, OTP, dan MariaDB (`elixir --version`, `mysql --version`).
4. Keluaran log lengkap, bukan potongan yang dipilih.
5. Tangkapan layar bila menyangkut tampilan.

Jangan menyertakan data pribadi pengguna lain pada laporan. Sensor email, nama, dan isi pesan.

## Melaporkan masalah keamanan

Jangan membuka *issue* publik untuk kerentanan keamanan. Ikuti prosedur pada `SECURITY.md`.

## Lisensi kontribusi

Dengan mengirimkan kontribusi, Anda menyetujui bahwa kontribusi tersebut dilisensikan di bawah AGPL-3.0, sama seperti proyek ini.

## Kode etik

Berlaku singkat: bersikap profesional, kritik karya dan bukan orangnya, anggap niat baik, dan jangan membuat orang lain merasa tidak diterima. Pelanggaran dapat dilaporkan ke pemelihara proyek dan akan ditangani sebagaimana laporan moderasi lainnya.

## Bertanya

Bila ada yang belum jelas, buka *issue* dengan label `pertanyaan`. Pertanyaan yang baik dengan konteks lengkap lebih berguna daripada pertanyaan singkat yang membutuhkan tiga putaran balasan.
