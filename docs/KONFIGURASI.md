# Konfigurasi

Konfigurasi RUANGKARYA dibagi menjadi dua lapisan: berkas di `config/` untuk
nilai yang ditentukan saat kompilasi, dan variabel lingkungan untuk nilai yang
berbeda antar mesin atau bersifat rahasia.

## Berkas konfigurasi

| Berkas | Kapan dibaca | Isi |
| --- | --- | --- |
| `config/config.exs` | Saat kompilasi | Konfigurasi dasar: endpoint, repo, logger, adapter surel |
| `config/dev.exs` | Saat kompilasi, lingkungan pengembangan | Koneksi basis data, kode muat ulang langsung, host |
| `config/test.exs` | Saat kompilasi, lingkungan pengujian | Basis data uji, sandbox, port server uji |
| `config/prod.exs` | Saat kompilasi, lingkungan produksi | Cache aset, logger, penyesuaian endpoint |
| `config/runtime.exs` | Saat aplikasi mulai | Nilai dari variabel lingkungan dan rahasia |

Nilai rahasia tidak pernah ditulis di berkas yang masuk repositori. Pada
`config/runtime.exs`, `DATABASE_URL` dan `SECRET_KEY_BASE` wajib tersedia ketika
`MIX_ENV=prod`; aplikasi berhenti dengan pesan yang jelas bila keduanya kosong.

## Variabel lingkungan

### Basis data

| Variabel | Lingkungan | Bawaan | Keterangan |
| --- | --- | --- | --- |
| `DB_USER` | dev, test | `ruangkarya` | Nama pengguna MariaDB |
| `DB_PASSWORD` | dev, test | `ruangkarya_dev` | Kata sandi MariaDB |
| `DB_HOST` | dev, test | `127.0.0.1` | Nama host |
| `DB_PORT` | dev, test | `3306` | Port |
| `DB_NAME` | dev | `ruangkarya_dev` | Nama basis data |
| `DATABASE_URL` | prod | wajib | URL `ecto://pengguna:sandi@host/basisdata` |
| `POOL_SIZE` | prod | `10` | Jumlah koneksi per pool |
| `ECTO_IPV6` | prod | kosong | Isi `true` untuk koneksi IPv6 |

Nama basis data pengujian selalu `ruang_karya_test`, dengan akhiran
`MIX_TEST_PARTITION` bila variabel tersebut diisi.

### Aplikasi

| Variabel | Lingkungan | Bawaan | Keterangan |
| --- | --- | --- | --- |
| `SECRET_KEY_BASE` | prod | wajib | Kunci penandatangan cookie dan token |
| `PHX_HOST` | prod | `example.com` | Nama host publik untuk URL absolut |
| `PORT` | semua | `4000` | Port HTTP |
| `PHX_SERVER` | prod | kosong | Isi `true` agar rilis melayani HTTP |
| `DNS_CLUSTER_QUERY` | prod | kosong | Kueri DNS untuk pengelompokan node |

Hasilkan `SECRET_KEY_BASE` dengan:

```bash
mix phx.gen.secret
```

Nilai ini harus berbeda untuk setiap lingkungan dan tidak boleh berubah setelah
aplikasi berjalan, karena seluruh cookie sesi akan menjadi tidak valid.

## Pengaturan yang dapat diubah pengguna

Sebagian konfigurasi disimpan di basis data dan dapat diubah dari antarmuka:

| Pengaturan | Lokasi | Nilai |
| --- | --- | --- |
| Tema | `/settings` | `light`, `dark`, `system` |
| Kurangi gerak | `/settings` | aktif atau tidak |
| Tampilkan aktivitas | `/settings` | aktif atau tidak |
| Terima pesan dari | `/settings` | `everyone`, `followers`, `nobody` |
| Notifikasi surel | `/settings` | aktif atau tidak |
| Notifikasi dalam aplikasi | `/settings` | per jenis notifikasi |
| Profil publik atau privat | `/profile/edit` | aktif atau tidak |

Preferensi notifikasi disimpan satu baris per jenis pada tabel
`notification_preferences`, sehingga setiap jenis dapat dimatikan secara
terpisah.

## Batas dan konstanta

Nilai berikut ditentukan di kode dan sengaja tidak dibuat dapat dikonfigurasi,
agar perilaku aplikasi tetap dapat diprediksi.

| Konstanta | Nilai | Lokasi |
| --- | --- | --- |
| Ukuran halaman umpan | 10 | `FeedLive.Index` |
| Ukuran halaman komentar | 20 | `Posts` |
| Kedalaman balasan komentar | 3 | `Posts.Comment.kedalaman_maksimal/0` |
| Ukuran unggahan maksimum | 8 MB | `Media.ukuran_maksimal/0` |
| Lebar gambar maksimum | 1600 px | `Media` |
| Lebar thumbnail | 640 px | `Media` |
| Lebar avatar | 400 px | `Media` |
| Batas percobaan masuk | 5 per 5 menit | `UserSessionController` |
| Batas permintaan reset sandi | 3 per 15 menit | `UserLive.ForgotPassword` |
| Panjang kata sandi minimum | 12 karakter | `Accounts.User` |

## Konfigurasi surel

Pada pengembangan, surel tidak dikirim ke jaringan. Swoosh memakai adapter
`Swoosh.Adapters.Local` dan pesan dapat dibuka di
<http://localhost:4000/dev/mailbox>.

Pada produksi, tentukan adapter di `config/runtime.exs`:

```elixir
config :ruang_karya, RuangKarya.Mailer,
  adapter: Swoosh.Adapters.SMTP,
  relay: System.fetch_env!("SMTP_HOST"),
  port: String.to_integer(System.get_env("SMTP_PORT", "587")),
  username: System.fetch_env!("SMTP_USERNAME"),
  password: System.fetch_env!("SMTP_PASSWORD"),
  tls: :always,
  auth: :always
```

Tanpa konfigurasi ini, tautan konfirmasi dan reset kata sandi tidak akan sampai
ke pengguna, sehingga pendaftaran tidak dapat diselesaikan.

## Konfigurasi penyimpanan

`RuangKarya.Storage` memilih adapter dari konfigurasi aplikasi:

```elixir
config :ruang_karya, RuangKarya.Storage, adapter: RuangKarya.Storage.Local
```

Untuk memakai object storage yang kompatibel S3, buat modul baru yang
mengimplementasikan `RuangKarya.Storage` lalu ubah nilai `adapter`. Tidak ada
kode pemanggil yang perlu diubah. Rincian ada di [STORAGE.md](STORAGE.md).

## Konfigurasi produksi yang disarankan

1. Setel `force_ssl` agar seluruh lalu lintas memakai HTTPS:

   ```elixir
   config :ruang_karya, RuangKaryaWeb.Endpoint,
     force_ssl: [hsts: true, rewrite_on: [:x_forwarded_proto]]
   ```

2. Naikkan `POOL_SIZE` bila aplikasi melayani banyak permintaan bersamaan.
   Pastikan `max_connections` MariaDB mencukupi.
3. Setel `DNS_CLUSTER_QUERY` bila aplikasi berjalan pada lebih dari satu node
   dan ingin memakai fitur pengelompokan otomatis.
4. Arahkan `priv/static/uploads` ke volume yang persisten bila memakai
   penyimpanan lokal. Bila tidak, unggahan akan hilang saat kontainer
   dijalankan ulang.
