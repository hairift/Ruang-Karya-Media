# Pertanyaan yang sering diajukan

Jawaban singkat untuk pertanyaan yang paling sering muncul. Setiap jawaban
menautkan dokumen yang membahasnya lebih rinci.

## Umum

**Apa itu RUANGKARYA?**

Platform jejaring sosial untuk pekerja kreatif. Fokusnya tiga hal yang jarang
didapat di platform umum: karya yang ditampilkan sebagai proses, umpan balik
terstruktur, dan kolaborasi yang punya alur jelas. Rincian lengkap ada di
[FITUR.md](FITUR.md).

**Apakah ini purwarupa atau aplikasi jadi?**

Aplikasi jadi. Setiap tombol yang terlihat memanggil fungsi yang nyata, setiap
halaman punya keadaan memuat, kosong, dan galat, dan setiap aksi yang mengubah
data diperiksa otorisasinya di server. Ada 356 uji otomatis dan 30 tangkapan
layar yang diambil dari aplikasi berjalan, bukan dari gambar rancangan.

**Apakah gratis?**

Kode sumbernya bebas dipakai dengan lisensi AGPL-3.0. Anda boleh menjalankan
sendiri tanpa biaya lisensi. Biaya yang tersisa hanyalah server dan domain.
Bila Anda mengubah kode lalu menjalankannya sebagai layanan publik, AGPL
mewajibkan perubahan itu dibuka dengan lisensi yang sama.

**Apakah ada aplikasi Android atau iOS?**

Belum. Antarmukanya responsif dan sudah diuji pada lebar layar ponsel, tetapi
tidak ada aplikasi native. Karena tidak ada API JSON, aplikasi native juga tidak
dapat dibangun di atas API publik — lihat [API.md](API.md).

**Bahasa apa saja yang didukung?**

Antarmuka saat ini hanya Bahasa Indonesia, ditulis langsung di templat. Gettext
sudah terpasang tetapi belum dipakai untuk terjemahan, jadi menambah bahasa
berarti memindahkan teks ke katalog gettext lebih dulu.

## Akun dan keamanan

**Kenapa kata sandi minimal 12 karakter?**

Karena kata sandi pendek adalah penyebab kebocoran akun yang paling umum, dan
batas 12 karakter adalah titik di mana panjang mulai mengalahkan kompleksitas.
Batas atas 72 byte berasal dari bcrypt, yang memotong masukan lebih panjang dari
itu. Aturan lengkapnya ada di [AUTENTIKASI.md](AUTENTIKASI.md).

**Apakah surel harus diverifikasi?**

Untuk memakai seluruh fitur, ya. Tautan verifikasi dikirim saat pendaftaran dan
dapat dilihat di `/dev/mailbox` ketika pengembangan. Akun yang belum terverifikasi
tetap bisa masuk, tetapi tidak dapat memicu notifikasi ke pengguna lain.

**Bagaimana kalau lupa kata sandi?**

Gunakan halaman `/users/reset-password`. Tautan berlaku terbatas dan hanya dapat
dipakai sekali. Meminta tautan baru membatalkan tautan sebelumnya.

**Apakah akun bisa dihapus permanen?**

Bisa, dari `/settings`. Penghapusan menghapus akun beserta data yang bergantung
padanya. Ada juga opsi menonaktifkan akun sementara, yang menyembunyikan profil
tanpa menghapus apa pun.

**Bagaimana melindungi akun dari percobaan masuk berulang?**

Percobaan masuk dibatasi lima kali per lima menit per alamat IP. Pesan galat
untuk surel yang tidak dikenal dan kata sandi yang salah sengaja dibuat sama,
sehingga keberadaan sebuah akun tidak dapat ditebak. Rincian di
[KEAMANAN.md](KEAMANAN.md).

## Karya dan interaksi

**Kenapa unggahan saya ditolak?**

Tiga penyebab yang paling sering:

