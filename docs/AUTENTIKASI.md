# Autentikasi

Dokumen ini menjelaskan mekanisme autentikasi, masa berlaku token, dan aturan
keamanan yang menyertainya.

## Ringkasan alur

```
Pendaftaran ──► Konfirmasi surel ──► Sesi aktif
                     │
Masuk (sandi) ───────┤
Masuk (tautan) ──────┘

Lupa sandi ──► Surel berisi tautan ──► Formulir sandi baru ──► Semua sesi diputus
```

## Kata sandi

| Aturan | Nilai |
| --- | --- |
| Panjang minimum | 12 karakter |
| Panjang maksimum | 72 byte (batas bcrypt) |
| Penyimpanan | Hash bcrypt dengan salt per pengguna |
| Perbandingan | `Bcrypt.verify_pass/2`, waktu tetap |

Kata sandi asli tidak pernah disimpan, tidak pernah dicatat ke log, dan tidak
pernah dikirim kembali ke peramban. Formulir masuk mengirim permintaan POST
biasa, bukan melalui LiveView, sehingga kata sandi tidak melewati proses
LiveView maupun tersimpan pada status soket.

## Token

Semua token disimpan dalam bentuk hash SHA-256. Nilai asli hanya dikirim ke
pengguna melalui surel atau cookie bertanda tangan, sehingga kebocoran basis
data tidak langsung memberi akses.

| Konteks | Kegunaan | Masa berlaku | Sekali pakai |
| --- | --- | --- | --- |
| `session` | Sesi masuk | 14 hari | Tidak |
| `login` | Tautan masuk melalui surel | 15 menit | Ya |
| `confirm` | Konfirmasi alamat surel | 7 hari | Ya |
| `reset_password` | Pengaturan ulang kata sandi | 7 hari | Ya |
| `change` | Perubahan alamat surel | 7 hari | Ya |

Token sesi dihapus dari basis data saat pengguna keluar, sehingga cookie lama
tidak dapat dipakai kembali meskipun salinannya masih tersimpan.

## Sesi

### Penyimpanan

Token sesi disimpan pada cookie sesi bertanda tangan. Aplikasi tidak memakai
cookie berisi data pengguna; cookie hanya berisi token acak, dan data pengguna
diambil dari basis data pada setiap permintaan.

### Opsi "Tetap masuk di perangkat ini"

Bila dicentang, token juga disimpan pada cookie terpisah bernama
`_ruang_karya_web_user_remember_me` dengan masa berlaku 14 hari. Tanpa opsi ini,
sesi berakhir saat peramban ditutup.

### Pemutusan sesi

| Kejadian | Akibat |
| --- | --- |
| Keluar | Token sesi dihapus dari basis data |
| Ubah kata sandi | Seluruh token sesi lain dihapus |
| Reset kata sandi | Seluruh token sesi lain dihapus |
| Akun diskors atau dilarang | Sesi dihentikan pada pemeriksaan berikutnya |
| Akun dihapus | Seluruh token terhapus melalui `on_delete: :delete_all` |

## Konfirmasi surel

Setelah pendaftaran, pengguna menerima surel berisi tautan
`/users/log-in/:token`. Membuka tautan tersebut:

1. Memeriksa token dengan konteks `confirm`.
2. Menandai `confirmed_at` bila belum diisi.
3. Menghapus token agar tidak dapat dipakai ulang.
4. Memasukkan pengguna ke sesi baru.

Bila akun sudah dikonfirmasi, tautan yang sama hanya menampilkan pesan bahwa
akun sudah aktif, tanpa mengubah apa pun.

Pengguna yang belum mengonfirmasi surel tetap dapat masuk, tetapi diarahkan ke
halaman pengaturan dengan pemberitahuan untuk memeriksa surel.

## Masuk melalui tautan surel

1. Pengguna memasukkan surel pada formulir "Masuk dengan tautan email".
2. Sistem membuat token konteks `login` berlaku 15 menit dan mengirimkannya.
3. Membuka tautan memvalidasi token, mengonfirmasi surel bila belum, lalu
   membuat sesi.

Masa berlaku dibuat singkat karena siapa pun yang memiliki akses ke kotak surat
tersebut dapat mengambil alih akun.

Permintaan tautan tidak membocorkan apakah surel terdaftar: pesan yang
ditampilkan selalu sama.

