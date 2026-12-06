# Entity Relationship Diagram

Diagram di bawah menggambarkan 34 tabel yang menyusun RUANGKARYA beserta
relasinya. Diagram menggunakan sintaks Mermaid sehingga dapat dirender langsung
oleh GitHub dan sebagian besar editor Markdown.

## Diagram utama

```mermaid
erDiagram
    users ||--|| profiles : "memiliki"
    users ||--|| user_settings : "memiliki"
    users ||--o{ user_links : "memiliki"
    users ||--o{ user_skills : "memiliki"
    users ||--o{ users_tokens : "memiliki"
    users ||--o{ notification_preferences : "memiliki"

    users ||--o{ posts : "menulis"
    users ||--o{ comments : "menulis"
    users ||--o{ likes : "memberi"
    users ||--o{ bookmarks : "menyimpan"
    users ||--o{ comment_helpfuls : "menandai"

    posts ||--o{ post_media : "memuat"
    posts ||--o{ comments : "memiliki"
    posts ||--o{ likes : "menerima"
    posts ||--o{ bookmarks : "disimpan"
    posts ||--o{ post_hashtags : "bertagar"
    posts }o--o| posts : "bagikan ulang"
    comments ||--o{ comments : "membalas"
    comments ||--o{ comment_helpfuls : "ditandai"
    hashtags ||--o{ post_hashtags : "dipakai"

    users ||--o{ follows : "mengikuti"
    users ||--o{ blocks : "memblokir"
    users ||--o{ mutes : "membisukan"

    users ||--o{ projects : "memiliki"
    projects ||--o{ project_media : "memuat"
    projects ||--o{ project_members : "beranggotakan"
    projects ||--o{ project_milestones : "memiliki"
    projects ||--o{ project_updates : "memiliki"
    projects ||--o{ collaboration_opportunities : "membuka"

    collaboration_opportunities ||--o{ collaboration_requests : "menerima"
    users ||--o{ collaboration_requests : "melamar"

    conversations ||--o{ conversation_members : "beranggotakan"
    conversations ||--o{ messages : "memuat"
    messages ||--o{ message_attachments : "melampirkan"
    messages ||--o{ message_reactions : "menerima"
    messages }o--o| messages : "membalas"

    users ||--o{ notifications : "menerima"
    users ||--o{ reports : "melaporkan"
    users ||--o{ moderation_actions : "terkena"
    users ||--o{ audit_logs : "mencatat"
```

## Relasi kunci

### Akun ke profil

`users` ke `profiles` adalah satu ke satu. Setiap pengguna memiliki tepat satu
profil, dibuat otomatis saat pertama kali dibutuhkan. Pemisahan ini menjaga
tabel `users` tetap kecil karena dibaca pada setiap pemeriksaan sesi.

### Postingan ke postingan

`posts.repost_of_id` merujuk ke postingan lain pada tabel yang sama. Kolom ini
tidak memakai foreign key fisik karena MySQL membatasi perilaku `ON DELETE` pada
tabel yang merujuk dirinya sendiri. Context `Posts` menangani pemutusan rujukan
secara eksplisit.

### Komentar bertingkat

`comments.parent_id` juga merujuk ke tabel yang sama. Kedalaman dibatasi tiga
tingkat dan diperiksa di context sebelum penyisipan, bukan hanya di antarmuka.

### Laporan polimorfik

`reports` menampung laporan untuk empat jenis sasaran:

| `subject_type` | `subject_id` merujuk ke |
| --- | --- |
| `user` | `users.id` |
| `post` | `posts.id` |
| `comment` | `comments.id` |
| `message` | `messages.id` |

Tidak ada foreign key untuk pasangan kolom ini. Keutuhan dijaga di context
`Moderation`, dan panel moderasi menampilkan pratinjau sasaran beserta tautan ke
halaman aslinya.

### Percakapan

`conversations` menyimpan percakapan pribadi maupun grup dalam satu tabel,
dibedakan oleh `is_group`. Untuk percakapan pribadi, `title` kosong dan nama
lawan bicara diambil dari `conversation_members`. Untuk grup, `title` diisi dan
dapat diubah anggotanya.

`conversation_members.last_read_at` menjadi dasar penghitungan pesan belum
dibaca tanpa tabel tambahan.

## Kardinalitas penting

| Relasi | Kardinalitas | Catatan |
| --- | --- | --- |
| `users` – `profiles` | 1 : 1 | Dibuat otomatis |
| `users` – `user_settings` | 1 : 1 | Dibuat otomatis |
| `users` – `posts` | 1 : N | Postingan hilang bila akun dihapus |
| `posts` – `likes` | 1 : N | Unik per pasangan pengguna dan postingan |
| `posts` – `comments` | 1 : N | Balasan bertingkat maksimal tiga |
| `projects` – `project_members` | 1 : N | Pemilik juga tercatat sebagai anggota |
| `collaboration_opportunities` – `collaboration_requests` | 1 : N | Satu lamaran per pengguna per peluang |
| `conversations` – `messages` | 1 : N | Urut berdasarkan id |
| `messages` – `message_reactions` | 1 : N | Unik per pengguna dan emoji |
| `users` – `notifications` | 1 : N | Unik per jenis, pelaku, dan sasaran |

## Aliran data utama

**Membuat postingan**

```
users ──► posts ──► post_media
                └─► post_hashtags ──► hashtags
```

**Memberi suka**

```
users ──► likes ◄── posts
                └─► posts.likes_count (diperbarui dalam transaksi)
```

**Melamar kolaborasi**

```
users ──► collaboration_requests ◄── collaboration_opportunities ◄── projects
                                    │
                                    └─► project_members (saat diterima)
```

**Mengirim pesan**

```
users ──► messages ◄── conversations
              ├─► message_attachments
              ├─► message_reactions
              └─► conversations.last_message_at (diperbarui)
```

## Indeks pendukung

Indeks berikut dibuat untuk pola akses yang benar-benar dipakai aplikasi:

| Tabel | Indeks | Melayani query |
| --- | --- | --- |
| `posts` | `(status, visibility, published_at)` | Umpan publik |
| `posts` | `(user_id, published_at)` | Postingan per profil |
| `posts` | `(category, published_at)` | Penyaringan kategori |
| `follows` | `(follower_id, following_id)` unik | Pemeriksaan relasi |
| `follows` | `following_id` | Jumlah pengikut |
| `messages` | `(conversation_id, id)` | Memuat percakapan |
| `notifications` | `(user_id, read_at)` | Jumlah belum dibaca |
| `notifications` | lima kolom unik | Pencegahan duplikat |
| `reports` | `(status, inserted_at)` | Antrean moderasi |
| `audit_logs` | `(target_type, target_id)` | Riwayat satu sasaran |

## Catatan implementasi MariaDB

**Tidak ada `conflict_target`.** MySQL tidak mendukung klausa ini pada
`insert`/`insert_all`. Seluruh penyisipan idempoten memakai
`on_conflict: :nothing`, yang diterjemahkan menjadi `INSERT IGNORE`.

**`INSERT IGNORE` tidak dapat dipakai menghitung.** Jumlah baris yang
dilaporkan sama untuk baris baru dan baris yang dilewati. Karena itu, setiap
tempat yang menaikkan penghitung memeriksa keberadaan baris terlebih dahulu di
dalam transaksi yang sama.

**`NULL` tidak dianggap sama pada indeks unik.** Indeks unik notifikasi
menyertakan `actor_id` yang boleh kosong. Baris dengan `actor_id` kosong tidak
saling bertabrakan, sehingga pencegahan duplikat untuk kasus tersebut mengandalkan
pemeriksaan di context.