| Pesan | Arti |
| --- | --- |
| Berkas terlalu besar | Gambar maksimal 8 MB, lampiran pesan maksimal 10 MB |
| Format tidak didukung | Hanya `.jpg`, `.jpeg`, `.png`, dan `.gif` |
| Teks alternatif wajib diisi | Setiap gambar harus punya deskripsi untuk pembaca layar |

Batas dan pemeriksaannya dijelaskan di [STORAGE.md](STORAGE.md).

**Kenapa gambar saya harus punya teks alternatif?**

Karena gambar tanpa deskripsi tidak dapat dibaca pengguna pembaca layar, dan itu
membuat karya mereka yang paling butuh akses justru tidak bisa menikmatinya.
Formulir menolak menyimpan bila kolom itu kosong, bukan sekadar mengingatkan.

**Apa bedanya simpan, sematkan, dan bagikan ulang?**

- **Simpan** menyimpan kiriman ke daftar pribadi di `/bookmarks`, tidak terlihat
  orang lain.
- **Sematkan** menaruh kiriman di bagian atas profil Anda; hanya pemilik akun
  yang dapat melakukannya.
- **Bagikan ulang** membuat kiriman baru yang menunjuk ke kiriman asal, terlihat
  oleh pengikut Anda.

**Apakah kiriman bisa disunting setelah terbit?**

Bisa, dan kiriman yang pernah disunting diberi penanda. Ini disengaja: pembaca
berhak tahu bahwa isi yang mereka komentari mungkin sudah berubah.

**Bagaimana umpan "Untuk Anda" menyusun urutan?**

Dari kiriman terbaru dengan pengecualian: kiriman yang baru Anda terbitkan
sendiri diletakkan paling atas agar langsung terlihat. Tab **Populer** memakai
urutan berbeda — dihitung dari interaksi, sehingga kiriman baru tanpa interaksi
belum muncul di sana.

## Kolaborasi dan pesan

**Apakah pesannya benar-benar realtime?**

Ya, lewat WebSocket, bukan polling. Pesan baru, indikator sedang menulis, tanda
dibaca, reaksi, dan notifikasi semuanya dikirim melalui PubSub. Untuk mengujinya
sendiri, buka dua peramban berbeda, masuk sebagai dua akun, lalu kirim pesan.
Cara memverifikasinya ada di [REALTIME.md](REALTIME.md).

**Bisakah mengirim gambar atau dokumen di pesan?**

Gambar bisa, dengan batas 10 MB. Dokumen lain seperti PDF atau ZIP belum
didukung; daftar format yang diterima dibatasi di `lib/ruang_karya/media.ex`.

**Bagaimana cara membuat percakapan grup?**

Di `/messages`, tekan tombol percakapan baru, pilih lebih dari satu orang, lalu
beri nama grup. Anggota grup dapat diganti namanya oleh pembuatnya, dan setiap
anggota dapat keluar sendiri.

**Apa yang terjadi bila saya memblokir seseorang?**

Blokir bersifat dua arah dan menyeluruh: keduanya tidak dapat saling mengikuti,
melihat kiriman, mengirim pesan, atau menyebut. Berbeda dengan bisukan, yang
hanya menyembunyikan kiriman mereka dari umpan Anda tanpa memberi tahu siapa pun.

## Teknis

**Kenapa Elixir dan Phoenix, bukan Node.js atau Laravel?**

Karena kebutuhan utamanya adalah banyak koneksi yang saling berhubungan secara
waktu-nyata. Satu proses BEAM menangani ribuan koneksi WebSocket tanpa proses
terpisah, tanpa Redis, dan tanpa antrean pesan. LiveView juga menghapus hampir
seluruh JavaScript yang biasanya diperlukan untuk antarmuka seperti ini.
Pembahasan lengkap ada di [ARSITEKTUR.md](ARSITEKTUR.md).

**Kenapa MariaDB, bukan PostgreSQL?**

