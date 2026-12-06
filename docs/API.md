# API dan antarmuka

Dokumen ini merinci seluruh titik masuk yang dapat diakses dari luar: rute HTTP,
berkas statis, koneksi realtime, topik PubSub, peristiwa LiveView, dan batas
unggahan.

## Tidak ada API JSON publik

RUANGKARYA tidak menyediakan API JSON atau REST. Ini keputusan yang disengaja,
bukan kekurangan yang belum dikerjakan.

Seluruh antarmuka adalah halaman Phoenix LiveView. Data berpindah lewat koneksi
WebSocket yang sudah terautentikasi dengan cookie sesi, dan setiap perubahan
status dikirim sebagai diff HTML, bukan sebagai JSON yang dirakit di peramban.
Konsekuensinya:

- tidak ada token API yang bisa bocor,
- tidak ada lapisan otorisasi kedua yang harus dijaga sinkron dengan yang pertama,
- tidak ada masalah CORS karena tidak ada permintaan lintas asal.

Bila Anda membutuhkan integrasi mesin-ke-mesin, tempat yang tepat adalah lapisan
context (`lib/ruang_karya/`), bukan lapisan web. Context adalah API internal
aplikasi ini, dan seluruh aturan bisnis ada di sana.

## Rute HTTP

Seluruh rute didefinisikan di `lib/ruang_karya_web/router.ex`. Kolom **Akses**
menjelaskan siapa yang boleh membuka.

### Halaman publik

| Metode | Jalur | Modul | Akses |
| --- | --- | --- | --- |
| GET | `/` | `PageController.home` | semua |
| GET | `/about` | `PageController.about` | semua |
| GET | `/explore` | `ExploreLive.Index` | semua |
| GET | `/search` | `SearchLive.Index` | semua |
| GET | `/projects` | `ProjectLive.Index` | semua |
| GET | `/projects/:slug` | `ProjectLive.Show` | semua |
| GET | `/collaborations` | `CollaborationLive.Index` | semua |
| GET | `/collaborations/:id` | `CollaborationLive.Show` | semua |
| GET | `/feedback` | `FeedbackLive.Index` | semua |
| GET | `/tags/:tag` | `FeedLive.Index.tag` | semua |
| GET | `/posts/:id` | `PostLive.Show` | semua |
| GET | `/u/:username` | `ProfileLive.Show` | semua |
| GET | `/u/:username/followers` | `ProfileLive.Followers` | semua |
| GET | `/u/:username/following` | `ProfileLive.Following` | semua |

Halaman publik tetap menyesuaikan diri bila pengunjung sudah masuk: bilah samping
muncul, tombol interaksi aktif, dan formulir komentar tersedia. Untuk tamu,
tampil ajakan masuk, bukan tombol yang gagal saat ditekan.

### Autentikasi

| Metode | Jalur | Modul | Akses |
| --- | --- | --- | --- |
| GET | `/users/register` | `UserLive.Registration` | tamu |
| GET | `/users/log-in` | `UserLive.Login` | tamu |
| POST | `/users/log-in` | `UserSessionController.create` | tamu |
| GET | `/users/log-in/:token` | `UserLive.Confirmation` | tamu |
| GET | `/users/reset-password` | `UserLive.ForgotPassword` | tamu |
| GET | `/users/reset-password/:token` | `UserLive.ResetPassword` | tamu |
| POST | `/users/update-password` | `UserSessionController.update_password` | pengguna |
| DELETE | `/users/log-out` | `UserSessionController.delete` | pengguna |
| GET | `/settings/confirm-email/:token` | `SettingsLive.confirm_email` | pengguna |

### Halaman yang memerlukan masuk

| Metode | Jalur | Modul |
| --- | --- | --- |
| GET | `/feed` | `FeedLive.Index` |
| GET | `/bookmarks` | `BookmarkLive.Index` |
| GET | `/notifications` | `NotificationLive.Index` |
| GET | `/messages` | `MessageLive.Index` |
| GET | `/messages/:id` | `MessageLive.Show` |
| GET | `/posts/new` | `PostLive.Form` |
| GET | `/posts/:id/edit` | `PostLive.Form` |
| GET | `/projects/new` | `ProjectLive.Form` |
| GET | `/projects/:slug/edit` | `ProjectLive.Form` |
| GET | `/collaborations/new` | `CollaborationLive.Form` |
| GET | `/collaborations/:id/edit` | `CollaborationLive.Form` |
| GET | `/profile/edit` | `ProfileLive.Edit` |
| GET | `/settings` | `SettingsLive` |

Permintaan tanpa sesi yang sah dijawab dengan `302` ke `/users/log-in`, bukan
halaman kosong dan bukan `403`. Perilaku ini yang membuat pembeda antara tamu dan
anggota dapat diperiksa dari luar.

### Panel moderasi

Seluruh rute di bawah memerlukan peran `admin`. Peran diperiksa di server pada
setiap permintaan, bukan hanya dengan menyembunyikan menu.

