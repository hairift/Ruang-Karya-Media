# Panduan Pengguna

Panduan ini ditujukan untuk pengguna RuangKarya: perancang, ilustrator, fotografer, penulis, pengembang, dan siapa pun yang ingin memamerkan karya sekaligus menerima umpan balik yang sungguh-sungguh.

## Daftar isi

1. [Membuat akun](#1-membuat-akun)
2. [Masuk dan keluar](#2-masuk-dan-keluar)
3. [Melengkapi profil](#3-melengkapi-profil)
4. [Menerbitkan karya](#4-menerbitkan-karya)
5. [Menjelajah dan mencari](#5-menjelajah-dan-mencari)
6. [Berinteraksi](#6-berinteraksi)
7. [Meminta dan memberi umpan balik](#7-meminta-dan-memberi-umpan-balik)
8. [Membangun portofolio proyek](#8-membangun-portofolio-proyek)
9. [Mencari kolaborator](#9-mencari-kolaborator)
10. [Berpesan](#10-berpesan)
11. [Notifikasi](#11-notifikasi)
12. [Privasi dan keamanan](#12-privasi-dan-keamanan)
13. [Mengatur tampilan](#13-mengatur-tampilan)
14. [Pintasan papan tunas](#14-pintasan-papan-tunas)
15. [Pertanyaan yang sering muncul](#15-pertanyaan-yang-sering-muncul)

## 1. Membuat akun

Buka `https://ruangkarya.id/users/register`.

![Halaman pendaftaran](screenshots/daftar.png)

Yang perlu diisi:

| Kolom | Aturan |
| --- | --- |
| Nama tampilan | Nama yang terlihat oleh orang lain. Boleh mengandung spasi |
| Nama pengguna | Huruf, angka, dan garis bawah. Unik, tidak dapat diubah sembarangan |
| Email | Satu email untuk satu akun. Dipakai untuk verifikasi dan pemulihan |
| Kata sandi | Minimal 12 karakter, maksimal 72 bita |

Setelah mendaftar, tautan verifikasi dikirim ke email. Klik tautan tersebut untuk mengaktifkan akun. Tautan berlaku 15 menit; bila kedaluwarsa, minta tautan baru dari halaman masuk.

Kata sandi disimpan sebagai hash bcrypt. Tidak ada seorang pun, termasuk administrator, yang dapat melihat kata sandi asli.

## 2. Masuk dan keluar

![Halaman masuk](screenshots/masuk.png)

Masuk lewat `/users/log-in` dengan email dan kata sandi. Opsi "Ingat saya" memperpanjang sesi hingga 14 hari. Tanpa opsi itu, sesi berakhir saat peramban ditutup.

Setelah lima percobaan gagal berturut-turut dari alamat dan email yang sama, masuk diblokir selama lima menit. Ini melindungi akun dari penebakan kata sandi.

Lupa kata sandi:

1. Buka `/users/reset-password`.
2. Masukkan email.
3. Buka tautan pada email yang diterima (berlaku 15 menit).
4. Tentukan kata sandi baru.

Pesan yang muncul selalu sama, baik email terdaftar maupun tidak. Ini disengaja: perbedaan pesan akan membocorkan email mana yang punya akun.

Untuk keluar, buka menu profil di kanan atas, lalu pilih "Keluar".

## 3. Melengkapi profil

Buka `/profile/edit`.

![Menyunting profil](screenshots/profil-sunting.png)

Bagian yang dapat diisi:

- **Avatar** — gambar persegi, minimal 200 × 200 piksel. Sistem membuat versi 400 piksel.
- **Gambar sampul** — ditampilkan melebar di bagian atas profil. Rasio yang baik sekitar 3:1.
- **Bio** — hingga 300 karakter. Tulis satu atau dua kalimat tentang fokus karya Anda.
- **Lokasi** — kota atau wilayah. Boleh dikosongkan.
- **Situs web** — alamat lengkap dengan `https://`.
- **Tautan sosial** — tambahkan beberapa tautan dengan label. Contoh: "Dribbble", "Behance", "GitHub", "Instagram".
- **Keahlian** — tambahkan satu per satu. Contoh: "Tipografi", "Ilustrasi editorial", "Fotografi produk".
- **Ketersediaan** — `Terbuka untuk pekerjaan`, `Terbuka untuk kolaborasi`, atau `Tidak tersedia`. Status ini tampil di profil dan membantu orang lain memahami apakah Anda menerima tawaran.

![Halaman profil](screenshots/profil.png)

Profil menampilkan jumlah pengikut, jumlah yang diikuti, karya yang diterbitkan, dan proyek yang diikuti. Bila profil disetel privat, karya hanya terlihat oleh pengikut yang disetujui.

## 4. Menerbitkan karya

Buka `/posts/new` atau tekan tombol "Buat" pada bilah atas.

![Editor kiriman](screenshots/postingan-baru.png)

Jenis kiriman:

| Jenis | Kegunaan |
| --- | --- |
| Teks | Catatan, pemikiran, pengumuman singkat |
| Satu gambar | Karya tunggal |
| Galeri | Beberapa gambar dalam satu kiriman, tampil sebagai kisi |
| Pembaruan proyek | Kemajuan pada proyek tertentu |
| Pameran karya | Karya jadi yang siap ditampilkan |
| Permintaan umpan balik | Karya yang sedang dikerjakan dan butuh masukan |

Hal yang perlu diketahui:

- **Gambar** divalidasi berdasarkan isi berkas, bukan ekstensinya. Batas 8 MB per berkas; gambar besar diperkecil otomatis hingga sisi terpanjang 1600 piksel.
- **Teks alternatif** wajib untuk setiap gambar. Ini yang dibacakan pembaca layar, dan juga muncul bila gambar gagal dimuat.
- **Tagar** ditulis langsung di dalam teks, misalnya `#tipografi`. Tidak perlu kolom terpisah.
- **Sebutan** ditulis dengan `@nama_pengguna`. Orang yang disebut menerima notifikasi.
- **Kategori** dipilih dari daftar: Ilustrasi, Desain Grafis, Fotografi, Tipografi, UI/UX, Seni Digital, Kerajinan, Penulisan.
- **Visibilitas** menentukan siapa yang dapat melihat: `Publik`, `Pengikut`, atau `Privat`.
- **Draf** disimpan tanpa diterbitkan. Draf hanya terlihat oleh Anda dan tidak muncul di umpan mana pun.

Setelah terbit, kiriman dapat disunting, disematkan ke atas profil, atau dihapus. Menghapus kiriman juga menghapus komentar dan suka di dalamnya.

## 5. Menjelajah dan mencari

### Beranda

![Beranda](screenshots/beranda.png)

Beranda memiliki lima tab:

| Tab | Isi |
| --- | --- |
| Untuk Anda | Campuran kiriman populer dan terbaru, disesuaikan dengan minat |
| Mengikuti | Hanya dari akun yang Anda ikuti |
| Terbaru | Urut waktu terbit |
| Populer | Paling banyak mendapat suka dan komentar dalam beberapa hari terakhir |
| Jelajah | Pintasan ke halaman penemuan |

Gunakan penyaring kategori di atas umpan untuk mempersempit ke satu bidang.

### Jelajah

`/explore` menampilkan karya pilihan, proyek aktif, dan akun yang sedang aktif berkarya.

![Jelajah](screenshots/jelajah.png)

### Pencarian

`/search` mencari tiga hal sekaligus: kiriman, proyek, dan pengguna. Hasil dikelompokkan per jenis.

![Pencarian](screenshots/pencarian.png)

Kiat pencarian:

- Gunakan kata kunci singkat; pencarian mencocokkan sebagian kata.
- Awali dengan `#` untuk mencari tagar.
- Awali dengan `@` untuk mencari nama pengguna.

### Tagar

`/tags/:tag` menampilkan semua kiriman publik dengan tagar tersebut.

## 6. Berinteraksi

![Detail kiriman](screenshots/postingan-detail.png)

| Aksi | Cara | Keterangan |
| --- | --- | --- |
| Suka | Tekan ikon hati | Sekali per akun per kiriman; tekan lagi untuk membatalkan |
| Komentar | Tulis di kolom bawah kiriman | Mendukung balasan bersarang hingga tiga tingkat |
| Balas komentar | Tekan "Balas" pada komentar | Penulis komentar asal menerima notifikasi |
| Simpan | Tekan ikon penanda | Tersimpan di `/bookmarks`, hanya terlihat oleh Anda |
| Bagikan ulang | Tekan ikon daur ulang | Kiriman muncul di profil Anda dengan penanda asal |
| Sematkan | Menu kiriman → "Sematkan" | Hanya untuk kiriman sendiri; tampil paling atas di profil |
| Salin tautan | Menu kiriman → "Salin tautan" | Menyalin URL langsung ke papan klip |

Mengikuti akun:

- Tekan "Ikuti" pada profil. Kiriman akun tersebut mulai muncul di tab "Mengikuti".
- Daftar pengikut dan yang diikuti ada di `/u/:username/followers` dan `/u/:username/following`.
- Pada daftar pengikut, akun yang juga mengikuti Anda ditandai "Saling mengikuti".

Memblokir dan membisukan berbeda:

- **Bisukan** — kiriman akun tersebut tidak muncul di umpan Anda, tetapi ia tetap dapat melihat dan berinteraksi dengan Anda. Tidak ada yang diberi tahu.
- **Blokir** — kedua pihak tidak dapat saling melihat, mengikuti, atau mengirim pesan. Blokir bersifat dua arah dan dapat dibatalkan.

## 7. Meminta dan memberi umpan balik

Halaman `/feedback` mengumpulkan kiriman yang secara eksplisit meminta masukan.

![Umpan balik](screenshots/umpan-balik.png)

Jenis umpan balik yang dapat diminta:

- Umum
- UI/UX
- Tinjauan kode
- Kritik desain
- Tinjauan fotografi
- Saran

Saat memberi umpan balik:

1. Baca konteks yang ditulis peminta. Sering kali ada pertanyaan spesifik, misalnya "apakah hierarki tipografinya sudah jelas?".
2. Jawab pertanyaan itu lebih dahulu sebelum memberi catatan lain.
3. Bila masukan Anda membantu, peminta dapat menandainya "Membantu". Tanda ini tampil pada komentar Anda.
4. Setelah cukup masukan terkumpul, peminta menandai permintaan sebagai "Selesai". Kiriman tetap ada, tetapi tidak lagi muncul di daftar permintaan aktif.

## 8. Membangun portofolio proyek

Proyek adalah wadah untuk karya yang berkembang: kumpulan gambar, tonggak pencapaian, dan anggota tim.

Buat proyek di `/projects/new`. Daftar proyek ada di `/projects`.

![Daftar proyek](screenshots/proyek.png)

![Detail proyek](screenshots/proyek-detail.png)

Bagian proyek:

| Bagian | Isi |
| --- | --- |
| Ringkasan | Judul, deskripsi, kategori, status, dan gambar sampul |
| Galeri | Beberapa gambar hasil karya |
| Tonggak | Titik pencapaian berurutan, masing-masing dengan tanggal dan keterangan |
| Anggota | Kolaborator dengan peran Pemilik, Pemelihara, atau Kontributor |
| Pembaruan | Catatan kemajuan yang tampil seperti kiriman di umpan |

Status proyek: `Draf`, `Sedang berjalan`, `Selesai`, `Diarsipkan`. Hanya proyek berstatus selain draf yang tampil publik.

Hak per peran:

| Peran | Dapat |
| --- | --- |
| Pemilik | Semua hal, termasuk menghapus proyek dan mengatur peran |
| Pemelihara | Menyunting proyek, menambah anggota, mengelola tonggak dan pembaruan |
| Kontributor | Menambah pembaruan dan gambar galeri |

## 9. Mencari kolaborator

`/collaborations` memuat peluang kolaborasi yang dibuka oleh pemilik proyek.

![Kolaborasi](screenshots/kolaborasi.png)

Setiap peluang menyebutkan peran yang dicari, keahlian yang diharapkan, dan jumlah orang yang dibutuhkan.

Melamar:

1. Buka peluang.
2. Tekan "Lamar".
3. Tulis pesan singkat: apa yang akan Anda kerjakan dan mengapa Anda cocok. Sertakan tautan karya yang relevan.
4. Kirim. Pemilik proyek menerima notifikasi.

Setelah melamar, status lamaran dapat dipantau di halaman peluang: `Menunggu`, `Diterima`, atau `Ditolak`. Anda dapat membatalkan lamaran selama masih menunggu. Bila diterima, Anda otomatis menjadi anggota proyek dengan peran yang sesuai.

## 10. Berpesan

`/messages` memuat seluruh percakapan.

![Daftar percakapan](screenshots/pesan.png)

![Ruang percakapan](screenshots/percakapan.png)

Fitur:

- **Percakapan langsung** dengan satu orang, dan **grup** dengan beberapa orang.
- **Status daring** — titik hijau menandakan lawan bicara sedang aktif.
- **Indikator menulis** — muncul saat lawan bicara sedang menyusun pesan.
- **Tanda dibaca** — dua tanda centang menandakan pesan sudah dibaca.
- **Hitungan belum dibaca** — angka pada ikon pesan di bilah atas.
- **Reaksi** — tekan dan tahan sebuah pesan, pilih emoji.
- **Balas** — mengutip pesan tertentu agar konteksnya jelas.
- **Lampiran** — gambar hingga 8 MB dan dokumen (PDF, DOC, DOCX, XLS, XLSX, PPT, PPTX, TXT, CSV, ZIP) hingga 10 MB, paling banyak empat berkas per pesan. Gambar tampil langsung di percakapan, dokumen tampil sebagai kartu dengan tautan unduh dan nama berkas aslinya.
- **Hapus pesan** — hanya untuk pesan sendiri; pesan yang dihapus menampilkan penanda, bukan hilang tanpa jejak.

Pesan dari akun yang Anda blokir tidak akan sampai, dan percakapannya ditandai sebagai diblokir.

## 11. Notifikasi

`/notifications` mengumpulkan seluruh pemberitahuan.

![Notifikasi](screenshots/notifikasi.png)

Jenis notifikasi:

1. Suka pada kiriman
2. Komentar baru
3. Balasan komentar
4. Pengikut baru
5. Sebutan (`@nama`)
6. Undangan atau penerimaan kolaborasi
7. Lamaran kolaborasi baru
8. Pembaruan proyek yang Anda ikuti
9. Pesan langsung baru

Notifikasi sejenis yang berulang dalam waktu singkat digabung, sehingga Anda tidak menerima sepuluh pemberitahuan untuk sepuluh suka pada satu kiriman. Aksi terhadap diri sendiri tidak pernah menghasilkan notifikasi.

Notifikasi dapat ditandai dibaca satu per satu atau seluruhnya sekaligus. Preferensi per jenis diatur di `/settings`.

## 12. Privasi dan keamanan

Di `/settings`:

![Pengaturan](screenshots/pengaturan.png)

| Pengaturan | Pilihan |
| --- | --- |
| Visibilitas profil | Publik atau Privat |
| Siapa yang dapat mengirim pesan | Semua orang, hanya yang diikuti, tidak ada |
| Siapa yang dapat menyebut | Semua orang, hanya yang diikuti |
| Notifikasi | Nyalakan/matikan per jenis |
| Email | Ubah alamat email (perlu konfirmasi) |
| Kata sandi | Ubah kata sandi (perlu kata sandi saat ini) |
| Sesi | Lihat dan akhiri sesi aktif di perangkat lain |
| Nonaktifkan akun | Menyembunyikan profil tanpa menghapus data |
| Hapus akun | Menghapus akun beserta seluruh isinya, permanen |

Menghapus akun tidak dapat dibatalkan. Semua kiriman, komentar, proyek, dan pesan akan hilang. Pertimbangkan menonaktifkan akun terlebih dahulu bila hanya ingin berhenti sementara.

Melaporkan konten: setiap kiriman, komentar, profil, dan pesan memiliki menu "Laporkan". Pilih alasan yang paling sesuai dan, bila perlu, tambahkan keterangan. Laporan ditinjau moderator. Pelapor tidak diberi tahu identitas peninjau, dan pihak yang dilaporkan tidak diberi tahu siapa yang melaporkan.

## 13. Mengatur tampilan dan bunyi

RuangKarya menyediakan tiga pilihan tema: **terang**, **gelap**, dan **mengikuti sistem**. Pengalih tersedia di navigasi samping pada layar lebar, di bilah atas pada layar kecil, dan juga pada halaman muka sebelum Anda masuk. Pilihan disimpan di peramban dan diingat pada kunjungan berikutnya, termasuk saat Anda keluar.

![Mode gelap](screenshots/beranda-gelap.png)

Bila sistem operasi disetel mengikuti waktu (terang pada siang, gelap pada malam), RuangKarya mengikuti setelan itu pada kunjungan pertama.

Di sebelah pengalih tema terdapat tombol bunyi. Bunyi antarmuka yang pendek dibunyikan saat Anda menyukai, menyimpan, mengirim, atau menerima sesuatu. Bunyi disintesis langsung oleh peramban sehingga tidak ada berkas audio yang perlu diunduh, dan tombol yang sama mematikannya bila Anda lebih suka ruang yang sunyi. Bila sistem operasi Anda meminta pengurangan gerak atau animasi, bunyi tidak dibunyikan secara bawaan.

## 14. Pintasan papan tunas

| Tombol | Fungsi |
| --- | --- |
| `Tab` | Berpindah ke elemen interaktif berikutnya |
| `Shift` + `Tab` | Berpindah ke elemen sebelumnya |
| `Enter` | Mengaktifkan tautan atau tombol yang sedang fokus |
| `Spasi` | Mengaktifkan tombol, atau menggulir ke bawah |
| `Esc` | Menutup dialog, menu, atau pratinjau |
| `Ctrl` + `Enter` | Mengirim kiriman atau komentar dari dalam kolom teks |

Setiap elemen yang dapat difokuskan memiliki garis fokus yang jelas. Bila Anda memakai pembaca layar, tombol "Lewati ke konten utama" tersedia sebagai elemen pertama pada setiap halaman.

## 15. Pertanyaan yang sering muncul

**Apakah karya saya tetap milik saya?**
Ya. Anda memegang hak atas karya yang Anda unggah. RuangKarya tidak mengklaim kepemilikan atas karya pengguna.

**Berapa ukuran gambar maksimum?**
8 MB per berkas. Gambar di atas 1600 piksel pada sisi terpanjang akan diperkecil otomatis. Format yang diterima: JPEG, PNG, dan GIF. Jenis berkas ditentukan dari isi, bukan dari ekstensi.

**Mengapa gambar saya ditolak?**
Kemungkinan berkasnya rusak, melebihi 8 MB, atau jenisnya tidak dikenali. Jenis ditentukan dari isi berkas, bukan ekstensi. Mengganti nama `dokumen.pdf` menjadi `gambar.png` tidak akan lolos.

**Bisakah mengubah nama pengguna?**
Bisa, tetapi alamat profil lama menjadi tidak berlaku dan tautan lama akan mati. Lakukan sebelum membagikan tautan profil secara luas.

**Mengapa kiriman saya tidak muncul di Jelajah?**
Jelajah hanya memuat kiriman berstatus publik dari profil publik. Kiriman dengan visibilitas `Pengikut` atau `Privat` tidak akan pernah muncul di sana.

**Apa bedanya draf dan privat?**
Draf belum diterbitkan dan hanya terlihat oleh Anda. Privat sudah diterbitkan tetapi hanya terlihat oleh Anda. Draf tidak muncul di umpan mana pun, termasuk umpan Anda sendiri.

**Bagaimana cara berhenti menerima email?**
Matikan notifikasi email per jenis di `/settings`. Email penting seperti verifikasi dan pemulihan kata sandi tetap dikirim karena dibutuhkan untuk mengakses akun.

**Apakah pesan yang dihapus benar-benar hilang?**
Isi pesan dihapus dari basis data. Penanda "Pesan ini telah dihapus" tetap ada agar urutan percakapan tidak membingungkan.

**Mengapa saya tidak bisa mengirim pesan ke seseorang?**
Kemungkinan orang tersebut membatasi pesan hanya untuk akun yang ia ikuti, atau Anda diblokir. Dalam kedua kasus, RuangKarya tidak memberi tahu alasan spesifik untuk melindungi privasi pihak lain.