MariaDB dipilih karena kesederhanaan operasional dan karena tidak ada kebutuhan
yang menuntut fitur khusus PostgreSQL. Semua akses data melewati Ecto, jadi
mengganti adapter ke PostgreSQL adalah pekerjaan yang terbatas pada migrasi dan
beberapa query mentah.

**Kenapa tidak ada API JSON atau REST?**

Karena seluruh antarmuka adalah LiveView. Menambahkan API JSON berarti
menambahkan lapisan otorisasi kedua yang harus selalu sinkron dengan yang
pertama — sumber bug yang tidak perlu. Bila Anda butuh integrasi, pakai lapisan
context di `lib/ruang_karya/`. Alasannya dijelaskan di [API.md](API.md).

**Bagaimana mengganti penyimpanan ke S3 atau object storage lain?**

Lewat abstraksi `RuangKarya.Storage`. Tambahkan modul adapter baru, daftarkan
pada konfigurasi, lalu setel `STORAGE_ADAPTER` di `.env`. Pemanggil di lapisan
context tidak perlu diubah. Langkahnya ada di [STORAGE.md](STORAGE.md).

**Bagaimana mencadangkan data?**

Basis data adalah satu-satunya sumber kebenaran, ditambah direktori unggahan.

```bash
mysqldump --single-transaction --routines ruang_karya > cadangan.sql
tar -czf unggahan.tar.gz priv/static/uploads
```

Simpan keduanya pada waktu yang berdekatan; berkas unggahan tanpa baris basis
data yang merujuknya tidak berguna, dan sebaliknya.

**Apakah bisa dijalankan tanpa Docker?**

Bisa, dan itu cara yang didokumentasikan. Elixir, MariaDB, dan satu perintah
`mix phx.server` sudah cukup. Docker tersedia sebagai pilihan, bukan keharusan.
Lihat [DEPLOYMENT.md](DEPLOYMENT.md).

**Berapa besar sumber dayanya?**

Untuk pemakaian komunitas kecil, satu VPS 2 vCPU dan 2 GB RAM sudah memadai
karena BEAM menangani konkurensi dengan efisien. Angka pastinya bergantung pada
jumlah koneksi bersamaan dan ukuran basis data.

## Operasional dan moderasi

**Bagaimana menangani laporan pengguna?**

Laporan masuk ke `/admin/reports`. Setiap laporan punya riwayat, dan tindakan
yang diambil tercatat pada jejak audit yang tidak dapat disunting. Alur lengkap
ada di [PANDUAN_ADMIN.md](PANDUAN_ADMIN.md).

**Apakah moderator bisa menghapus data tanpa jejak?**

Tidak. Setiap tindakan moderasi menulis entri audit berisi pelaku, sasaran,
alasan, dan waktu. Entri itu tidak dapat diubah atau dihapus dari antarmuka.

**Bagaimana menonaktifkan pendaftaran publik?**

Belum ada saklar konfigurasi untuk itu. Cara yang benar adalah menghapus rute
`/users/register` dari `lib/ruang_karya_web/router.ex` dan membuat akun lewat
`iex -S mix`. Bila kebutuhan ini berulang, sebaiknya dijadikan opsi konfigurasi
agar tidak perlu mengubah kode.

**Di mana melihat log dan metrik?**

Metrik tersedia lewat `telemetry` dan dapat dilihat di LiveDashboard pada
lingkungan pengembangan. Pada produksi, log ditulis ke `stdout` mengikuti
kebiasaan rilis OTP, sehingga dapat dikumpulkan systemd atau Docker. Lihat
[DEPLOYMENT.md](DEPLOYMENT.md).

---

Bila pertanyaan Anda belum terjawab, buka
[diskusi](https://github.com/hairift/Ruang-Karya-Media/issues) atau periksa
[TROUBLESHOOTING.md](TROUBLESHOOTING.md) untuk masalah teknis yang spesifik.