| Metode | Jalur | Modul |
| --- | --- | --- |
| GET | `/admin` | `AdminLive.Dashboard` |
| GET | `/admin/reports` | `AdminLive.Reports` |
| GET | `/admin/reports/:id` | `AdminLive.ReportShow` |
| GET | `/admin/users` | `AdminLive.Users` |
| GET | `/admin/users/:username` | `AdminLive.UserShow` |
| GET | `/admin/content` | `AdminLive.Content` |
| GET | `/admin/audit` | `AdminLive.Audit` |

### Alat pengembangan

Hanya tersedia ketika `MIX_ENV=dev`. Rute ini tidak ada pada rilis produksi.

| Metode | Jalur | Kegunaan |
| --- | --- | --- |
| GET | `/dev/dashboard` | Phoenix LiveDashboard |
| GET | `/dev/mailbox` | Kotak surat surel |

## Berkas statis dan unggahan

| Awalan | Sumber | Keterangan |
| --- | --- | --- |
| `/assets` | `priv/static/assets` | CSS dan JavaScript hasil bangun |
| `/fonts` | `priv/static/fonts` | Inter dan Fraunces dalam format WOFF2 |
| `/images` | `priv/static/images` | Logo, ikon, avatar contoh, gambar karya |
| `/uploads` | `priv/static/uploads` | Berkas yang diunggah pengguna |
| `/favicon.ico` | `priv/static` | Ikon peramban |

Direktori yang disajikan dibatasi daftar putih pada `static_paths/0` di
`lib/ruang_karya_web.ex`. Berkas yang ada di cakram tetapi direktorinya tidak
terdaftar akan ditolak `Plug.Static` dengan `400`, bukan disajikan diam-diam.
Ini penting: menambah direktori unggahan baru tanpa mendaftarkannya akan membuat
semua gambar pengguna gagal dimuat.

## Realtime

### Koneksi

| Jalur | Protokol | Keterangan |
| --- | --- | --- |
| `/live/websocket` | WebSocket | Koneksi utama LiveView |
| `/live/longpoll` | HTTP | Cadangan bila WebSocket diblokir |

Tidak ada kanal Phoenix terpisah di luar LiveView. Pesan, notifikasi, dan
kehadiran memakai PubSub di dalam proses BEAM, lalu dikirim ke klien sebagai
pembaruan komponen.

### Topik PubSub

| Topik | Diterbitkan oleh | Didengarkan oleh |
| --- | --- | --- |
| `percakapan:<id>` | `RuangKarya.Messaging` | `MessageLive.Show` |
| `notifikasi:<user_id>` | `RuangKarya.Notifications` | `Shell` (semua halaman), `NotificationLive.Index` |
| `pengguna:<user_id>` | `RuangKaryaWeb.Presence` | pelacak kehadiran |

Nama topik dibentuk oleh fungsi `topik/1` pada masing-masing modul, sehingga
tidak ada string yang dirakit ulang di tempat lain.

### Bentuk pesan

| Pesan | Topik | Isi |
| --- | --- | --- |
| `{:pesan_baru, pesan}` | `percakapan:<id>` | Struct `Message` dengan pengirim, lampiran, dan reaksi yang sudah dimuat |
| `{:pesan_dihapus, id}` | `percakapan:<id>` | `id` pesan yang dihapus lunak |
| `{:reaksi_berubah, id, reaksi}` | `percakapan:<id>` | Daftar reaksi terbaru untuk satu pesan |
| `{:mengetik, user_id, nama}` | `percakapan:<id>` | Indikator sedang menulis |
| `{:berhenti_mengetik, user_id}` | `percakapan:<id>` | Indikator dihapus |
| `{:notifikasi_baru, notifikasi}` | `notifikasi:<user_id>` | Struct `Notification` dengan pelaku yang sudah dimuat |

### Kehadiran

`RuangKaryaWeb.Presence` melacak status daring per pengguna pada topik
`pengguna:<user_id>`. Metadata yang disimpan adalah nama tampilan dan waktu
terakhir terlihat. Indikator daring di daftar percakapan berasal dari sini, bukan
dari polling.

## Peristiwa LiveView

Peristiwa dikirim peramban lewat `phx-click`, `phx-submit`, dan `phx-change`.
Namanya memakai Bahasa Indonesia dan bersifat internal: tidak ada kontrak
stabilitas untuk pemakai luar. Daftar berikut berguna saat membaca kode atau
menulis uji.

