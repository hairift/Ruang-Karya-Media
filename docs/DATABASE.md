# Basis Data

RUANGKARYA memakai MariaDB sebagai satu-satunya basis data, diakses melalui
Ecto dengan adapter MyXQL. Dokumen ini menjelaskan struktur tabel, alasan
normalisasi, indeks yang tersedia, dan aturan penghapusan data.

## Prinsip umum

1. **Seluruh tabel memakai `utf8mb4`.** Diperlukan agar emoji pada reaksi pesan
   dan isi postingan tersimpan tanpa pemotongan.
2. **Kunci primer berupa `bigint` auto increment.** Tidak ada UUID, sehingga
   URL tetap pendek dan indeks tetap padat.
3. **Waktu disimpan sebagai `utc_datetime`.** Konversi ke zona waktu pengguna
   dilakukan di lapisan tampilan.
4. **Gambar tidak disimpan sebagai blob.** Tabel hanya menyimpan jalur relatif
   terhadap akar penyimpanan.
5. **Penghitung disimpan sebagai kolom.** Nilai seperti `likes_count` diperbarui
   di dalam transaksi yang sama dengan penyisipan baris relasi.

## Kelompok tabel

### Akun dan autentikasi

| Tabel | Isi | Indeks penting |
| --- | --- | --- |
| `users` | Akun: surel, kata sandi ter-hash, nama pengguna, nama tampilan, peran, status | unik `email`, unik `username`, `role`, `status` |
| `users_tokens` | Token sesi, konfirmasi surel, reset kata sandi, tautan masuk | `user_id`, unik `(context, token)` |

Kolom `users.status` bernilai `active`, `suspended`, atau `deactivated`.
`users.role` bernilai `member`, `moderator`, atau `admin`.

### Profil dan pengaturan

| Tabel | Isi | Indeks penting |
| --- | --- | --- |
| `profiles` | Satu baris per pengguna: kepala berita, bio, lokasi, situs, ketersediaan, avatar, sampul, status privat | unik `user_id` |
| `user_links` | Tautan sosial dengan urutan tampil | `(user_id, position)` |
| `user_skills` | Keahlian dengan urutan tampil | unik `(user_id, name)`, `name` |
| `user_settings` | Tema, kurangi gerak, tampilkan aktivitas, izin pesan, notifikasi surel | unik `user_id` |
| `notification_preferences` | Preferensi per jenis notifikasi | unik `(user_id, type)` |

Pemisahan `profiles` dari `users` menjaga tabel akun tetap ramping, karena
`users` dibaca pada setiap pemeriksaan sesi sementara profil hanya dibaca pada
halaman profil.

### Relasi sosial

| Tabel | Isi | Indeks penting |
| --- | --- | --- |
| `follows` | Relasi mengikuti | unik `(follower_id, following_id)`, `following_id` |
| `blocks` | Relasi memblokir | unik `(user_id, blocked_id)`, `blocked_id` |
| `mutes` | Relasi membisukan | unik `(user_id, muted_id)`, `muted_id` |

Indeks pada kolom sasaran (`following_id`, `blocked_id`, `muted_id`) diperlukan
untuk menghitung jumlah pengikut dan untuk menyaring umpan.

### Postingan dan interaksi

| Tabel | Isi | Indeks penting |
| --- | --- | --- |
| `posts` | Postingan: jenis, isi, kategori, visibilitas, status, penghitung | `(user_id, published_at)`, `(status, visibility, published_at)`, `(category, published_at)`, `kind`, `pinned` |
| `post_media` | Gambar postingan dengan teks alternatif dan urutan | `(post_id, position)` |
| `comments` | Komentar dan balasan bertingkat | `post_id`, `(parent_id)`, `user_id` |
| `likes` | Suka pada postingan | unik `(user_id, post_id)` |
| `bookmarks` | Simpanan pengguna | unik `(user_id, post_id)` |
| `comment_helpfuls` | Penanda "membantu" pada komentar | unik `(comment_id, user_id)` |
| `hashtags` | Tagar dengan slug unik | unik `slug` |
| `post_hashtags` | Relasi banyak ke banyak postingan dan tagar | unik `(post_id, hashtag_id)` |

