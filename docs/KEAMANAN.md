# Keamanan

Dokumen ini menjelaskan lapis perlindungan yang diterapkan, alasan di baliknya,
dan hal-hal yang belum ditangani. Tujuannya agar pembaca dapat menilai sendiri
tingkat keamanan aplikasi, bukan sekadar menerima klaim.

## Ringkasan lapis perlindungan

| Lapis | Perlindungan |
| --- | --- |
| Kata sandi | Hash bcrypt, minimal 12 karakter, batas 72 byte |
| Sesi | Token acak di basis data, cookie bertanda tangan, pemutusan saat sandi berubah |
| Token | Hash SHA-256, masa berlaku terbatas, sekali pakai untuk konfirmasi dan reset |
| Pembatasan laju | Masuk dan reset sandi dibatasi per alamat IP |
| Otorisasi | Diperiksa di server pada setiap aksi, bukan hanya menyembunyikan tombol |
| Masukan | Changeset Ecto, validasi panjang dan format, escaping bawaan HEEx |
| Basis data | Query berparameter melalui Ecto, tidak ada SQL yang dirangkai dari masukan |
| Berkas | Deteksi jenis dari magic bytes, nama acak, penyandian ulang |
| Header | CSP dengan nonce, nosniff, referrer policy |
| Akun | Pesan seragam untuk mencegah enumerasi |

## Kata sandi

Kata sandi di-hash dengan bcrypt melalui `bcrypt_elixir`. Setiap hash memakai
salt sendiri, dan perbandingan memakai fungsi waktu tetap untuk menghindari
kebocoran informasi melalui waktu respons.

| Aturan | Nilai |
| --- | --- |
| Panjang minimum | 12 karakter |
| Panjang maksimum | 72 byte (batas algoritma) |
| Algoritma | bcrypt |
| Kolom | `users.hashed_password` |

Kata sandi tidak pernah dicatat ke log, tidak pernah dikirim kembali ke
peramban, dan tidak pernah berada pada status soket LiveView karena formulir
masuk mengirim POST biasa.

## Sesi dan token

- Token sesi dibuat dari 32 byte acak, disimpan dalam bentuk hash SHA-256.
- Cookie sesi ditandatangani dengan `SECRET_KEY_BASE`.
- Masa berlaku sesi 14 hari; tautan masuk melalui surel 15 menit.
- Keluar menghapus token dari basis data, bukan hanya cookie di peramban.
- Mengubah atau mengatur ulang kata sandi memutus seluruh sesi lain.

## Pencegahan enumerasi akun

Tiga tempat menerapkan pesan seragam:

| Tindakan | Pesan |
| --- | --- |
| Masuk dengan surel tidak terdaftar | "Email atau kata sandi tidak cocok." |
| Masuk dengan kata sandi salah | "Email atau kata sandi tidak cocok." |
| Meminta tautan reset | Pesan yang sama, terlepas dari status surel |

Tanpa langkah ini, penyerang dapat memakai formulir masuk untuk memeriksa apakah
sebuah alamat surel terdaftar.

## Pembatasan laju

| Tindakan | Batas | Jendela | Kunci |
| --- | --- | --- | --- |
| Masuk dengan kata sandi | 5 | 5 menit | IP + surel |
| Permintaan reset sandi | 3 | 15 menit | IP |

Masuk yang berhasil menghapus hitungan untuk kunci tersebut.

Pembatas disimpan di ETS dan berlaku per node. Ini batasan yang disadari: pada
penerapan beberapa node, penyerang dapat mencoba lima kali per node. Untuk
produksi multi-node, ganti `RuangKarya.RateLimiter` dengan penyimpanan bersama.

## Otorisasi

Prinsip yang dipegang: **setiap aksi diperiksa di server, dan pemeriksaan tidak
bergantung pada apa yang ditampilkan antarmuka.**

Contoh nyata:

| Aksi | Pemeriksaan |
| --- | --- |
| Menyunting postingan | `Posts.can_manage?/2` memeriksa pemilik atau moderator |
| Menghapus komentar | Pemilik komentar atau moderator |
| Menyunting proyek | `Projects.can_manage?/2` memeriksa pemilik atau anggota pengelola |
| Menerima lamaran | `Collaborations.can_manage?/2` memeriksa pemilik peluang |
| Membuka percakapan | `Messaging.get_conversation/2` mengembalikan `nil` bila bukan anggota |
| Membuka panel moderasi | `on_mount :require_moderator` memeriksa peran |
| Mengubah peran | Hanya administrator, diperiksa di server |

Aplikasi menyertakan pengujian yang mengirim event LiveView secara langsung
tanpa melalui tombol, untuk memastikan penolakan terjadi di server. Contoh ada
di `test/ruang_karya_web/keamanan_test.exs`.

## Pencegahan IDOR

Setiap pengambilan data berdasarkan id memeriksa hak akses, bukan hanya
keberadaan baris.

- Postingan privat mengembalikan `nil` bagi pengunjung yang tidak berhak.
- Proyek privat hanya dapat dibuka pemilik dan anggotanya.
- Percakapan mengembalikan `nil` bila pengguna bukan anggota, sehingga keberadaan
  percakapan orang lain tidak terbocorkan.
- Lampiran pesan hanya dapat diakses melalui pesan yang boleh dilihat.

## XSS

HEEx meng-escape seluruh nilai yang disisipkan ke template secara bawaan. Tidak
ada pemakaian `Phoenix.HTML.raw/1` pada masukan pengguna.

Isi postingan mendukung penanda teks terbatas (tagar, penyebutan, tautan) yang
diurai menjadi elemen HTML oleh komponen `teks_kaya`, bukan dengan menyisipkan
HTML mentah.

