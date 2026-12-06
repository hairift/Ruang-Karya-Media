# Panduan developer

Dokumen ini menjelaskan bagaimana kode RUANGKARYA disusun, konvensi yang dipakai,
dan cara menambah fitur tanpa merusak yang sudah ada. Bacalah
[ARSITEKTUR.md](ARSITEKTUR.md) lebih dulu bila Anda belum memahami gambaran
besarnya.

## Peta lapisan

Aplikasi ini hanya punya tiga lapisan, dan arah ketergantungannya selalu satu
arah:

```
lib/ruang_karya_web/        lapisan web    LiveView, controller, komponen, plug
        ↓
lib/ruang_karya/            lapisan domain context, aturan bisnis, otorisasi
        ↓
lib/ruang_karya/*/          lapisan data   skema Ecto, changeset, query
        ↓
                    MariaDB (Ecto + MyXQL)
```

Aturan yang tidak boleh dilanggar: **lapisan web tidak pernah memanggil
`Repo` secara langsung.** Semua akses data melewati context. Bila Anda merasa
butuh query Ecto di dalam LiveView, itu tanda query tersebut seharusnya menjadi
fungsi baru pada context.

Konsekuensinya menyenangkan: aturan otorisasi hanya ada di satu tempat, dan
seluruh context dapat diuji tanpa peramban.

## Konvensi penamaan

| Hal | Aturan | Contoh |
| --- | --- | --- |
| Modul | Bahasa Inggris, mengikuti nama domain | `RuangKarya.Posts` |
| Fungsi context | Bahasa Indonesia, kata kerja lebih dulu | `Posts.list_feed/2`, `Posts.add_media/2` |
| Variabel | Bahasa Indonesia | `pengguna`, `jumlah_notifikasi`, `daftar_tab` |
| Peristiwa LiveView | Bahasa Indonesia | `saring_kategori`, `tandai_semua` |
| Nama berkas dokumen | Huruf kapital | `ARSITEKTUR.md` |
| Komentar | Bahasa Indonesia, menjelaskan **mengapa** | lihat contoh di bawah |

Komentar tidak mengulang apa yang sudah terbaca dari kode. Yang ditulis adalah
alasan:

```elixir
# Lencana notifikasi pada navigasi harus berubah di halaman mana pun,
# bukan hanya di halaman notifikasi. Hook ini berjalan sebelum
# `handle_info/2` milik LiveView sehingga halaman yang punya penanganan
# sendiri (misalnya daftar notifikasi) tetap mendapat pesannya.
```

## Pola LiveView yang dipakai

### Keadaan halaman disimpan pada query string

Tab, penyaring, dan nomor halaman disimpan di URL, bukan di `assigns` saja:

```elixir
def handle_params(params, _uri, socket) do
  tab = tab_valid(params["tab"])
  kategori = kategori_valid(params["kategori"])
  halaman = halaman_valid(params["halaman"])
  ...
end
```

Dengan begitu tautan dapat dibagikan, tombol kembali peramban bekerja, dan
memuat ulang halaman tidak menghilangkan konteks. Setiap nilai divalidasi lewat
fungsi `*_valid/1` yang mengembalikan nilai bawaan bila masukan tidak dikenal —
parameter dari luar tidak pernah dipercaya.

### Kerangka aplikasi lewat satu `on_mount`

`RuangKaryaWeb.Live.Shell` memasang hook `:assign_shell` yang mengisi jumlah
notifikasi dan pesan belum dibaca, berlangganan topik notifikasi, dan menangani
aksi standar kartu postingan (`like`, `bookmark`, `repost`, `pin_post`,
`delete_post`, `share`).

Karena hook ini berjalan sebelum `handle_info/2` milik LiveView, halaman yang
punya penanganan sendiri tetap menerima pesan. Ini yang membuat lencana
notifikasi berubah di halaman mana pun, bukan hanya di `/notifications`.

Bila Anda membuat halaman baru di dalam `live_session` aplikasi, jangan
berlangganan topik notifikasi lagi. Cukup `import RuangKaryaWeb.Live.Shell` bila
halaman itu menampilkan kartu postingan.

