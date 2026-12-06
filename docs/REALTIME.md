# Fitur Waktu Nyata

RUANGKARYA memakai tiga mekanisme berbeda untuk menghadirkan pembaruan tanpa
memuat ulang halaman. Dokumen ini menjelaskan masing-masing, topik yang dipakai,
dan batasannya.

## Ringkasan

| Mekanisme | Kebutuhan | Contoh |
| --- | --- | --- |
| LiveView | Perubahan tampilan akibat aksi pengguna sendiri | Menekan suka, mengirim komentar |
| PubSub | Peristiwa dari pengguna lain | Pesan baru, notifikasi baru |
| Presence | Kehadiran dan aktivitas sesaat | Daftar pengguna daring, indikator mengetik |

## LiveView

Sebagian besar halaman berupa LiveView. Setelah halaman terhubung melalui
WebSocket, aksi pengguna dikirim sebagai event dan server mengembalikan diff
HTML yang hanya berisi bagian yang berubah.

Event yang ditangani pada halaman umpan:

| Event | Akibat |
| --- | --- |
| `like` | Menambah atau membatalkan suka |
| `bookmark` | Menambah atau menghapus simpanan |
| `repost` | Membuat atau membatalkan bagikan ulang |
| `pin_post` | Menyematkan postingan milik sendiri |
| `delete_post` | Menghapus postingan milik sendiri |
| `share` | Mengirim tautan ke hook `SalinTautan` |
| `muat_lagi` | Menambah halaman berikutnya |
| `saring_kategori` | Mengubah penyaring melalui `push_patch` |

Semua aksi diperiksa di server. Mengirim event secara langsung tanpa melalui
tombol tidak melewati pemeriksaan otorisasi.

### Memuat lebih banyak

Halaman umpan memuat sepuluh postingan. Tombol "Muat lebih banyak" menaikkan
nomor halaman dan menambahkan hasilnya ke daftar yang sudah ada, tanpa memuat
ulang halaman. Penanda suka, simpanan, dan bagikan ulang digabung agar tidak
hilang saat halaman bertambah.

## PubSub

Phoenix PubSub menghubungkan proses yang berbeda di dalam satu node. Dua topik
dipakai:

| Topik | Siaran | Pendengar |
| --- | --- | --- |
| `notifikasi:<user_id>` | `{:notifikasi_baru, notifikasi}` | `NotificationLive.Index`, `Shell` |
| `percakapan:<conversation_id>` | `{:pesan_baru, pesan}`, `{:mengetik, user_id, nama}` | `MessageLive.Show` |

### Notifikasi

`Notifications.notify/2` menyisipkan baris, lalu menyiarkan ke topik penerima:

```elixir
Phoenix.PubSub.broadcast(
  RuangKarya.PubSub,
  topik(user_id),
  {:notifikasi_baru, notification}
)
```

Karena topik memuat id pengguna, satu sesi tidak mungkin menerima notifikasi
milik orang lain. Jumlah notifikasi belum dibaca pada tata letak juga
diperbarui dari peristiwa yang sama.

### Pesan

`Messaging.send_message/4` menyisipkan pesan, memperbarui
`conversations.last_message_at`, lalu menyiarkan ke topik percakapan. Penerima
memeriksa keanggotaan sebelum menampilkan isi, sehingga menebak id percakapan
tidak memberi akses.

### Indikator mengetik

Saat pengguna mengetik, LiveView memanggil `Messaging.broadcast_typing/2` paling
cepat setiap 800 milidetik (melalui `phx-debounce`). Penerima menampilkan nama
pengguna yang sedang mengetik dan menghapusnya setelah beberapa detik tanpa
pembaruan. Indikator tidak disimpan di basis data.

## Presence

`RuangKaryaWeb.Presence` melacak pengguna yang sedang daring tanpa tabel
tambahan. Setiap proses LiveView mendaftarkan diri pada topik
`pengguna:<user_id>` saat halaman percakapan dibuka.

| Fungsi | Kegunaan |
| --- | --- |
| `lacak/2` | Mendaftarkan pengguna pada proses pemanggil |
| `online?/1` | Memeriksa apakah pengguna sedang daring |
| `daftar_online/1` | Menyaring sekumpulan id menjadi yang daring |
| `terakhir_aktif/1` | Waktu aktivitas terakhir dari metadata |

Kehadiran bersifat sementara: ketika proses LiveView berhenti, entri otomatis
hilang. Karena itu status daring tidak dapat dipakai sebagai catatan historis.
Untuk riwayat, tersedia kolom `users.last_seen_at`.

## Siklus hidup satu pesan

```
Pengirim                Server                      Penerima
   │                       │                            │
   ├─ kirim (event) ──────►│                            │
   │                       ├─ periksa keanggotaan       │
   │                       ├─ sisipkan pesan ──► DB     │
   │                       ├─ perbarui last_message_at  │
   │                       ├─ siarkan ke topik ────────►│
   │◄── diff HTML ─────────┤                            ├─ periksa keanggotaan
   │                       │                            ├─ tambahkan ke daftar
   │                       │                            ├─ tandai dibaca
   │                       │◄──── mark_read ────────────┤
```

## Berlangganan dan pembersihan

Langganan dibuat pada `mount/3` hanya ketika soket sudah terhubung:

```elixir
if connected?(socket) do
  Messaging.subscribe(percakapan.id)
end
```

Pemeriksaan `connected?/1` penting: pada render pertama (HTML statis), proses
belum terhubung dan langganan akan bocor bila dibuat. Langganan otomatis
berakhir ketika proses LiveView berhenti.

## Batasan

- **Satu node.** PubSub bawaan Phoenix bekerja antar proses dalam satu node.
  Untuk beberapa node, dibutuhkan adapter PubSub terdistribusi seperti
  `Phoenix.PubSub.Redis`.
- **Tanpa riwayat pesan lama.** Memuat percakapan mengambil empat puluh pesan
  terakhir. Belum ada pemuatan ke belakang.
- **Tanpa antrean kirim ulang.** Bila koneksi terputus saat mengirim, pengguna
  perlu mengirim ulang. LiveView memulihkan status halaman setelah tersambung
  kembali, tetapi tidak memutar ulang aksi yang gagal.
- **Indikator mengetik bersifat sementara.** Tidak ada jaminan pesan tiba
  berurutan pada jaringan yang sangat tidak stabil, meskipun id pesan yang
  menaik menjaga urutan tampilan.
- **Kehadiran bergantung pada koneksi.** Pengguna yang membuka banyak tab
  terhitung sekali karena kunci presence memakai id pengguna.

## Menguji fitur waktu nyata

Pengujian LiveView dapat memverifikasi siaran PubSub:

```elixir
test "pesan baru tampil tanpa memuat ulang", %{conn: conn, user: user} do
  {:ok, view, _html} = live(conn, "/messages/#{percakapan.id}")

  {:ok, _} = Messaging.send_message(lawan, percakapan, %{"body" => "Halo"})

  assert render(view) =~ "Halo"
end
```

Pengujian notifikasi bekerja dengan pola yang sama: buat langganan melalui
`live/2`, lalu picu aksi dari proses lain dan periksa hasil render. Contoh
lengkap ada di `test/ruang_karya_web/live/notification_live_test.exs`.
