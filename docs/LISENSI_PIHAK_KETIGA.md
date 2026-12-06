# Lisensi pihak ketiga

Dokumen ini mencatat lisensi setiap dependensi dan aset yang dipakai RUANGKARYA,
beserta kewajiban yang mengikutinya. Tujuannya agar Anda dapat menilai sendiri
kesesuaiannya sebelum memakai proyek ini, tanpa harus memeriksa satu per satu.

Lisensi kode sumber RUANGKARYA sendiri adalah
[AGPL-3.0](../LICENSE), Copyright (C) 2026 Muhammad Arif Triyana.

## Ringkasan

Seluruh dependensi memakai lisensi permisif. Tidak ada satu pun yang memaksa
lisensi Anda berubah, dan semuanya kompatibel dengan AGPL-3.0.

| Lisensi | Jumlah paket | Kewajiban utama |
| --- | --- | --- |
| Apache-2.0 | 26 | Sertakan pemberitahuan lisensi dan berkas `NOTICE` bila ada |
| MIT | 20 | Sertakan pemberitahuan hak cipta dan teks lisensi |
| BSD-3-Clause | 2 | Sertakan pemberitahuan hak cipta; jangan memakai nama proyek untuk promosi |

Tidak ada dependensi dengan lisensi GPL, LGPL, AGPL, atau lisensi proprietary.

## Dependensi langsung

Diambil dari `mix.exs`. Versi adalah yang terkunci pada `mix.lock`.

| Paket | Versi | Lisensi | Kegunaan |
| --- | --- | --- | --- |
| `phoenix` | 1.8.17 | MIT | Kerangka web, router, endpoint |
| `phoenix_live_view` | 1.2.15 | MIT | Antarmuka interaktif tanpa banyak JavaScript |
| `phoenix_html` | 4.4.0 | MIT | Pembantu tag HTML dan keamanan |
| `phoenix_ecto` | 4.7.0 | MIT | Integrasi Ecto dengan LiveView dan formulir |
| `phoenix_live_dashboard` | 0.8.7 | MIT | Dasbor pengembangan |
| `phoenix_live_reload` | 1.7.0 | MIT | Pemuatan ulang otomatis saat pengembangan |
| `ecto_sql` | 3.15.0 | Apache-2.0 | Lapisan basis data dan migrasi |
| `myxql` | 0.9.0 | Apache-2.0 | Adapter MariaDB untuk Ecto |
| `bandit` | 1.15.0 | MIT | Server HTTP |
| `plug` | 1.20.4 | Apache-2.0 | Pipeline permintaan |
| `swoosh` | 1.31.0 | MIT | Pengiriman surel |
| `req` | 0.7.5 | Apache-2.0 | Klien HTTP |
| `jason` | 1.4.5 | Apache-2.0 | Pengolah JSON |
| `bcrypt_elixir` | 3.3.2 | BSD-3-Clause | Hashing kata sandi |
| `stb_image` | 1.0.1 | Apache-2.0 | Membaca dimensi dan memproses gambar |
| `gettext` | 1.1.0 | Apache-2.0 | Internasionalisasi |
| `dns_cluster` | 0.2.0 | MIT | Pengelompokan simpul pada penerapan terdistribusi |
| `telemetry_metrics` | 1.2.0 | Apache-2.0 | Metrik aplikasi |
| `telemetry_poller` | 1.3.0 | Apache-2.0 | Pengumpul metrik berkala |
| `esbuild` | 0.10.1 | MIT | Pembangun JavaScript |
| `tailwind` | 0.5.2 | MIT | Pembangun CSS |
| `credo` | 1.7.19 | MIT | Analisis statis (hanya pengembangan dan uji) |
| `lazy_html` | 0.1.16 | Apache-2.0 | Pengurai HTML untuk uji |

## Dependensi transitif

Paket berikut tidak dipakai langsung, tetapi ikut terpasang. Daftar ini disusun
dari `mix.lock` dan dari berkas lisensi di dalam setiap paket.

| Lisensi | Paket |
| --- | --- |
| Apache-2.0 | `cc_precompiler`, `color`, `db_connection`, `decimal`, `ecto`, `elixir_make`, `expo`, `file_system`, `fine`, `hpax`, `mime`, `mint`, `nimble_options`, `nimble_pool`, `plug_crypto`, `telemetry` |
| MIT | `bunt`, `finch`, `idna`, `phoenix_pubsub`, `phoenix_template`, `thousand_island`, `websock`, `websock_adapter` |
| BSD-3-Clause | `comeonin` |

`bcrypt_elixir` mencantumkan tiga lisensi sekaligus (BSD-3-Clause, ISC, dan
BSD-4-Clause) karena menyertakan kode dari beberapa sumber. Ketiganya permisif.

## Aset dan sumber daya visual

| Aset | Lisensi | Keterangan |
| --- | --- | --- |
| Logo dan ikon merek RUANGKARYA | AGPL-3.0 | Dibuat untuk proyek ini; berkas sumber ada di `docs/assets/` |
| Ikon antarmuka | ISC | Berbasis [Lucide](https://lucide.dev), disimpan sebagai inline SVG |
| Huruf Inter | SIL Open Font License 1.1 | `priv/static/fonts/inter-latin.woff2` |
| Huruf Fraunces | SIL Open Font License 1.1 | `priv/static/fonts/fraunces-latin.woff2` |
| Gambar contoh di `priv/static/images/karya/` | Milik publikasi asalnya | Dipakai hanya sebagai data contoh, bukan bagian dari antarmuka |
| Tangkapan layar di `docs/screenshots/` | AGPL-3.0 | Dihasilkan dari aplikasi ini sendiri |

Huruf Inter dan Fraunces disertakan sebagai berkas WOFF2 terpisah agar tidak
memerlukan permintaan ke layanan pihak ketiga. Tidak ada pelacak, tidak ada CDN,
dan tidak ada analitik.

## Kewajiban bila Anda menerapkan sendiri

1. **Sertakan pemberitahuan.** Salinan `LICENSE` sudah ada di akar repositori.
   Untuk paket Apache-2.0, berkas `NOTICE` bila tersedia harus ikut disertakan
   pada distribusi biner.
2. **Jangan menghapus atribusi.** Teks lisensi pada `deps/` tidak boleh dihapus
   dari distribusi.
3. **Buka kembali perubahan.** AGPL-3.0 mewajibkan kode modifikasi dibuka bila
   versi yang diubah dijalankan sebagai layanan jaringan. Ini kewajiban proyek
   ini, bukan kewajiban dependensinya.

## Memeriksa ulang daftar ini

Perintah berikut mencetak lisensi setiap dependensi yang terpasang:

```bash
for d in deps/*/; do
  n=$(basename "$d")
  l=$(grep -hoE 'licenses: \[[^]]*\]' "$d/mix.exs" 2>/dev/null | head -1)
  echo "$n ${l:-lihat berkas LICENSE}"
done
```

Bila Anda menambah dependensi baru, periksa lisensinya sebelum menggabungkan
perubahan. Dependensi dengan lisensi GPL-3.0 tidak dapat dipakai di sini karena
tidak kompatibel dengan AGPL-3.0 pada distribusi gabungan.