### Unggahan berkas

LiveView 1.2 menerima laporan progres lewat **opsi** `progress:`, bukan callback
modul. Menulis `@impl true def handle_progress/3` akan gagal dengan pesan bahwa
tidak ada behaviour yang mendeklarasikannya:

```elixir
|> allow_upload(:avatar,
  accept: Media.ekstensi_diterima(),
  max_entries: 1,
  max_file_size: Media.ukuran_maksimal(),
  auto_upload: true,
  progress: &progres_unggah/3
)

defp progres_unggah(:avatar, entri, socket) do
  if entri.done?, do: {:noreply, simpan_avatar(socket)}, else: {:noreply, socket}
end
```

`live_file_input` harus berada di dalam `<form>`. Tanpa itu peramban tidak
mengirim berkas dan tidak ada galat yang terlihat.

### `phx-target` hanya untuk komponen

`phx-target={@myself}` hanya sah di dalam `Phoenix.LiveComponent`. Memasangnya
pada formulir yang berada di dalam LiveView biasa akan mematikan proses dengan
`KeyError :myself` begitu ada interaksi. Formulir kiriman dan proyek adalah
LiveView, jadi atribut itu tidak dipakai di sana.

### Aksi bersama, bukan salinan

Aksi pada kartu postingan muncul di umpan, halaman tagar, profil, dan halaman
detail. Semuanya memanggil `tangani_aksi_postingan/3` di `Shell` supaya aturan
otorisasi tidak ditulis empat kali dan tidak pernah berbeda antar halaman.

## Menambah fitur dari nol

Contoh: menambahkan halaman "Koleksi" tempat pengguna mengelompokkan karya
simpanan. Urutannya selalu sama.

### 1. Skema dan migrasi

```bash
mix ecto.gen.migration create_collections
```

```elixir
def change do
  create table(:collections) do
    add :name, :string, null: false
    add :user_id, references(:users, on_delete: :delete_all), null: false
    timestamps(type: :utc_datetime)
  end

  create index(:collections, [:user_id])
  create unique_index(:collections, [:user_id, :name])
end
```

Nama tabel jamak, kunci asing memakai `on_delete: :delete_all` bila data anak
tidak berguna tanpa induknya. Waktu disimpan sebagai `:utc_datetime`.

### 2. Skema dan changeset

Berkas di `lib/ruang_karya/collections/collection.ex`. Changeset memvalidasi
panjang, keunikan, dan hal yang dapat diperiksa tanpa menyentuh basis data.
Pemeriksaan yang butuh query diletakkan di context.

### 3. Context

Berkas `lib/ruang_karya/collections.ex`. Setiap fungsi yang mengubah data
menerima pengguna sebagai argumen pertama dan memeriksa haknya:

```elixir
def create_collection(%User{} = user, attrs) do
  %Collection{user_id: user.id}
  |> Collection.changeset(attrs)
  |> Repo.insert()
end

def get_collection!(%User{} = user, id) do
  Repo.get_by!(Collection, id: id, user_id: user.id)
end
```

`get_collection!/2` sengaja memfilter `user_id`. Koleksi milik orang lain
menghasilkan `Ecto.NoResultsError`, yang oleh lapisan web dijawab `404` —
bukan `403` — agar keberadaannya tidak dapat ditebak.

### 4. Rute

Tambahkan di `router.ex` pada `live_session` yang sesuai. Halaman yang
memerlukan masuk diletakkan di dalam blok ber-`on_mount {UserAuth, :require_authenticated_user}`.

### 5. LiveView

Berkas `lib/ruang_karya_web/live/collection_live/index.ex`. Jangan lupa
`assign(socket, :page_title, "Koleksi")` di `mount/3`; judul dokumen dibentuk
dari assign itu.

### 6. Uji

Minimal satu uji context dan satu uji LiveView. Lihat bagian berikut.

## Menulis uji

