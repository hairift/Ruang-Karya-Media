# Catatan Perubahan

Seluruh perubahan penting pada RuangKarya dicatat di sini.

Format mengikuti [Keep a Changelog](https://keepachangelog.com/id/1.1.0/), dan proyek ini memakai [Semantic Versioning](https://semver.org/lang/id/).

## [Belum dirilis]

Belum ada perubahan.

## [1.0.2] - 2026-12-06

Rilis dokumentasi. Tidak ada perubahan perilaku pada fitur yang sudah ada,
kecuali satu variabel konfigurasi yang sebelumnya tidak berpengaruh.

### Ditambahkan

**Dokumentasi**

- `docs/README.md` sebagai pusat dokumentasi, memetakan setiap dokumen menurut
  empat jalur pembaca: yang ingin mencoba, memahami kode, memasang di server,
  dan mengelola komunitas.
- Lima dokumen baru: `MULAI_CEPAT.md`, `API.md`, `PANDUAN_DEVELOPER.md`,
  `LISENSI_PIHAK_KETIGA.md`, dan `FAQ.md`. Jumlah dokumen menjadi 24 berkas.
- Logo pada kepala README, disajikan lewat `<picture>` dengan varian terang dan
  gelap sesuai tema GitHub, beserta lencana versi, lisensi, jumlah uji, dan
  cakupan.
- `docs/assets/` berisi logo lengkap dan ikon dengan latar transparan, dihasilkan
  dari berkas presentasi logo asli.
- Dua tangkapan layar baru: `tentang.png` dan `tentang-gelap.png`.

**Halaman Tentang**

- Logo, angka platform yang diambil langsung dari basis data, dan versi aplikasi
  yang dibaca dari metadata sehingga tidak pernah berbeda dari `mix.exs`.
- Rincian enam kemampuan inti, alur pemakaian empat langkah, contoh warna
  identitas visual beserta nilai heksanya, tanya jawab, dan kredit penulis.
- Tautan ke dokumentasi yang paling sering dibutuhkan.

### Diubah

- `STORAGE_ADAPTER` kini benar-benar dibaca `config/runtime.exs`. Sebelumnya
  variabel itu hanya tercantum di `.env.example` tanpa efek apa pun. Nilai yang
  tidak dikenal menghentikan aplikasi saat mulai, bukan diam-diam kembali ke
  penyimpanan lokal.
- `INSTALASI.md` menyebut jumlah uji yang benar dan menautkan `MULAI_CEPAT.md`.
- `STORAGE.md` menjelaskan dua cara mengganti adapter penyimpanan.
- `test/peramban/ambil-tangkapan.mjs` menunggu peristiwa `load` alih-alih
  `networkidle`, yang tidak andal ketika pengawas kode pengembangan berjalan,
  dan ikut mengambil tangkapan halaman Tentang.

## [1.0.1] - 2026-12-06

Rilis perbaikan. Seluruh modul tetap berfungsi; rilis ini menutup cacat
tampilan, sesi, unggahan, dan interaksi yang ditemukan setelah 1.0.0.

### Diperbaiki

**Tampilan dan tema**

- Pita "Prinsip" pada halaman muka tidak lagi menampilkan teks krem di atas
  latar krem pada mode gelap. Warna navy sekarang dipakai sebagai permukaan
  merek yang tetap gelap di kedua mode, dengan pasangan warna `--rk-on-navy`
  untuk seluruh teks di atasnya.
- Pengalih tema berfungsi di halaman yang dirender *controller* (halaman muka,
  tentang, autentikasi). Sebelumnya pengalih mengandalkan `Phoenix.LiveView.JS`
  yang tidak punya soket pada halaman tersebut.
- Judul dokumen tidak lagi tercetak ganda menjadi "RUANGKARYA · RUANGKARYA".
  Penyusunan judul dipindahkan ke `RuangKaryaWeb.Layouts.judul_dokumen/1`.
- Penanda `id` pada pengalih tema dibuat unik per pemakaian sehingga tidak ada
  lagi galat "Multiple IDs detected" di konsol peramban.

**Sesi dan navigasi**

- Kerangka aplikasi kini membedakan tamu dan anggota secara jelas. Tamu melihat
  bilah atas dengan navigasi publik, tombol Masuk dan Daftar, serta pemberitahuan
  bahwa mereka menjelajah sebagai tamu. Anggota melihat navigasi samping penuh
  dengan lencana pesan, lencana notifikasi, tombol "Buat karya", dan kartu
  pengguna.
- Halaman jelajah, proyek, dan kolaborasi memakai kerangka yang sama sehingga
  status sesi selalu terlihat, tidak lagi tampak identik antara tamu dan anggota.
- Foto profil pengguna yang sedang masuk ikut dimuat bersama token sesi. Tanpa
  ini avatar di navigasi selalu jatuh ke inisial huruf meskipun pengguna sudah
  mengunggah foto.
- Pengirim pesan pada percakapan memuat profilnya sehingga avatar tampil sebagai
  foto, bukan inisial.

**Unggahan berkas**

- Berkas unggahan kini benar-benar disajikan. Direktori `uploads` ditambahkan ke
  `static_paths/0`, sehingga foto profil, gambar sampul, dan lampiran pesan tidak
  lagi tampil rusak karena `Plug.Static` menolak jalurnya.
- Unggah avatar dan gambar sampul langsung tersimpan setelah berkas dipilih.
  Sebelumnya berkas hanya singgah di berkas sementara karena laporan progres
  unggahan tidak pernah ditangani.
- Pesan dapat memuat gambar dan dokumen. Berkas gambar melewati pemrosesan
  thumbnail, dokumen disimpan apa adanya dengan tautan unduh dan nama asli.
- Berkas yang masih dalam proses unggahan dibatalkan sebelum pesan dikirim agar
  pengiriman tidak gagal.
- Menyisipkan gambar pada formulir karya tidak lagi menghentikan proses LiveView.
  Formulir karya dan formulir proyek memakai `phx-target={@myself}` padahal
  keduanya LiveView, bukan LiveComponent. Halaman tampak normal sampai pengguna
  memilih berkas, lalu prosesnya berhenti dengan `KeyError` dan gambar tidak
  pernah terunggah.

**Interaksi**

- Tombol suka, simpan, dan bagikan ulang langsung berubah tanpa memuat ulang
  halaman. Sebelumnya penghitung diperbarui tetapi penanda status tidak, sehingga
  ikon baru berubah setelah halaman dimuat ulang.
- Tombol bagikan benar-benar berfungsi: memakai Web Share API pada perangkat
  sentuh dan kembali ke papan klip pada peramban desktop, disertai pemberitahuan.
- Lencana notifikasi bertambah tanpa memuat ulang di halaman mana pun, bukan
  hanya di halaman notifikasi.
- Karya yang baru diterbitkan muncul di puncak umpan "Untuk Anda" milik
  penulisnya, tidak lagi tenggelam di bawah karya lama yang sudah berinteraksi.

### Ditambahkan

- Umpan balik bunyi antarmuka yang disintesis dengan Web Audio API: suka, batal,
  simpan, reaksi, kirim, notifikasi, klik, dan galat. Tidak ada berkas audio yang
  perlu diunduh, dan preferensi aktif/nonaktif tersimpan di peramban.
- Logo RUANGKARYA versi terang dan gelap beserta favicon, ikon sentuh, dan warna
  tema peramban yang mengikuti mode tampilan.
- Berkas contoh nyata di `priv/static/images/karya/`: enam foto profil dan delapan
  gambar karya yang dipakai data contoh, menggantikan kotak abu-abu.
- `test/ruang_karya_web/regresi_tampilan_test.exs` untuk menjaga perbaikan judul
  dokumen, penyajian berkas unggahan, dan pemuatan profil pada sesi.

## [1.0.0] - 2026-06-12

Rilis pertama. Seluruh modul dari A hingga M berfungsi dan teruji.

### Ditambahkan

**Autentikasi**

- Pendaftaran dengan verifikasi email, tautan berlaku 15 menit.
- Masuk dengan opsi "ingat saya" yang memperpanjang sesi hingga 14 hari.
- Keluar, lupa kata sandi, atur ulang kata sandi, dan ubah kata sandi.
- Manajemen sesi aktif per perangkat.
- Penonaktifan dan penghapusan akun.
- Keunikan nama pengguna dan email ditegakkan di tingkat basis data.
- Validasi kata sandi 12–72 bita dengan hash bcrypt.
- Pembatasan percobaan masuk: 5 kali per 5 menit per kombinasi alamat IP dan email.
- Pembatasan permintaan reset kata sandi: 3 kali per 15 menit.
- Pesan galat setara untuk email terdaftar dan tidak terdaftar, mencegah enumerasi akun.

**Profil pengguna**

- Avatar dengan versi 400 piksel, gambar sampul, bio, lokasi, dan situs web.
- Tautan sosial berlabel, dapat ditambah dan dihapus satu per satu.
- Keahlian sebagai daftar terpisah, bukan teks bebas.
- Status ketersediaan: terbuka untuk pekerjaan, terbuka untuk kolaborasi, tidak tersedia.
- Statistik pengikut, yang diikuti, karya, dan proyek.
- Profil publik atau privat, dengan penyaringan karya di sisi server.
- Daftar pengikut dan yang diikuti, lengkap dengan penanda saling mengikuti.

**Umpan sosial**

- Lima tab: Untuk Anda, Mengikuti, Terbaru, Populer, dan Jelajah.
- Penyaring kategori pada umpan.
- Halaman tagar pada `/tags/:tag`.
- Pemuatan bertahap dengan tombol muat lebih banyak.
- Draf dikecualikan dari seluruh umpan, termasuk umpan pemiliknya.

**Kiriman**

- Enam jenis kiriman: teks, satu gambar, galeri, pembaruan proyek, pameran karya, permintaan umpan balik.
- Draf, terbit, sunting, hapus, dan sematkan.
- Tagar di dalam teks, sebutan dengan `@nama_pengguna`, dan kategori.
- Visibilitas publik, pengikut, atau privat, ditegakkan di server.
- Teks alternatif wajib untuk setiap gambar.
- Bagikan ulang dengan penanda asal, serta simpan ke koleksi pribadi.

**Interaksi sosial**

- Suka dan batal suka dengan penghitung yang konsisten.
- Komentar dan balasan bersarang hingga tiga tingkat.
- Sebutan yang menghasilkan notifikasi.
- Ikuti dan berhenti mengikuti.
- Blokir dua arah dan bisukan satu arah, dengan perbedaan perilaku yang jelas.

**Umpan balik kreatif**

- Enam jenis permintaan masukan: umum, UI/UX, tinjauan kode, kritik desain, tinjauan fotografi, saran.
- Penandaan masukan yang membantu.
- Penutupan permintaan setelah cukup masukan terkumpul.
- Halaman `/feedback` yang mengumpulkan seluruh permintaan terbuka.

**Portofolio proyek**

- Empat status proyek: draf, sedang berjalan, selesai, diarsipkan.
- Galeri gambar, tonggak pencapaian berurutan, dan pembaruan berkala.
- Anggota dengan peran pemilik, pemelihara, dan kontributor.
- Hak kelola diperiksa per peran di server.

**Kolaborasi**

- Peluang kolaborasi dengan peran, keahlian yang diharapkan, dan kuota.
- Lamaran dengan pesan pengantar.
- Penerimaan, penolakan, dan pembatalan lamaran.
- Penerimaan menambahkan pelamar sebagai anggota proyek secara otomatis.
- Kuota tim ditegakkan saat menerima lamaran.

**Pesan realtime**

- Percakapan langsung dan grup.
- Status daring lewat Phoenix Presence.
- Indikator sedang menulis dengan kedaluwarsa otomatis.
- Tanda dibaca dan hitungan belum dibaca.
- Reaksi dengan emoji, balasan berkutip, dan lampiran gambar.
- Penghapusan pesan dengan penanda, bukan penghilangan tanpa jejak.
- Percakapan yang diblokir ditandai dan tidak dapat mengirim pesan.

**Notifikasi realtime**

- Sembilan jenis notifikasi: suka, komentar, balasan, pengikut baru, sebutan, kolaborasi, lamaran, pembaruan proyek, dan pesan langsung.
- Hitungan belum dibaca pada bilah atas, diperbarui lewat PubSub.
- Penandaan dibaca satu per satu atau seluruhnya.
- Preferensi per jenis notifikasi.
- Penggabungan notifikasi sejenis yang berulang dalam jendela waktu singkat.
- Aksi terhadap diri sendiri tidak pernah menghasilkan notifikasi.

**Pencarian dan penemuan**

- Pencarian gabungan untuk kiriman, proyek, dan pengguna dengan hasil dikelompokkan.
- Pencarian tagar lewat `#` dan pengguna lewat `@`.
- Halaman jelajah dengan karya pilihan, proyek aktif, dan akun yang sedang berkarya.

**Pelaporan dan moderasi**

- Pelaporan pengguna, kiriman, komentar, dan pesan dengan enam alasan.
- Panel moderasi dengan dasbor ringkas.
- Antrean laporan dengan penyaring status, jenis sasaran, dan alasan.
- Detail laporan dengan riwayat tindakan sasaran.
- Tindakan pengguna: batasi, tangguhkan, larang, dan pulihkan, masing-masing dengan alasan wajib.
- Peninjauan dan penghapusan konten.
- Jejak audit menambah-saja untuk seluruh tindakan moderasi dan perubahan peran.

**Pengaturan**

- Visibilitas profil, siapa yang dapat mengirim pesan, siapa yang dapat menyebut.
- Preferensi notifikasi per jenis.
- Perubahan email dengan konfirmasi.
- Perubahan kata sandi dengan verifikasi kata sandi saat ini.

**Antarmuka dan aksesibilitas**

- Mode terang dan gelap yang dirancang terpisah, disimpan di peramban.
- Tata letak responsif dari 360 px hingga 1440 px, dengan bilah navigasi bawah khusus seluler.
- Target WCAG 2.2 AA: HTML semantik, hierarki judul, tautan lewati ke konten utama, garis fokus yang terlihat, perangkap fokus pada dialog, dan `aria-live` untuk pembaruan otomatis.
- Status tidak disampaikan lewat warna saja.
- `prefers-reduced-motion` dihormati.
- Ikon Lucide sebagai SVG sebaris, tanpa font ikon.
- Huruf Inter dan Fraunces dihosting sendiri, tanpa permintaan ke pihak ketiga.
- Keadaan memuat, kosong, dan galat pada setiap halaman.
- Dialog konfirmasi untuk aksi yang merusak.

**Keamanan**

- Content Security Policy dengan nonce per permintaan.
- Header `x-content-type-options: nosniff` dan `referrer-policy`.
- HSTS dan pengalihan paksa ke HTTPS pada produksi.
- Validasi unggahan berdasarkan *magic byte*, bukan ekstensi.
- Nama berkas aman, bebas dari upaya *path traversal*.
- Otorisasi diperiksa di server pada setiap aksi yang mengubah data.
- Perlindungan IDOR diuji pada penyuntingan kiriman dan proyek.

**Infrastruktur**

- Abstraksi penyimpanan berkas dengan adapter lokal, siap diganti ke object storage kompatibel S3.
- Pemrosesan gambar lewat NIF `stb_image`: resize, thumbnail, dan optimasi tanpa ImageMagick.
- Skrip seed idempoten dengan enam akun, dua belas kiriman, empat proyek, dan data moderasi.
- Modul `RuangKarya.Release` untuk migrasi pada rilis OTP.
- `Dockerfile` dua tahap dan `docker-compose.yml` untuk lingkungan percobaan.
- Alur kerja GitHub Actions dengan layanan MariaDB.

**Dokumentasi**

- Delapan belas dokumen di `docs/`, seluruhnya dalam Bahasa Indonesia.
- 27 tangkapan layar asli dari aplikasi yang berjalan dengan data contoh.
- Diagram relasi entitas untuk 34 tabel.
- Panduan pengguna dan panduan admin yang dapat dibaca tanpa latar belakang teknis.

**Pengujian**

- 350 uji pada 29 berkas: 144 uji domain, 18 uji controller, 138 uji LiveView, 35 uji autentikasi, dan 15 uji keamanan.
- Tidak ada uji yang di-*skip*.

### Diperbaiki

Perbaikan berikut dilakukan selama pengembangan dan sudah termasuk dalam rilis ini:

- Notifikasi tidak pernah dibuat untuk suka, komentar, dan pengikut baru. Ketiganya kini dikirim lewat PubSub, dengan penekanan aksi terhadap diri sendiri.
- `/projects/new` tidak dapat diakses karena tertangkap oleh rute `/projects/:slug`. Urutan deklarasi rute diperbaiki dengan memisahkan sesi formulir sebelum sesi publik.
- Halaman detail laporan mengalami *crash* setelah tindakan moderasi karena asosiasi belum dimuat ulang.
- Tampilan pesan mengalami `BadBooleanError` karena operator `and` dipakai pada nilai teks.
- Penyuntingan proyek mengalami `CastError` karena `slug` dikirim ke fungsi yang mengharapkan `id`.
- Formulir dengan `phx-change` tidak memiliki atribut `id`, memicu peringatan pemulihan formulir LiveView.
- Penghitung suka tidak konsisten pada MySQL/MariaDB karena `INSERT IGNORE` mengembalikan jumlah baris berbeda dari PostgreSQL.

### Keamanan

- Ditambahkan Content Security Policy dengan nonce per permintaan, menggantikan kebijakan bawaan yang lebih longgar.
- Ditambahkan pembatasan percobaan masuk pada *controller* sesi.
- Validasi unggahan dipindahkan ke modul `Media` dan diubah agar memakai *magic byte*.

### Catatan

- MySQL dan MariaDB tidak mendukung opsi `conflict_target` milik PostgreSQL. Gunakan `on_conflict: :nothing` atau `insert_all`.
- `SECRET_KEY_BASE` harus tetap sepanjang umur penerapan. Mengubahnya membatalkan seluruh sesi yang ada.
- Akun dari `priv/repo/seeds.exs` memakai kata sandi yang diketahui publik dan tidak boleh dipakai di produksi.

[Belum dirilis]: https://github.com/hairift/Ruang-Karya-Media/compare/v1.0.1...HEAD
[1.0.1]: https://github.com/hairift/Ruang-Karya-Media/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/hairift/Ruang-Karya-Media/releases/tag/v1.0.0
