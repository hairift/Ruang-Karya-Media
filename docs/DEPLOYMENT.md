# Deployment

Dokumen ini menjelaskan cara membawa RuangKarya ke lingkungan produksi. Tiga jalur didokumentasikan: rilis OTP dengan systemd di belakang Nginx, Docker, dan platform terkelola seperti Fly.io. Semua jalur memakai basis data MariaDB yang sama.

## Prasyarat produksi

| Komponen | Versi minimum | Catatan |
| --- | --- | --- |
| Erlang/OTP | 27 | Harus sama mayor dengan yang dipakai saat kompilasi |
| Elixir | 1.17 | Proyek diuji pada Elixir 1.20.5 / OTP 29 |
| MariaDB | 11.4 | Proyek diuji pada MariaDB 13.0 |
| Node.js | 20 | Hanya untuk membangun aset Tailwind/Esbuild saat *build*, tidak diperlukan saat berjalan |
| Nginx | 1.24 | Alternatif: Caddy, Traefik, atau *load balancer* lain |
| Memori | 1 GB | 2 GB lebih nyaman untuk kompilasi aset |

RuangKarya tidak membutuhkan Redis, tidak membutuhkan penyimpanan objek eksternal (kecuali dipilih), dan tidak membutuhkan layanan pesan pihak ketiga.

## Variabel lingkungan

Seluruh nilai dibaca dari `config/runtime.exs`, sehingga satu artefak rilis dapat dipakai di beberapa lingkungan.

| Variabel | Wajib | Contoh | Keterangan |
| --- | --- | --- | --- |
| `DATABASE_URL` | Ya | `ecto://ruangkarya:rahasia@127.0.0.1/ruangkarya_prod` | Kredensial basis data produksi |
| `SECRET_KEY_BASE` | Ya | keluaran `mix phx.gen.secret` | Minimal 64 bita acak. Ganti bila bocor akan membatalkan semua sesi |
| `PHX_HOST` | Ya | `ruangkarya.id` | Dipakai membangun URL absolut |
| `PORT` | Tidak | `4000` | Port internal aplikasi |
| `PHX_SERVER` | Ya (rilis) | `true` | Tanpa ini, rilis tidak menjalankan endpoint HTTP |
| `POOL_SIZE` | Tidak | `10` | Koneksi per node. Rumus kasar: `(inti CPU * 2) + jumlah disk` |
| `ECTO_IPV6` | Tidak | `false` | Isi `true` bila basis data hanya mendengarkan IPv6 |
| `DNS_CLUSTER_QUERY` | Tidak | `ruangkarya.internal` | Untuk *clustering* otomatis lewat DNS |
| `STORAGE_ADAPTER` | Tidak | `RuangKarya.Storage.Local` | Modul adapter penyimpanan |

Contoh berkas `.env` produksi:

```bash
DATABASE_URL=ecto://ruangkarya:kata-sandi-kuat@127.0.0.1/ruangkarya_prod
SECRET_KEY_BASE=hasil-dari-mix-phx-gen-secret
PHX_HOST=ruangkarya.id
PORT=4000
PHX_SERVER=true
POOL_SIZE=10
```

Berkas `.env` tidak boleh masuk ke repositori. `.gitignore` sudah mengecualikannya.

## Menyiapkan basis data

```sql
CREATE DATABASE ruangkarya_prod
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

CREATE USER 'ruangkarya'@'127.0.0.1'
  IDENTIFIED BY 'kata-sandi-kuat';

GRANT ALL PRIVILEGES ON ruangkarya_prod.*
  TO 'ruangkarya'@'127.0.0.1';

FLUSH PRIVILEGES;
```

`utf8mb4` wajib, bukan pilihan. Tanpa itu, emoji dan aksara di luar Basic Multilingual Plane akan terpotong atau membuat penyisipan gagal.

Setelan MariaDB yang disarankan untuk beban produksi kecil hingga menengah:

```ini
[mysqld]
character-set-server = utf8mb4
collation-server = utf8mb4_unicode_ci
innodb_buffer_pool_size = 1G
innodb_log_file_size = 256M
innodb_flush_log_at_trx_commit = 1
max_connections = 200
```