Kolom `posts.repost_of_id` merujuk ke postingan lain tanpa foreign key fisik,
karena MySQL membatasi perilaku `ON DELETE` pada tabel yang sama. Penghapusan
postingan induk menangani nilai ini secara eksplisit di context.

Indeks gabungan `(status, visibility, published_at)` adalah indeks utama umpan:
query publik selalu menyaring status dan visibilitas, lalu mengurutkan
berdasarkan waktu terbit.

### Proyek

| Tabel | Isi | Indeks penting |
| --- | --- | --- |
| `projects` | Proyek: judul, slug, ringkasan, status, tautan, teknologi, publik, unggulan | unik `slug`, `(status, is_public)`, `user_id`, `category`, `featured` |
| `project_media` | Galeri proyek | `(project_id, position)` |
| `project_members` | Anggota dengan peran | unik `(project_id, user_id)`, `user_id` |
| `project_milestones` | Tonggak dengan target tanggal | `project_id` |
| `project_updates` | Catatan pembaruan | `project_id` |

Slug dibuat dari judul dan diberi akhiran acak bila sudah dipakai, sehingga URL
proyek tetap dapat dibaca manusia tanpa risiko tabrakan.

### Kolaborasi

| Tabel | Isi | Indeks penting |
| --- | --- | --- |
| `collaboration_opportunities` | Peluang kolaborasi pada sebuah proyek | `(status, inserted_at)`, `project_id`, `user_id` |
| `collaboration_requests` | Lamaran dengan status dan pemutus | unik `(opportunity_id, user_id)`, `status` |

Batasan unik pada `(opportunity_id, user_id)` mencegah satu pengguna melamar
peluang yang sama dua kali.

### Pesan

| Tabel | Isi | Indeks penting |
| --- | --- | --- |
| `conversations` | Percakapan pribadi atau grup | `last_message_at` |
| `conversation_members` | Anggota, waktu baca terakhir, status bisukan | unik `(conversation_id, user_id)`, `user_id` |
| `messages` | Pesan, balasan, penanda terhapus | `(conversation_id, id)`, `user_id` |
| `message_attachments` | Lampiran gambar | `message_id` |
| `message_reactions` | Reaksi emoji | unik `(message_id, user_id, emoji)` |

`conversation_members.last_read_at` menyimpan batas baca, sehingga jumlah pesan
belum dibaca dihitung tanpa tabel tambahan.

### Notifikasi

| Tabel | Isi | Indeks penting |
| --- | --- | --- |
| `notifications` | Notifikasi dengan jenis, sasaran, dan data tambahan | `(user_id, inserted_at)`, `(user_id, read_at)`, unik gabungan lima kolom |

Indeks unik `(user_id, type, actor_id, subject_type, subject_id)` mencegah
notifikasi ganda untuk kejadian yang sama. Nilai `NULL` pada MySQL tidak
dianggap sama, sehingga baris dengan `actor_id` kosong tetap dapat berulang;
karena itu penghapusan akun memakai `nilify_all` dan penyisipan tetap memakai
`on_conflict: :nothing`.

### Moderasi

| Tabel | Isi | Indeks penting |
| --- | --- | --- |
| `reports` | Laporan dengan sasaran polimorfik, alasan, status, catatan resolusi | `(status, inserted_at)`, `(subject_type, subject_id)`, `reporter_id` |
| `moderation_actions` | Tindakan terhadap pengguna: peringatan, skors, larangan | `(target_user_id, inserted_at)` |
| `audit_logs` | Catatan tindakan moderator dan administrator | `inserted_at`, `actor_id`, `(target_type, target_id)` |

Sasaran laporan bersifat polimorfik (`subject_type` dan `subject_id`) karena satu
tabel laporan menampung laporan pengguna, postingan, komentar, dan pesan. Tidak
ada foreign key untuk pasangan kolom ini; keutuhan dijaga di context.

## Normalisasi

Skema berada pada bentuk normal ketiga untuk data yang berubah-ubah, dengan dua
pengecualian yang disengaja:

