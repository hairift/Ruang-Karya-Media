# Penyimpanan Berkas

Seluruh berkas gambar disimpan melalui satu antarmuka, `RuangKarya.Storage`.
Tidak ada bagian lain dari aplikasi yang menyentuh sistem berkas secara
langsung.

## Mengapa ada abstraksi

Menyimpan berkas pada disk lokal adalah pilihan yang tepat untuk satu server,
tetapi tidak bertahan ketika aplikasi berjalan pada beberapa mesin atau pada
platform yang sistem berkasnya bersifat sementara. Dengan memusatkan seluruh
operasi pada satu modul, penggantian ke object storage tidak menyentuh kode
pemanggil.

## Antarmuka

```elixir
@callback simpan(nama :: String.t(), isi :: binary(), opts :: keyword()) ::
            {:ok, path()} | {:error, term()}
@callback hapus(path()) :: :ok | {:error, term()}
@callback baca(path()) :: {:ok, binary()} | {:error, term()}
@callback url(path()) :: String.t()
```

Fungsi pembungkus pada `RuangKarya.Storage` memilih adapter dari konfigurasi:

```elixir
config :ruang_karya, RuangKarya.Storage, adapter: RuangKarya.Storage.Local
```

Nilai bawaan adalah `RuangKarya.Storage.Local`, sehingga aplikasi berjalan tanpa
konfigurasi tambahan.

## Adapter lokal

`RuangKarya.Storage.Local` menyimpan berkas di bawah `priv/static/uploads`
dengan pola:

```
uploads/<tahun>/<bulan>/<nama-acak>.<ekstensi>
```

Contoh: `uploads/2026/12/x8Kq2mZpLw4TnRbv.jpg`.

### Nama berkas

Nama berkas dibuat ulang sepenuhnya dari nilai acak. Nama asli dari pengguna
tidak pernah dipakai sebagai jalur. Pendekatan ini menghilangkan risiko path
traversal: unggahan bernama `../../rahasia.png` tetap disimpan sebagai berkas
acak di dalam direktori unggahan.

### Ekstensi yang diizinkan

Gambar dipakai untuk avatar, gambar sampul, dan lampiran pesan:

| Ekstensi | Keterangan |
| --- | --- |
| `.jpg`, `.jpeg` | JPEG |
| `.png` | PNG |
| `.gif` | GIF (hanya frame pertama yang dipakai) |

Dokumen hanya dipakai sebagai lampiran pesan dan disimpan apa adanya tanpa
pengolahan:

| Ekstensi | Jenis MIME |
| --- | --- |
| `.pdf` | `application/pdf` |
| `.txt` | `text/plain` |
| `.csv` | `text/csv` |
| `.zip` | `application/zip` |
| `.doc`, `.docx` | `application/msword`, `application/vnd.openxmlformats-officedocument.wordprocessingml.document` |
| `.xls`, `.xlsx` | `application/vnd.ms-excel`, `application/vnd.openxmlformats-officedocument.spreadsheetml.sheet` |
| `.ppt`, `.pptx` | `application/vnd.ms-powerpoint`, `application/vnd.openxmlformats-officedocument.presentationml.presentation` |

Daftar ini sengaja ditulis eksplisit, bukan memakai pola bebas, karena setiap
ekstensi yang diterima adalah ekstensi yang akan disajikan kembali ke peramban
pengguna lain. Ekstensi lain ditolak dengan `{:error, :ekstensi_tidak_diizinkan}`.

### Penyajian berkas

Berkas di bawah `priv/static/uploads` disajikan oleh `Plug.Static` melalui
endpoint. Direktori `uploads` harus tercantum pada `RuangKaryaWeb.static_paths/0`;
tanpa entri itu berkas benar-benar tersimpan di disk tetapi setiap permintaan
ditolak, sehingga gambar tampil rusak meskipun unggahan berhasil. Hal ini pernah
menjadi cacat nyata dan sekarang dijaga oleh
`test/ruang_karya_web/regresi_tampilan_test.exs`.

Direktori unggahan tidak masuk repositori. Berkas `.gitkeep` disimpan agar
direktori tetap ada pada *checkout* baru, karena `Plug.Static` memerlukan tujuan
yang sah sejak awal.

### Membaca dan menghapus

`baca/1` dan `hapus/1` menolak jalur yang berada di luar akar penyimpanan:

```elixir
Storage.baca("../../mix.exs")   # {:error, :jalur_tidak_valid}
Storage.baca("/etc/passwd")     # {:error, :jalur_tidak_valid}
```

Menghapus berkas yang tidak ada tetap mengembalikan `:ok`, sehingga pembersihan
dapat diulang tanpa gagal.

### URL publik

`url/1` mengembalikan jalur yang dapat dipakai peramban:

```elixir
Storage.url("uploads/2026/12/x8Kq2mZpLw4TnRbv.jpg")
#=> "/uploads/2026/12/x8Kq2mZpLw4TnRbv.jpg"
```

## Validasi dan pengolahan gambar

`RuangKarya.Media` menangani seluruh pemeriksaan sebelum berkas disimpan.

### Batas

| Parameter | Nilai |
| --- | --- |
| Ukuran berkas maksimum | 8 MB |
| Lebar gambar utama | 1600 px |
| Lebar thumbnail | 640 px |
| Lebar avatar | 400 px |
| Jumlah gambar per postingan | 4 |