Pengujian memverifikasi bahwa `<script>` pada isi postingan dan nama tampilan
dirender sebagai teks, bukan sebagai elemen aktif.

## SQL Injection

Seluruh query memakai Ecto dengan parameter terikat. Tidak ada query yang
dirangkai dari potongan string masukan. Pencarian memakai `like` dengan nilai
yang di-escape oleh adapter.

## CSRF

`protect_from_forgery` aktif pada pipeline `:browser`. Formulir menyertakan token
CSRF melalui `get_csrf_token/0`. Permintaan LiveView membawa token pada parameter
koneksi.

## Header keamanan

`RuangKaryaWeb.Plugs.Keamanan` menambahkan header berikut pada setiap respons:

```
content-security-policy: default-src 'self';
  script-src 'self' 'nonce-<acak>';
  style-src 'self' 'unsafe-inline';
  img-src 'self' data: blob:;
  media-src 'self';
  font-src 'self';
  connect-src 'self' ws: wss:;
  object-src 'none';
  base-uri 'self';
  form-action 'self';
  frame-ancestors 'none'
```

Nonce dibuat baru untuk setiap permintaan dan dipakai pada satu skrip sebaris
yang menerapkan tema sebelum halaman digambar. `style-src` masih mengizinkan
`'unsafe-inline'` karena LiveView memakai atribut `style` untuk penyesuaian
kecil, dan atribut tersebut tidak dapat diberi nonce.

Selain itu, `put_secure_browser_headers` menambahkan `x-content-type-options:
nosniff` dan `referrer-policy`.

## Unggahan berkas

- Jenis ditentukan dari magic bytes, bukan dari nama berkas atau `content_type`.
- Nama berkas dibuat ulang dari nilai acak; nama asli tidak dipakai sebagai
  jalur.
- Jalur di luar akar penyimpanan ditolak saat membaca dan menghapus.
- Gambar didekode dan disandikan ulang, membuang metadata dan data tersembunyi.
- SVG ditolak karena dapat memuat skrip.
- Ukuran dibatasi 8 MB sebelum didekode.

## Pesan kesalahan

Kesalahan yang ditampilkan ke pengguna bersifat umum dan tidak memuat detail
internal:

| Kejadian | Pesan |
| --- | --- |
| Postingan tidak ditemukan | "Postingan tidak ditemukan." |
| Postingan tidak boleh dilihat | "Anda tidak memiliki akses ke postingan ini." |
| Percakapan bukan milik pengguna | "Percakapan tidak ditemukan atau Anda bukan anggotanya." |
| Gagal menyimpan putusan | "Putusan gagal disimpan. Periksa kembali isian." |

Detail teknis hanya masuk ke log server.

## Pengelolaan rahasia

- Rahasia dibaca dari variabel lingkungan melalui `config/runtime.exs`.
- `.env` tercantum pada `.gitignore`; hanya `.env.example` yang masuk repositori.
- `SECRET_KEY_BASE` dan `DATABASE_URL` wajib ada pada produksi; aplikasi berhenti
  dengan pesan jelas bila kosong.
- Tidak ada kredensial yang ditulis di kode, dokumentasi, atau data contoh.

## Akun, peran, dan tindakan

| Kejadian | Akibat |
| --- | --- |
| Skors | `users.status = "suspended"`, `suspended_until` diisi |
| Larangan | Status diubah dan sesi dihentikan |
| Peringatan | Tercatat tanpa mengubah akses |
| Ubah peran | Hanya administrator; dicatat pada audit |

Setiap tindakan moderasi tercatat pada `moderation_actions` dan `audit_logs`
beserta pelaku, waktu, dan alasan.

## Yang belum ditangani

Bagian ini penting agar pembaca tidak melebihkan penilaian.

1. **Verifikasi dua langkah belum ada.** Hanya kata sandi dan tautan surel.
2. **Pembatas laju per node.** Tidak dibagi antar node.
3. **Tidak ada pemindaian antivirus.** Berkas diperiksa sebagai gambar, bukan
   dipindai malware.
4. **Tidak ada rotasi rahasia otomatis.** `SECRET_KEY_BASE` harus diganti manual,
   dan penggantian memutus seluruh sesi.
5. **Tidak ada pembatasan laju pada pembuatan konten.** Pengguna terautentikasi
   dapat membuat postingan sesering yang diizinkan server.
6. **Tidak ada log audit untuk tindakan pengguna biasa.** Audit hanya mencakup
   tindakan moderator dan administrator.
7. **Kebijakan kata sandi belum memeriksa kata sandi yang umum dipakai.**
   Hanya panjang minimum yang diperiksa.
8. **Tidak ada perlindungan terhadap serangan penolakan layanan terdistribusi.**
   Perlu lapisan di depan aplikasi.

## Melaporkan kerentanan

Jangan membuka issue publik untuk masalah keamanan. Ikuti prosedur pada
[SECURITY.md](../SECURITY.md).

## Berkas terkait

| Berkas | Isi |
| --- | --- |
| `lib/ruang_karya_web/plugs/keamanan.ex` | Nonce dan CSP |
| `lib/ruang_karya_web/user_auth.ex` | Plug dan `on_mount` autentikasi |
| `lib/ruang_karya/rate_limiter.ex` | Pembatas laju |
| `lib/ruang_karya/media.ex` | Validasi unggahan |
| `lib/ruang_karya/storage/local.ex` | Pemeriksaan jalur berkas |
| `test/ruang_karya_web/keamanan_test.exs` | Pengujian lapis keamanan |