| Jenis | Lokasi | Yang diuji |
| --- | --- | --- |
| Context | `test/ruang_karya/` | Aturan bisnis, otorisasi, validasi |
| LiveView | `test/ruang_karya_web/live/` | Render, peristiwa, perubahan tampilan |
| Controller | `test/ruang_karya_web/controllers/` | Pengalihan, kode status |
| Keamanan | `test/ruang_karya_web/keamanan_test.exs` | Header, pembatasan laju, IDOR |
| Regresi tampilan | `test/ruang_karya_web/regresi_tampilan_test.exs` | Cacat yang pernah terjadi agar tidak kembali |

Uji LiveView memakai `Phoenix.LiveViewTest`:

```elixir
{:ok, lv, _html} = live(conn, ~p"/collections")
assert render(lv) =~ "Koleksi"
assert render_click(lv, "buat", %{"name" => "Referensi"}) =~ "Referensi"
```

Untuk unggahan, gunakan `file_input/4` lalu `render_upload/2` dan pastikan
prosesnya masih hidup:

```elixir
unggahan = file_input(lv, "#post_form", :foto, [
  %{name: "gambar-uji.png", content: png_satu_piksel(), type: "image/png"}
])

assert render_upload(unggahan, "gambar-uji.png") =~ "gambar-uji.png"
assert Process.alive?(lv.pid)
```

Baris terakhir terlihat sepele tetapi menangkap seluruh kelas cacat di mana
interaksi unggahan mematikan LiveView.

## Alat bantu saat mengembangkan

| Alat | Cara pakai |
| --- | --- |
| IEx | `iex -S mix phx.server`, lalu panggil context langsung: `RuangKarya.Posts.list_feed(...)` |
| LiveDashboard | <http://localhost:4000/dev/dashboard> — proses, query lambat, permintaan |
| Kotak surat | <http://localhost:4000/dev/mailbox> — surel verifikasi dan atur ulang sandi |
| Uji peramban | `cd test/peramban && npm install && node uji-realtime.mjs` |

## Jebakan yang sudah pernah menggigit

Bagian ini bukan teori. Semuanya pernah terjadi di repositori ini.

| Gejala | Penyebab | Perbaikan |
| --- | --- | --- |
| `Cannot add/modify conflict target without a unique index` | MyXQL tidak mendukung `conflict_target` | Pakai `on_conflict: :nothing` atau `insert_all` |
| Berkas unggahan dijawab `400` | Direktori tidak ada di `static_paths/0` | Tambahkan nama direktori di `lib/ruang_karya_web.ex` |
| Avatar selalu berupa inisial | Query token sesi tidak memuat `profile` | `Repo.preload(user, :profile)` pada hasil query |
| Judul dokumen ganda | `live_title` dengan `suffix` sekaligus `page_title` berisi "RUANGKARYA" | Satu sumber saja: `judul_dokumen/1` |
| Skrip tertahan CSP | Nonce tidak diteruskan ke tag | Gunakan `assigns[:csp_nonce]` pada `<script>` |
| `mix format --check-formatted` gagal hanya di CI | `mix format` tanpa argumen tidak menyentuh `*.html.heex` | Jalankan dengan pola eksplisit: `mix format "lib/**/*.{ex,heex}"` |
| Tema gelap tidak berubah di halaman muka | `Phoenix.LiveView.JS` membutuhkan soket, sedangkan halaman muka HTML biasa | Pakai pengendali JavaScript biasa di `assets/js/tema.js` |

## Daftar periksa sebelum mengirim perubahan

- [ ] `mix compile --warnings-as-errors` bersih
- [ ] `mix test` lulus seluruhnya
- [ ] `mix format "lib/**/*.{ex,heex}" "test/**/*.{ex,exs}"` lalu
      `mix format --check-formatted` bersih
- [ ] Fitur baru punya uji, dan uji itu gagal bila fiturnya dicabut
- [ ] Setiap aksi yang mengubah data diperiksa otorisasinya di context
- [ ] Teks antarmuka berbahasa Indonesia, gambar punya teks alternatif
- [ ] Kontras warna memenuhi 4,5:1 pada mode terang **dan** gelap
- [ ] Dokumentasi yang terdampak diperbarui

Rincian alur kontribusi ada di [KONTRIBUSI.md](KONTRIBUSI.md).
