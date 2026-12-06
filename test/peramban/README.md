# Pengujian peramban

ExUnit memverifikasi perilaku di sisi server, tetapi tidak dapat membuktikan
bahwa dua orang yang berbeda benar-benar saling melihat pesan di layar tanpa
memuat ulang halaman. Berkas di direktori ini menutup celah tersebut dengan
menjalankan peramban sungguhan.

Direktori ini terpisah dari `mix test` karena membutuhkan Node.js dan peramban
Chromium, sedangkan rangkaian uji Elixir sengaja tetap ringan agar dapat berjalan
di mesin mana pun tanpa ketergantungan tambahan.

## Persiapan

```bash
# 1. Siapkan basis data contoh dan jalankan server
mix ecto.reset
mix phx.server

# 2. Pasang Playwright (sekali saja)
cd test/peramban
npm install
npx playwright install chromium
```

## Skrip yang tersedia

| Berkas | Yang dibuktikan |
| --- | --- |
| `uji-realtime.mjs` | Pesan, indikator mengetik, suka, simpan, bagikan, lencana notifikasi, preferensi bunyi, dan pengalih tema bekerja tanpa memuat ulang halaman |
| `uji-unggah.mjs` | Foto profil, gambar lampiran pesan, dan dokumen benar-benar terunggah, tersimpan, disajikan, dan termuat di peramban |
| `uji-karya.mjs` | Menerbitkan karya bergambar dan membuat proyek dengan gambar sampul |
| `ambil-tangkapan.mjs` | Memperbarui seluruh tangkapan layar di `docs/screenshots/` |

Jalankan dari akar proyek:

```bash
node test/peramban/uji-realtime.mjs
node test/peramban/uji-unggah.mjs
node test/peramban/uji-karya.mjs
node test/peramban/ambil-tangkapan.mjs
```

## Cara skrip membuktikan sesuatu

Setiap skrip menuliskan `LULUS` atau `GAGAL` per pemeriksaan dan keluar dengan
kode 1 bila ada yang gagal, sehingga dapat dipakai pada integrasi berkelanjutan.

Agar klaim "tanpa memuat ulang" dapat dipercaya, halaman diberi penanda di
`window.__tanpaMuatUlang`. Penanda itu hilang bila peramban memuat ulang
halaman, sehingga pemeriksaan berikutnya langsung gagal bila terjadi navigasi.

Agar klaim "gambar tampil" tidak berhenti pada keberadaan elemen, skrip juga
memeriksa `naturalWidth` setiap gambar. Gambar yang tautannya rusak tetap muncul
di DOM tetapi memiliki `naturalWidth` nol.

## Akun yang dipakai

Skrip memakai akun hasil `mix ecto.reset` dengan kata sandi
`Kata-sandi-panjang-123`:

| Peran | Surel |
| --- | --- |
| Anggota | `nara@ruangkarya.id` |
| Anggota | `bagas@ruangkarya.id` |
| Anggota | `sinta@ruangkarya.id` |
| Administrator | `admin@ruangkarya.id` |

`uji-realtime.mjs` membuat satu karya baru atas nama Bagas setiap kali
dijalankan, karena notifikasi hanya dibuat sekali untuk satu kombinasi pelaku,
sasaran, dan jenis. Tanpa karya baru, pemeriksaan lencana notifikasi akan gagal
karena notifikasi yang sama tidak dikirim dua kali.