**Penghitung yang didenormalisasi.** `posts.likes_count`, `comments_count`,
`reposts_count`, `bookmarks_count`, `hashtags.posts_count`, dan
`comments.helpful_count` dapat dihitung ulang dari tabel relasi. Nilainya
disimpan karena umpan menampilkan puluhan baris sekaligus dan agregasi pada
setiap render terlalu mahal. Konsistensi dijaga dengan memperbarui penghitung di
dalam transaksi yang sama.

**Kolom `data` bertipe JSON pada notifikasi.** Isi notifikasi berbeda menurut
jenisnya. Menyimpannya sebagai kolom terpisah akan menghasilkan banyak kolom
kosong. Yang disimpan hanya ringkasan untuk ditampilkan; sumber kebenaran tetap
tabel asal.

## Transaksi

Operasi berikut dibungkus `Repo.transact/1` agar tidak meninggalkan data
setengah jadi:

- membuat postingan beserta media dan tagar,
- memberi suka, menyimpan, dan membagikan ulang beserta pembaruan penghitung,
- membuat komentar beserta pembaruan `comments_count`,
- menerima atau menolak lamaran kolaborasi beserta penambahan anggota proyek,
- mengirim pesan beserta lampiran dan pembaruan `last_message_at`.

Bila salah satu langkah gagal, seluruh perubahan dibatalkan.

## Aturan penghapusan

| Operasi | Perilaku |
| --- | --- |
| Hapus akun | Baris `users` dihapus; profil, postingan, komentar, suka, simpanan, relasi sosial, keanggotaan percakapan, dan notifikasi ikut terhapus melalui `on_delete: :delete_all` |
| Hapus akun (rujukan lunak) | `notifications.actor_id`, `reports.resolved_by_id`, `audit_logs.actor_id`, `moderation_actions.moderator_id`, `conversations.created_by_id` disetel `NULL` melalui `on_delete: :nilify_all` agar jejak audit tidak hilang |
| Hapus postingan | Baris `posts` dihapus; media, komentar, suka, simpanan, dan relasi tagar ikut terhapus |
| Hapus komentar | Baris dihapus; jumlah anak dihitung lebih dahulu untuk menyesuaikan `comments_count` |
| Hapus pesan | Penghapusan lunak: `body` dikosongkan dan `deleted_at` diisi, agar posisi pesan dalam percakapan tetap jelas |
| Hapus proyek | Baris `projects` dihapus; media, anggota, tonggak, catatan, dan peluang kolaborasi ikut terhapus |
| Nonaktifkan akun | Status diubah menjadi `deactivated`; data tetap tersimpan |

Penghapusan akun tidak dapat dibatalkan. Antarmuka meminta pengguna mengetik
nama pengguna untuk mengonfirmasi sebelum tindakan dijalankan.

## Menjalankan migrasi

```bash
mix ecto.migrate                 # menerapkan migrasi yang belum dijalankan
mix ecto.rollback                # membatalkan satu migrasi terakhir
mix ecto.rollback --step 3       # membatalkan tiga migrasi terakhir
mix ecto.reset                   # hapus, buat ulang, migrasi, dan isi data contoh
```

Migrasi berada di `priv/repo/migrations/` dan dijalankan berurutan menurut
cap waktu pada nama berkas.

## Pemeriksaan kesehatan basis data

```sql
-- Tabel terbesar
SELECT table_name, table_rows, ROUND(data_length / 1024 / 1024, 1) AS mb
FROM information_schema.tables
WHERE table_schema = 'ruang_karya'
ORDER BY data_length DESC;

-- Indeks yang tidak terpakai (perlu analisis lebih lanjut)
SELECT * FROM information_schema.statistics
WHERE table_schema = 'ruang_karya' AND index_name <> 'PRIMARY';

-- Postingan tanpa tagar
SELECT COUNT(*) FROM posts p
LEFT JOIN post_hashtags ph ON ph.post_id = p.id
WHERE ph.post_id IS NULL;
```

## Mencadangkan dan memulihkan

```bash
# Cadangan
mariadb-dump --single-transaction --routines ruang_karya > cadangan.sql

# Pemulihan
mariadb ruang_karya < cadangan.sql
```

Gunakan `--single-transaction` agar cadangan konsisten tanpa mengunci tabel.
Berkas unggahan pada `priv/static/uploads` harus dicadangkan terpisah.