## Jalur 1 — Rilis OTP dengan systemd

### Membangun rilis

Di mesin *build* (boleh berbeda dari server, asalkan arsitektur dan versi OTP sama):

```bash
export MIX_ENV=prod
export SECRET_KEY_BASE=$(mix phx.gen.secret)

mix deps.get --only prod
mix compile
mix assets.deploy        # tailwind --minify, esbuild --minify, phx.digest
mix release
```

Hasilnya ada di `_build/prod/rel/ruang_karya/`. Salin seluruh direktori tersebut ke server:

```bash
rsync -avz _build/prod/rel/ruang_karya/ deploy@server:/opt/ruangkarya/
```

### Menjalankan migrasi

Migrasi dijalankan sekali per rilis, sebelum aplikasi baru dinyalakan:

```bash
cd /opt/ruangkarya
set -a; source /etc/ruangkarya/env; set +a
bin/ruang_karya eval "RuangKarya.Release.migrate()"
```

Migrasi di RuangKarya bersifat aditif dan idempoten. Migrasi yang menghapus kolom selalu didahului satu rilis yang berhenti menulis ke kolom tersebut, sehingga *rollback* aplikasi tidak mematahkan skema.

### Unit systemd

`/etc/systemd/system/ruangkarya.service`:

```ini
[Unit]
Description=RuangKarya
After=network.target mariadb.service
Wants=mariadb.service

[Service]
Type=simple
User=ruangkarya
Group=ruangkarya
WorkingDirectory=/opt/ruangkarya
EnvironmentFile=/etc/ruangkarya/env
ExecStart=/opt/ruangkarya/bin/ruang_karya start
ExecStop=/opt/ruangkarya/bin/ruang_karya stop
Restart=on-failure
RestartSec=5

# Pengerasan
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=strict
ProtectHome=true
ReadWritePaths=/opt/ruangkarya/priv/static/uploads
LimitNOFILE=65536

[Install]
WantedBy=multi-user.target
```

Aktifkan:

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now ruangkarya
sudo systemctl status ruangkarya
journalctl -u ruangkarya -f
```

Perhatikan `ReadWritePaths`. Karena `ProtectSystem=strict` membuat seluruh sistem berkas hanya-baca, direktori unggahan harus dikecualikan secara eksplisit. Tanpa baris itu, unggahan akan gagal dengan galat izin.

### Nginx sebagai *reverse proxy*

```nginx
upstream ruangkarya {
    server 127.0.0.1:4000;
    keepalive 32;
}

server {
    listen 80;
    server_name ruangkarya.id;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl http2;
    server_name ruangkarya.id;

    ssl_certificate     /etc/letsencrypt/live/ruangkarya.id/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/ruangkarya.id/privkey.pem;
    ssl_protocols TLSv1.2 TLSv1.3;

    client_max_body_size 10m;

    # Berkas unggahan dilayani langsung oleh Nginx
    location /uploads/ {
        alias /opt/ruangkarya/priv/static/uploads/;
        expires 30d;
        add_header Cache-Control "public, immutable";
        add_header X-Content-Type-Options nosniff;
        try_files $uri =404;
    }

    # Aset ber-fingerprint
    location /assets/ {
        alias /opt/ruangkarya/priv/static/assets/;
        expires 1y;
        add_header Cache-Control "public, immutable";
        try_files $uri =404;
    }

    location / {
        proxy_http_version 1.1;
        proxy_set_header Host              $host;
        proxy_set_header X-Real-IP         $remote_addr;
        proxy_set_header X-Forwarded-For   $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;

        # Diperlukan LiveView
        proxy_set_header Upgrade    $http_upgrade;
        proxy_set_header Connection "upgrade";

        proxy_read_timeout 3600s;
        proxy_send_timeout 3600s;

        proxy_pass http://ruangkarya;
    }
}
```

Dua hal yang paling sering dilupakan dan membuat LiveView tidak berfungsi:

1. `proxy_set_header Upgrade` dan `Connection "upgrade"` — tanpa ini, *WebSocket* tidak pernah terbentuk dan setiap interaksi jatuh ke *long-polling* atau gagal total.
2. `proxy_read_timeout` yang panjang — bawaan Nginx 60 detik memutus koneksi *WebSocket* yang menganggur, memaksa klien menyambung ulang terus-menerus.

`X-Forwarded-Proto` juga penting: `force_ssl` di `config/prod.exs` membaca header ini untuk menentukan apakah permintaan sudah HTTPS. Tanpa header tersebut, terjadi pengalihan tak berujung.

### Memperbarui rilis

```bash
# Di mesin build
MIX_ENV=prod mix assets.deploy && mix release