### Urutan pemeriksaan

1. Baca isi berkas.
2. Periksa ukuran; tolak bila melebihi batas.
3. Deteksi jenis dari magic bytes.
4. Dekode gambar dengan `StbImage`.
5. Perkecil bila melebihi lebar maksimum.
6. Sandikan ulang.
7. Simpan gambar utama.
8. Simpan thumbnail.

### Deteksi jenis

Jenis berkas ditentukan dari isi, bukan dari `content_type` yang dikirim
peramban, karena nilai tersebut mudah dipalsukan.

| Jenis | Magic bytes |
| --- | --- |
| JPEG | `FF D8 FF` |
| PNG | `89 50 4E 47 0D 0A 1A 0A` |
| GIF | `GIF8` |

Berkas yang menyamar, misalnya HTML bernama `.png`, ditolak dengan
`{:error, :format_tidak_didukung}`. Berkas yang bernama `.jpg` tetapi berisi PNG
tetap diproses sebagai PNG.

SVG tidak diterima. SVG adalah dokumen berbasis teks yang dapat memuat skrip,
sehingga tidak diperlakukan sebagai gambar.

### Penyandian ulang

Setiap gambar disandikan ulang meskipun ukurannya sudah sesuai. Langkah ini
membuang metadata EXIF (termasuk koordinat GPS), komentar, dan data yang tidak
terpakai. GIF disandikan ulang menjadi PNG memakai frame pertama.

### Thumbnail

Thumbnail dibuat dengan lebar maksimum 640 piksel. Bila pembuatan thumbnail
gagal, gambar utama tetap disimpan dan `thumb_path` diisi jalur gambar utama,
sehingga antarmuka tidak pernah menampilkan gambar yang hilang.

## Menambah adapter baru

1. Buat modul yang mengimplementasikan `RuangKarya.Storage`:

```elixir
defmodule RuangKarya.Storage.S3 do
  @behaviour RuangKarya.Storage

  @impl true
  def simpan(nama, isi, _opts) do
    # unggah ke bucket, kembalikan kunci objek
  end

  @impl true
  def hapus(path), do: # hapus objek

  @impl true
  def baca(path), do: # unduh objek

  @impl true
  def url(path), do: # kembalikan URL publik atau bertanda tangan
end
```

2. Ubah konfigurasi. Ada dua cara, pilih salah satu:

   Langsung di berkas konfigurasi:

```elixir
config :ruang_karya, RuangKarya.Storage, adapter: RuangKarya.Storage.S3
```

   Atau lewat variabel lingkungan `STORAGE_ADAPTER` yang dibaca
   `config/runtime.exs`. Variabel ini memetakan nama pendek ke modul, sehingga
   adapter baru perlu ditambahkan pada daftar pemetaan tersebut:

```elixir
if adapter = System.get_env("STORAGE_ADAPTER") do
  modul =
    case adapter do
      "local" -> RuangKarya.Storage.Local
      lain -> raise "STORAGE_ADAPTER tidak dikenal: #{inspect(lain)}. Pilihan: local"
    end

  config :ruang_karya, RuangKarya.Storage, adapter: modul
end
```

   Nilai yang tidak dikenal langsung menghentikan aplikasi saat mulai, bukan
   diam-diam kembali ke penyimpanan lokal. Ini disengaja: salah konfigurasi pada
   penyimpanan berarti berkas pengguna bisa hilang tanpa jejak.

3. Tidak ada kode pemanggil yang perlu diubah. Jalur yang tersimpan di basis
   data adalah kunci objek, bukan jalur sistem berkas.

## Catatan kuota penyimpanan

Penyimpanan lokal pada platform seperti Heroku, Railway, atau Render bersifat
sementara: berkas hilang setiap kali kontainer dijalankan ulang. Untuk produksi,
salah satu dari berikut diperlukan:

- volume persisten yang dipasang pada `priv/static/uploads`,
- object storage yang kompatibel S3 melalui adapter khusus,
- layanan CDN yang menerima unggahan langsung.

Selain itu, tidak ada kuota per pengguna. Satu pengguna dapat mengunggah berkas
sebanyak batas penyimpanan yang tersedia. Untuk penerapan publik, pertimbangkan:

- kuota total per pengguna yang diperiksa sebelum menyimpan,
- pembersihan berkas yatim secara berkala (berkas yang tidak lagi dirujuk baris
  basis data),
- pembatasan laju pada aksi unggah.

Berkas yatim dapat muncul bila pengguna mengunggah gambar tetapi tidak
menyimpan formulir. Saat ini berkas tersebut tetap tersimpan. Skrip pembersihan
dapat dibuat dengan membandingkan isi direktori unggahan terhadap kolom
`path` dan `thumb_path` pada tabel `post_media`, `project_media`, `messages`
lampiran, serta `profiles.avatar_path` dan `cover_path`.

## Berkas terkait

| Berkas | Isi |
| --- | --- |
| `lib/ruang_karya/storage.ex` | Antarmuka dan pemilihan adapter |
| `lib/ruang_karya/storage/local.ex` | Adapter sistem berkas lokal |
| `lib/ruang_karya/media.ex` | Validasi dan pengolahan gambar |
| `test/ruang_karya/media_test.exs` | Pengujian validasi dan penyimpanan |