## Lupa dan reset kata sandi

1. Pengguna meminta tautan pada `/users/reset-password`.
2. Permintaan dibatasi tiga kali per lima belas menit per alamat IP.
3. Tautan berlaku tujuh hari dan hanya dapat dipakai sekali.
4. Setelah kata sandi baru disimpan, seluruh token sesi lain dihapus dan
   pengguna dimasukkan ke sesi baru.

Pesan yang ditampilkan setelah meminta tautan selalu sama, terlepas dari apakah
surel terdaftar.

## Mode sudo

Perubahan sensitif memerlukan sesi yang masih "baru". `Accounts.sudo_mode?/2`
memeriksa waktu autentikasi terakhir; bawaan adalah dua puluh menit.

| Tindakan | Memerlukan sudo |
| --- | --- |
| Ubah alamat surel | Ya |
| Ubah kata sandi | Ya |
| Ubah nama pengguna | Tidak |
| Ubah nama tampilan | Tidak |
| Hapus akun | Ya |

Bila sesi sudah lama, pengguna diarahkan ke halaman masuk dengan pesan agar
memverifikasi ulang. Setelah masuk kembali, tindakan dapat diulang.

## Pembatasan percobaan

| Tindakan | Batas | Jendela | Kunci |
| --- | --- | --- | --- |
| Masuk dengan kata sandi | 5 percobaan gagal | 5 menit | Alamat IP + surel |
| Permintaan reset sandi | 3 permintaan | 15 menit | Alamat IP |

Masuk yang berhasil menghapus hitungan untuk kunci tersebut, sehingga pengguna
yang salah mengetik beberapa kali tidak terkena batas pada sesi berikutnya.

Pembatas laju disimpan pada tabel ETS dan berlaku per node. Pada penerapan
beberapa node, modul `RuangKarya.RateLimiter` perlu diganti dengan penyimpanan
bersama.

## Peran dan status akun

### Peran

| Peran | Kemampuan |
| --- | --- |
| `member` | Seluruh fitur pengguna biasa |
| `moderator` | Semua di atas, ditambah panel moderasi |
| `admin` | Semua di atas, ditambah mengubah peran pengguna |

Peran diperiksa di server melalui `on_mount :require_moderator` pada setiap
permintaan ke `/admin`. Menyembunyikan menu bukan perlindungan; permintaan
langsung ke alamat panel tetap ditolak.

### Status

| Status | Arti |
| --- | --- |
| `active` | Akun berjalan normal |
| `suspended` | Tidak dapat masuk sampai `suspended_until` lewat |
| `deactivated` | Dinonaktifkan pemiliknya; profil disembunyikan |

## Alur masuk secara teknis

```
Peramban            LiveView            Controller           Basis data
   │                   │                    │                    │
   ├─ isi formulir ───►│                    │                    │
   │                   ├─ submit_password ──►│                    │
   │                   │                    ├─ cek pembatas laju  │
   │                   │                    ├─ ambil pengguna ───►│
   │                   │                    ├─ verifikasi bcrypt  │
   │                   │                    ├─ buat token sesi ──►│
   │◄──────────────────┴────────────────────┤ set cookie sesi     │
   │  pengalihan ke /feed                   │                    │
```

Formulir masuk berada di dalam LiveView, tetapi pengiriman akhirnya dilakukan
sebagai POST biasa. Dengan begitu kata sandi tidak pernah berada pada status
soket LiveView dan tetap dapat diverifikasi oleh controller yang juga menangani
pembatasan laju.

## Berkas terkait

| Berkas | Isi |
| --- | --- |
| `lib/ruang_karya/accounts.ex` | Seluruh operasi akun dan sesi |
| `lib/ruang_karya/accounts/user.ex` | Changeset pengguna dan aturan kata sandi |
| `lib/ruang_karya/accounts/user_token.ex` | Pembuatan dan verifikasi token |
| `lib/ruang_karya/accounts/user_notifier.ex` | Surel konfirmasi dan reset |
| `lib/ruang_karya_web/user_auth.ex` | Plug dan `on_mount` autentikasi |
| `lib/ruang_karya_web/controllers/user_session_controller.ex` | Masuk, keluar, ubah sandi |
| `lib/ruang_karya_web/live/user_live/` | Halaman pendaftaran, masuk, konfirmasi, reset |