# Di server
sudo systemctl stop ruangkarya
rsync -avz --delete _build/prod/rel/ruang_karya/ deploy@server:/opt/ruangkarya/
bin/ruang_karya eval "RuangKarya.Release.migrate()"
sudo systemctl start ruangkarya
```

Untuk pemutusan layanan tanpa henti, gunakan dua node di belakang Nginx dan perbarui satu per satu.

## Jalur 2 — Docker

`Dockerfile` pada akar repositori membangun rilis dua tahap. Tahap pertama memasang dependensi dan membangun aset; tahap kedua hanya memuat artefak rilis sehingga gambar akhir jauh lebih kecil.

```bash
docker build -t ruangkarya:1.0.0 .

docker run -d --name ruangkarya \
  -p 4000:4000 \
  -e DATABASE_URL="ecto://ruangkarya:rahasia@db/ruangkarya_prod" \
  -e SECRET_KEY_BASE="$(mix phx.gen.secret)" \
  -e PHX_HOST=ruangkarya.id \
  -e PHX_SERVER=true \
  -v ruangkarya_uploads:/app/priv/static/uploads \
  ruangkarya:1.0.0
```

Volume `ruangkarya_uploads` wajib. Tanpa volume, semua berkas unggahan hilang setiap kali kontainer dibuat ulang.

`docker-compose.yml` menyertakan MariaDB, aplikasi, dan Nginx untuk lingkungan percobaan:

```bash
docker compose up -d
docker compose exec app bin/ruang_karya eval "RuangKarya.Release.migrate()"
```

Catatan penting: tag gambar dasar `hexpm/elixir` menyertakan tanggal Debian. Periksa tag yang tersedia di Docker Hub dan sesuaikan `ARG` di `Dockerfile` bila perlu.

## Jalur 3 — Fly.io

```bash
fly launch --no-deploy
fly secrets set SECRET_KEY_BASE=$(mix phx.gen.secret)
fly postgres create          # lewati; RuangKarya memakai MariaDB
fly deploy
```

Karena Fly.io tidak menyediakan MariaDB terkelola, gunakan penyedia MySQL/MariaDB eksternal dan isi `DATABASE_URL`. Untuk *clustering* multi-region, setel `DNS_CLUSTER_QUERY` ke nama aplikasi internal:

```bash
fly secrets set DNS_CLUSTER_QUERY=ruangkarya.internal
```

Tanpa itu, setiap node berjalan terpisah dan pesan realtime hanya sampai ke pengguna yang kebetulan terhubung ke node yang sama.

## Menjalankan migrasi otomatis

Rilis memuat modul `RuangKarya.Release` dengan fungsi `migrate/0`. Untuk menjalankannya otomatis saat kontainer mulai, tambahkan ke perintah mulai:

```bash
bin/ruang_karya eval "RuangKarya.Release.migrate()" && bin/ruang_karya start
```

Hindari menjalankan migrasi otomatis pada lebih dari satu node secara bersamaan. Gunakan satu wadah khusus migrasi, atau kunci berbasis basis data.

## Penyimpanan berkas di produksi

Secara bawaan berkas disimpan di `priv/static/uploads`. Di produksi, direktori ini harus:

1. Berada pada volume persisten, bukan lapisan kontainer.
2. Dapat ditulis oleh pengguna yang menjalankan aplikasi.
3. Dicadangkan bersama basis data.
4. Dilayani langsung oleh Nginx, bukan lewat aplikasi.

Bila ingin memakai penyimpanan objek yang kompatibel S3, buat modul yang mengimplementasikan `RuangKarya.Storage` (`simpan/3`, `hapus/1`, `baca/1`, `url/1`), lalu setel `STORAGE_ADAPTER` ke modul tersebut. Tidak ada kode domain yang perlu diubah. Rincian ada di `docs/STORAGE.md`.

## Kesehatan dan pemantauan

RuangKarya tidak menyediakan endpoint `/health` khusus. Untuk pemeriksaan sederhana, gunakan halaman beranda publik yang selalu mengembalikan 200 tanpa menyentuh basis data:

```bash
curl -fsS https://ruangkarya.id/ > /dev/null && echo "sehat"
```

Untuk pemeriksaan yang menyentuh basis data, jalankan lewat rilis:

```bash
bin/ruang_karya rpc "RuangKarya.Repo.query!(\"SELECT 1\")"
```

Metrik tersedia lewat `Phoenix.LiveDashboard` pada `/dashboard` (hanya untuk pengguna dengan peran admin) dan lewat Telemetry. Untuk produksi, pasang `telemetry_metrics_prometheus` bila ingin menarik metrik ke Prometheus.

Log ditulis ke `stdout` dalam format teks. systemd menangkapnya lewat journald; Docker menangkapnya lewat *driver* log. Jangan menulis log ke berkas di dalam kontainer.

## Pencadangan

Yang harus dicadangkan:

| Objek | Frekuensi | Perintah |
| --- | --- | --- |
| Basis data | Harian | `mysqldump --single-transaction --routines ruangkarya_prod > cadangan.sql` |
| Direktori unggahan | Harian | `rsync -a /opt/ruangkarya/priv/static/uploads/ cadangan-uploads/` |
| Berkas `.env` | Setiap berubah | Simpan di pengelola rahasia, bukan di server |

`--single-transaction` penting agar pencadangan tidak mengunci tabel InnoDB dan tidak menghasilkan data setengah jadi.

Pemulihan:

```bash
mysql ruangkarya_prod < cadangan.sql
rsync -a cadangan-uploads/ /opt/ruangkarya/priv/static/uploads/
```

Uji pemulihan minimal sekali sebelum mengandalkannya. Cadangan yang belum pernah dipulihkan bukan cadangan.

## Daftar periksa sebelum go-live

- [ ] `SECRET_KEY_BASE` dibuat khusus untuk produksi dan tidak dipakai ulang dari lingkungan lain.
- [ ] `DATABASE_URL` memakai kata sandi kuat dan pengguna terbatas, bukan `root`.
- [ ] Basis data memakai `utf8mb4`.
- [ ] `mix assets.deploy` dijalankan; `priv/static/cache_manifest.json` ada di dalam rilis.
- [ ] `PHX_HOST` sesuai domain sebenarnya.
- [ ] Nginx meneruskan `Upgrade`, `Connection`, dan `X-Forwarded-Proto`.
- [ ] Sertifikat TLS terpasang dan diperbarui otomatis.
- [ ] `force_ssl` aktif sehingga HTTP dialihkan ke HTTPS.
- [ ] Direktori unggahan berada pada volume persisten dan dapat ditulis.
- [ ] Migrasi dijalankan sebelum aplikasi baru menerima lalu lintas.
- [ ] Pencadangan berjalan dan pemulihan sudah diuji.
- [ ] Log keluar ke `stdout` dan dapat dibaca.
- [ ] Akun admin produksi dibuat, dan akun contoh dari `seeds.exs` tidak dipakai.
- [ ] `mix test` lulus pada *commit* yang akan dirilis.

## Hal yang tidak boleh dilakukan di produksi

- Menjalankan `mix ecto.reset` — perintah ini menghapus seluruh data.
- Menjalankan `priv/repo/seeds.exs` pada basis data produksi yang sudah berisi data nyata. Skrip ini membuat akun dengan kata sandi yang diketahui publik.
- Menaruh `SECRET_KEY_BASE` di dalam repositori atau di `Dockerfile`.
- Menonaktifkan `force_ssl`.
- Melayani aplikasi tanpa *reverse proxy* yang menangani TLS.
- Menyimpan unggahan di dalam lapisan kontainer tanpa volume.
