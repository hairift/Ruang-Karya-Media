# Fitur

Dokumen ini merinci setiap kemampuan yang tersedia, bagaimana cara memakainya,
dan batasannya. Semua yang tertulis di sini dapat dicoba pada aplikasi yang
berjalan dengan data contoh.

## Daftar isi

1. [Autentikasi](#1-autentikasi)
2. [Profil pengguna](#2-profil-pengguna)
3. [Umpan sosial](#3-umpan-sosial)
4. [Postingan](#4-postingan)
5. [Interaksi sosial](#5-interaksi-sosial)
6. [Umpan balik kreatif](#6-umpan-balik-kreatif)
7. [Portofolio dan proyek](#7-portofolio-dan-proyek)
8. [Kolaborasi](#8-kolaborasi)
9. [Pesan waktu nyata](#9-pesan-waktu-nyata)
10. [Notifikasi](#10-notifikasi)
11. [Pencarian dan penemuan](#11-pencarian-dan-penemuan)
12. [Pelaporan dan moderasi](#12-pelaporan-dan-moderasi)
13. [Pengaturan](#13-pengaturan)
14. [Tampilan dan aksesibilitas](#14-tampilan-dan-aksesibilitas)

---

## 1. Autentikasi

### Pendaftaran

Halaman `/users/register` meminta nama tampilan, nama pengguna, surel, dan kata
sandi. Validasi berjalan di server:

- surel harus berbentuk alamat yang sah dan belum dipakai akun lain,
- nama pengguna 3 sampai 30 karakter, hanya huruf, angka, dan garis bawah,
  serta belum dipakai,
- kata sandi minimal 12 karakter.

Setelah mendaftar, pengguna menerima surel berisi tautan konfirmasi. Sebelum
dikonfirmasi, akun dapat masuk tetapi diarahkan untuk memeriksa surel. Pada
lingkungan pengembangan, surel dapat dibuka di `/dev/mailbox`.

![Halaman pendaftaran](screenshots/daftar.png)

### Masuk

Dua cara tersedia pada halaman yang sama:

1. **Surel dan kata sandi.** Formulir mengirim permintaan biasa, bukan melalui
   LiveView, sehingga kata sandi tidak pernah melewati proses LiveView.
2. **Tautan surel.** Pengguna memasukkan surel, menerima tautan sekali pakai,
   lalu masuk tanpa kata sandi.

Pesan kesalahan sengaja disamakan untuk surel tidak dikenal dan kata sandi
salah, agar formulir tidak dapat dipakai memeriksa keberadaan akun.

Percobaan masuk dibatasi lima kali per lima menit untuk kombinasi alamat IP dan
surel. Setelah batas tercapai, muncul pesan untuk mencoba lagi nanti.

![Halaman masuk](screenshots/masuk.png)

### Lupa dan reset kata sandi

`/users/reset-password` mengirim tautan reset. Permintaan dibatasi tiga kali per
lima belas menit per alamat IP. Tautan berlaku sekali pakai dan kedaluwarsa
setelah beberapa jam. Setelah kata sandi diubah, seluruh sesi lama diputus.

### Konfirmasi surel

Tautan konfirmasi membuka `/users/log-in/:token`, mengonfirmasi akun, lalu
memasukkan pengguna ke sesi baru. Bila akun sudah dikonfirmasi, tautan yang sama
hanya menampilkan pesan bahwa akun sudah aktif.

### Sesi

- Sesi disimpan pada cookie bertanda tangan.
- Opsi "Tetap masuk di perangkat ini" memperpanjang masa berlaku sesi.
- Perubahan kata sandi memutus seluruh sesi lain.
- Keluar menghapus token sesi dari basis data, bukan hanya cookie.

### Nonaktifkan dan hapus akun

Keduanya tersedia di `/settings`. Menonaktifkan akun menyembunyikan profil dari
publik tanpa menghapus data. Menghapus akun menghapus seluruh data secara
permanen dan meminta pengguna mengetik nama penggunanya sebagai konfirmasi.

---

## 2. Profil pengguna

### Profil publik

Halaman `/u/:username` menampilkan avatar, sampul, nama, nama pengguna, kepala
berita, bio, lokasi, situs web, keahlian, tautan sosial, ketersediaan, jumlah
pengikut dan mengikuti, serta karya dalam dua tab: karya dan proyek.

![Profil publik](screenshots/profil.png)

### Penyuntingan profil

`/profile/edit` memuat formulir profil, unggahan avatar dan sampul, daftar
keahlian, serta tautan sosial.

![Penyuntingan profil](screenshots/profil-sunting.png)

- **Avatar dan sampul** divalidasi dari magic bytes, diperkecil, dan disandikan
  ulang. Avatar dipotong menjadi persegi dengan lebar maksimum 400 piksel.
- **Keahlian** maksimal dua puluh butir, masing-masing maksimal 50 karakter.
- **Tautan sosial** maksimal sepuluh butir dengan label dan alamat.

### Profil privat

Mengaktifkan "Profil privat" menyembunyikan karya dan proyek dari pengunjung
yang bukan pengikut. Pemilik tetap melihat semuanya. Pengikut baru harus
disetujui melalui tombol mengikuti.

### Daftar pengikut dan mengikuti

`/u/:username/followers` dan `/u/:username/following` menampilkan daftar dengan
penanda apakah pengunjung sudah saling mengikuti.

---

## 3. Umpan sosial

Beranda `/feed` memiliki empat tab:

| Tab | Isi |
| --- | --- |
| Untuk Anda | Postingan publik tujuh hari terakhir, diurutkan berdasarkan skor interaksi |
| Mengikuti | Karya terbaru dari akun yang diikuti |
| Terbaru | Seluruh karya publik terbaru |
| Populer | Karya dengan interaksi terbanyak dalam 30 hari |

Tab disimpan pada query string (`/feed?tab=terbaru`) sehingga tautan dapat
dibagikan dan tombol kembali peramban tetap bekerja. Penyaring kategori memakai
pola yang sama (`/feed?kategori=illustration`).

Tombol "Muat lebih banyak" menambah sepuluh postingan berikutnya tanpa memuat
ulang halaman.

Draf dan postingan yang tidak boleh dilihat pengunjung tidak pernah muncul,
karena penyaringan dilakukan pada query, bukan pada tampilan.

![Beranda](screenshots/beranda.png)

Tema gelap dirancang terpisah, bukan hasil pembalikan warna terang:

![Beranda mode gelap](screenshots/beranda-gelap.png)

---

## 4. Postingan

### Jenis postingan

| Jenis | Kegunaan |
| --- | --- |
| `text` | Catatan atau pemikiran |
| `image` | Satu gambar dengan keterangan |
| `gallery` | Beberapa gambar sekaligus |
| `project_update` | Pembaruan dari sebuah proyek |
| `showcase` | Pameran karya yang sudah selesai |
| `feedback` | Permintaan umpan balik |

### Membuat dan menyunting

`/posts/new` menyediakan formulir dengan pratinjau langsung, penghitung
karakter, pemilih kategori, pengaturan visibilitas, dan unggahan gambar.
Postingan dapat disimpan sebagai draf atau langsung diterbitkan.

![Formulir postingan baru](screenshots/postingan-baru.png)

Batas: isi maksimal 5.000 karakter, maksimal empat gambar per postingan, setiap
gambar maksimal 8 MB.

### Visibilitas

| Nilai | Siapa yang dapat melihat |
| --- | --- |
| `public` | Semua orang |
| `followers` | Pengikut penulis |
| `private` | Hanya penulis |

### Detail postingan

`/posts/:id` menampilkan postingan, komentar bertingkat, dan aksi interaksi.
Pemilik dapat menyematkan postingan, menutup kolom komentar, dan menghapus.

![Detail postingan](screenshots/postingan-detail.png)

### Tagar dan kategori

Tagar ditulis langsung pada isi dengan tanda `#`. Sistem mengekstraknya,
membuat baris tagar bila belum ada, dan menghubungkannya dengan postingan.
Halaman `/tags/:tag` menampilkan seluruh postingan bertagar tersebut.

Kategori dipilih dari daftar tetap: pemrograman, desain UI/UX, fotografi,
ilustrasi, desain grafis, penulisan, video dan motion, arsitektur, proyek
kreatif, dan lainnya.

### Draf

Draf hanya terlihat oleh penulis pada `/feed` dan halaman profil pribadi. Draf
tidak pernah muncul pada umpan publik, pencarian, halaman tagar, maupun daftar
umpan balik.

---

## 5. Interaksi sosial

| Aksi | Perilaku |
| --- | --- |
| Suka | Idempoten; menekan dua kali membatalkan |
| Komentar | Mendukung balasan bertingkat maksimal tiga |
| Bagikan ulang | Membuat postingan turunan yang merujuk aslinya |
| Simpan | Menambahkan ke `/bookmarks` |
| Bagikan | Menyalin tautan ke papan klip |
| Mengikuti | Menambah relasi dan mengirim notifikasi |
| Memblokir | Menyembunyikan konten dua arah |
| Membisukan | Menyembunyikan aktivitas tanpa memutus relasi |

Semua aksi diperiksa di server. Menyembunyikan tombol pada antarmuka bukan
satu-satunya perlindungan: event yang dikirim langsung tanpa melalui tombol
tetap ditolak.

Penghitung suka, komentar, bagikan ulang, dan simpanan diperbarui di dalam
transaksi yang sama dengan penyisipan baris relasi, sehingga tidak pernah
berubah menjadi angka yang salah meskipun ada permintaan bersamaan.

---

## 6. Umpan balik kreatif

Postingan berjenis `feedback` memiliki jenis umpan balik dan status.

| Jenis | Untuk |
| --- | --- |
| `general` | Masukan umum |
| `ui_ux` | Tinjauan antarmuka dan pengalaman |
| `code` | Tinjauan kode |
| `design` | Kritik desain |
| `photography` | Tinjauan foto |
| `suggestions` | Saran perbaikan |

Halaman `/feedback` mengumpulkan seluruh permintaan yang masih terbuka dan dapat
disaring berdasarkan jenis.

![Daftar umpan balik](screenshots/umpan-balik.png)

Penulis postingan dapat menandai satu komentar sebagai "membantu". Komentar
milik sendiri tidak dapat ditandai. Setelah cukup mendapat masukan, penulis
menutup permintaan dengan tombol "Tandai selesai".

---

## 7. Portofolio dan proyek

### Status proyek

`planning`, `in_progress`, `completed`, dan `archived`.

### Halaman proyek

`/projects` menampilkan proyek publik dengan penyaring kategori, status, dan
pencarian judul.

![Daftar proyek](screenshots/proyek.png)

`/projects/:slug` menampilkan sampul, ringkasan, deskripsi, galeri, tonggak,
catatan pembaruan, anggota, dan peluang kolaborasi yang terkait.

![Detail proyek](screenshots/proyek-detail.png)

### Tonggak

Pemilik dan pengelola dapat menambah tonggak dengan target tanggal, menandainya
selesai, dan menghapusnya.

### Anggota

Anggota proyek memiliki peran `owner`, `maintainer`, atau `contributor`. Pemilik
dapat menambah anggota dari daftar pengguna dan mengeluarkannya.

### Catatan pembaruan

Catatan pendek untuk menceritakan perkembangan proyek. Dapat dihapus oleh
penulisnya atau pemilik proyek.

### Galeri

Gambar proyek diunggah dengan validasi yang sama seperti gambar postingan.

---

## 8. Kolaborasi

Pemilik proyek dapat membuka peluang kolaborasi dengan judul, deskripsi, peran
yang dicari, keahlian yang dibutuhkan, tingkat komitmen, dan tenggat.

![Daftar peluang kolaborasi](screenshots/kolaborasi.png)

Pengguna lain dapat melamar dengan pesan singkat. Satu pengguna hanya dapat
melamar satu kali untuk setiap peluang.

Pemilik peluang dapat menerima atau menolak lamaran. Menerima lamaran
menambahkan pelamar sebagai anggota proyek dalam transaksi yang sama. Pelamar
dapat membatalkan lamaran selama masih menunggu keputusan.

Seluruh keputusan diperiksa di server: pengguna yang bukan pemilik peluang tidak
dapat menerima atau menolak lamaran meskipun mengirim event secara langsung.

---

## 9. Pesan waktu nyata

### Daftar percakapan

`/messages` menampilkan percakapan pribadi dan grup, diurutkan berdasarkan pesan
terakhir, dengan jumlah pesan belum dibaca.

![Daftar percakapan](screenshots/pesan.png)

### Ruang percakapan

`/messages/:id` menampilkan riwayat pesan, indikator mengetik, status daring,
dan formulir kirim.

![Ruang percakapan](screenshots/percakapan.png)

Fitur yang tersedia:

- pesan teks hingga 4.000 karakter,
- lampiran gambar,
- balasan pada pesan tertentu,
- reaksi dengan enam emoji,
- penghapusan pesan oleh pengirimnya (penghapusan lunak),
- penanda pesan belum dibaca berdasarkan waktu baca terakhir,
- indikator mengetik yang berhenti sendiri setelah beberapa detik,
- daftar pengguna daring.

Pesan dikirim melalui PubSub ke topik percakapan. Setiap proses yang menerima
pesan memeriksa keanggotaan sebelum menampilkan isi, sehingga percakapan orang
lain tidak dapat disadap dengan menebak id.

### Grup

Grup memiliki nama yang dapat diubah anggotanya. Anggota dapat ditambahkan saat
pembuatan grup. Anggota dapat keluar dari grup.

---

## 10. Notifikasi

Sembilan jenis notifikasi tersedia:

| Jenis | Dipicu oleh |
| --- | --- |
| `new_follower` | Ada pengguna baru mengikuti |
| `post_liked` | Postingan disukai |
| `new_comment` | Komentar baru pada postingan |
| `comment_reply` | Balasan pada komentar |
| `mention` | Penyebutan nama pengguna |
| `new_message` | Pesan baru |
| `collaboration_invitation` | Undangan kolaborasi |
| `collaboration_accepted` | Lamaran diterima |
| `project_update` | Pembaruan proyek |
| `moderation_action` | Tindakan moderasi terhadap akun |

![Halaman notifikasi](screenshots/notifikasi.png)

Notifikasi dikirim ke topik PubSub per pengguna, sehingga muncul tanpa memuat
ulang halaman. Notifikasi ganda dicegah dengan indeks unik pada kombinasi
penerima, jenis, pelaku, dan sasaran. Aksi pada konten sendiri tidak menghasilkan
notifikasi.

Setiap jenis dapat dimatikan pada `/settings`. Notifikasi yang dimatikan tidak
disimpan sama sekali, bukan hanya disembunyikan.

---

## 11. Pencarian dan penemuan

`/search?q=` mencari pada empat kelompok: kreator, proyek, postingan, dan tagar.
Hasil dikelompokkan per tab.

![Pencarian](screenshots/pencarian.png)

`/explore` menampilkan karya populer, proyek unggulan, kreator aktif, dan tagar
terpopuler. Halaman ini dapat dibuka tanpa masuk.

![Jelajah](screenshots/jelajah.png)

Pencarian memakai pencocokan sebagian pada MariaDB. Untuk data berukuran besar,
diperlukan indeks penuh atau mesin pencarian terpisah.

---

## 12. Pelaporan dan moderasi

### Melaporkan

Pengguna dapat melaporkan akun, postingan, komentar, dan pesan dengan memilih
alasan: spam, pelecehan, ujaran kebencian, konten tidak pantas, informasi
menyesatkan, pelanggaran hak cipta, atau lainnya. Laporan ganda dari pelapor yang
sama untuk sasaran yang sama diabaikan.

### Panel moderasi

`/admin` hanya dapat diakses moderator dan administrator. Pemeriksaan peran
dilakukan di server melalui `on_mount`, bukan hanya dengan menyembunyikan menu.

| Halaman | Isi |
| --- | --- |
| `/admin` | Ringkasan angka dan laporan terbaru |
| `/admin/reports` | Antrean laporan dengan penyaring status dan jenis |
| `/admin/reports/:id` | Detail laporan, pratinjau sasaran, dan formulir putusan |
| `/admin/users` | Daftar akun dengan pencarian dan penyaring |
| `/admin/users/:username` | Detail akun, ubah peran, dan tindakan moderasi |
| `/admin/content` | Konten yang memiliki laporan terbuka |
| `/admin/audit` | Catatan tindakan moderator |

![Dasbor moderasi](screenshots/admin-dasbor.png)

![Antrean laporan](screenshots/admin-laporan.png)

### Tindakan

| Tindakan | Akibat |
| --- | --- |
| Peringatan | Tercatat, akun tetap aktif |
| Skors | Akun tidak dapat masuk sampai waktu berakhir |
| Larangan | Akun diblokir permanen |
| Hapus konten | Postingan atau komentar dihapus |
| Ubah peran | Hanya administrator |

Setiap tindakan tercatat pada `moderation_actions` dan `audit_logs`.

---

## 13. Pengaturan

`/settings` mengelompokkan pengaturan menjadi beberapa bagian:

![Halaman pengaturan](screenshots/pengaturan.png)

| Bagian | Isi |
| --- | --- |
| Akun | Ubah surel, nama pengguna, nama tampilan |
| Kata sandi | Ubah kata sandi dengan verifikasi kata sandi lama |
| Tampilan | Tema terang, gelap, atau ikuti sistem; kurangi gerak |
| Privasi | Tampilkan aktivitas; izin pesan dari semua orang, pengikut, atau tidak ada |
| Notifikasi | Nyalakan atau matikan per jenis, dalam aplikasi dan surel |
| Zona berbahaya | Nonaktifkan akun; hapus akun |

Perubahan surel dan kata sandi memerlukan mode sudo: bila sesi sudah lama,
pengguna diminta masuk ulang terlebih dahulu.

---

## 14. Tampilan dan aksesibilitas

- Tata letak responsif untuk desktop, laptop, tablet, dan ponsel.
- Pengalaman ponsel dirancang terpisah: navigasi bawah, tombol aksi mengambang,
  dan target sentuh yang cukup besar.

  ![Tampilan seluler](screenshots/seluler-beranda.png)

- Tema terang dan gelap dengan kontras yang memenuhi WCAG AA.
- Ikon Lucide sebagai SVG sebaris, bukan emoji.
- Seluruh tombol berfungsi; tidak ada tombol hiasan.
- Status kosong, status memuat, dan pesan kesalahan tersedia di setiap halaman.

Rincian teknis aksesibilitas ada di [AKSESIBILITAS.md](AKSESIBILITAS.md).