| Halaman | Peristiwa |
| --- | --- |
| `FeedLive.Index` | `saring_kategori`, `muat_lagi` |
| `ExploreLive.Index` | `cari` |
| `SearchLive.Index` | `cari` |
| `BookmarkLive.Index` | `muat_lagi` |
| `FeedbackLive.Index` | `saring`, `muat_lagi` |
| `PostLive.Form` | `validate`, `simpan`, `hapus_media`, `cancel-upload` |
| `PostLive.Show` | `kirim_komentar`, `balas`, `batal_balas`, `hapus_komentar`, `tutup_komentar`, `tandai_membantu`, `selesaikan_umpan_balik` |
| `ProjectLive.Form` | `validate`, `simpan`, `hapus_sampul`, `cancel-upload` |
| `ProjectLive.Index` | `saring` |
| `ProjectLive.Show` | `tambah_tonggak`, `selesaikan_tonggak`, `hapus_tonggak`, `tambah_anggota`, `hapus_anggota`, `tulis_catatan`, `hapus_catatan`, `sematkan`, `hapus_proyek`, `buka_dialog`, `tutup_dialog` |
| `CollaborationLive.Form` | `validate`, `simpan` |
| `CollaborationLive.Index` | `saring` |
| `CollaborationLive.Show` | `ajukan`, `terima`, `tolak`, `batalkan`, `tutup_peluang` |
| `MessageLive.Index` | `cari_pengguna`, `mulai_langsung`, `buka_dialog`, `tutup_dialog`, `pilih_anggota`, `buat_grup` |
| `MessageLive.Show` | `kirim`, `mengetik`, `reaksi`, `balas`, `batal_balas`, `hapus`, `batal_lampiran`, `ganti_nama_grup`, `keluar_grup` |
| `NotificationLive.Index` | `tandai_dibaca`, `tandai_semua`, `hapus`, `muat_lagi` |
| `ProfileLive.Show` | `ikuti`, `blokir`, `buka_blokir`, `bisukan`, `kirim_pesan`, `laporkan`, `buka_dialog`, `tutup_dialog` |
| `ProfileLive.Edit` | `validate`, `simpan`, `unggah_gambar`, `hapus_avatar`, `hapus_sampul`, `tambah_tautan`, `hapus_tautan`, `tambah_keahlian`, `hapus_keahlian` |
| `ProfileLive.Followers` | `ikuti` |
| `ProfileLive.Following` | `ikuti` |
| `SettingsLive` | `simpan_nama`, `simpan_username`, `ubah_email`, `simpan_sandi`, `simpan_tampilan`, `pilih_tema`, `nonaktifkan_akun`, `ubah_konfirmasi_hapus`, `hapus_akun` |
| `UserLive.Login` | `submit_password`, `submit_magic` |
| `UserLive.Registration` | `validate`, `save` |
| `UserLive.ForgotPassword` | `save`, `ulangi` |
| `UserLive.ResetPassword` | `validate`, `save` |
| `UserLive.Confirmation` | `submit` |
| `AdminLive.Users`, `Reports`, `Audit` | `saring` |
| `AdminLive.ReportShow` | `tandai_ditinjau`, `selesaikan` |
| `AdminLive.UserShow` | `ubah_peran`, `ambil_tindakan` |
| `AdminLive.Content` | `hapus` |

## Batas unggahan

Nilai berikut berlaku di seluruh aplikasi dan didefinisikan di
`lib/ruang_karya/media.ex`.

| Jenis | Ukuran maksimum | Ekstensi diterima |
| --- | --- | --- |
| Gambar kiriman, avatar, sampul, galeri proyek | 8 MB | `.jpg`, `.jpeg`, `.png`, `.gif` |
| Lampiran pesan | 10 MB | `.jpg`, `.jpeg`, `.png`, `.gif` |

Berkas diperiksa tiga kali: ekstensi dan ukuran di sisi klien lewat
`allow_upload/3`, jenis isi sebenarnya di server, lalu dimensi gambar dibaca
`stb_image` sebelum disimpan. Berkas yang gagal pada salah satu tahap tidak
pernah menyentuh disk.

Setiap gambar wajib memiliki teks alternatif. Formulir menolak penyimpanan bila
kolom itu kosong, karena gambar tanpa teks alternatif tidak dapat dibaca pembaca
layar.

## Kode status yang dipakai

| Kode | Kapan muncul |
| --- | --- |
| `200` | Halaman berhasil dirender |
| `302` | Pengalihan setelah masuk, keluar, atau saat sesi tidak sah |
| `400` | Berkas statis di luar daftar putih, atau parameter tidak valid |
| `403` | Aksi ditolak karena peran tidak mencukupi |
| `404` | Sumber daya tidak ada, atau disembunyikan dari pengguna yang tidak berhak |
| `413` | Unggahan melebihi batas ukuran |
| `429` | Pembatasan laju terlampaui pada masuk atau atur ulang sandi |

Sumber daya milik orang lain dijawab `404`, bukan `403`, agar keberadaannya
tidak dapat ditebak. Pola ini mencegah kebocoran informasi lewat perbedaan kode
status.

## Header keamanan

Setiap respons melewati `RuangKaryaWeb.Plugs.Keamanan`, yang menambahkan:

- `Content-Security-Policy` dengan nonce per permintaan. Tidak ada `unsafe-inline`
  untuk skrip.
- `X-Content-Type-Options: nosniff`
- `Referrer-Policy: same-origin`
- `Permissions-Policy` yang menonaktifkan kamera, mikrofon, dan geolokasi

Rincian dan cara memverifikasinya ada di [KEAMANAN.md](KEAMANAN.md).
