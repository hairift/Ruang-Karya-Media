# Panduan Admin

Panduan ini ditujukan untuk moderator dan administrator RuangKarya. Isinya mencakup cara mengakses panel, alur penanganan laporan, jenis tindakan yang tersedia, jejak audit, dan batasan yang perlu dipahami sebelum bertindak.

## Peran dan hak akses

RuangKarya mengenal tiga peran pada kolom `role` di tabel `users`:

| Peran | Akses panel | Dapat melakukan |
| --- | --- | --- |
| `member` | Tidak | Tidak ada akses moderasi |
| `moderator` | Ya | Meninjau laporan, menyelesaikan laporan, menangguhkan, membatasi, memulihkan akun, menghapus konten |
| `admin` | Ya | Semua hak moderator, ditambah mengubah peran pengguna lain |

Pemeriksaan peran dilakukan di server melalui `on_mount :require_moderator`. Menyembunyikan tombol di antarmuka bukan mekanisme keamanan; memanggil *event* secara langsung tanpa peran yang sah tetap ditolak.

Untuk memberikan peran, jalankan langsung di basis data pada tahap awal, atau lewat panel pengguna bila Anda sudah menjadi `admin`:

```elixir
# Melalui IEx pada lingkungan pengembangan
alias RuangKarya.{Repo, Accounts.User}
user = Repo.get_by!(User, email: "seseorang@contoh.id")
user |> Ecto.Changeset.change(role: "moderator") |> Repo.update!()
```

## Mengakses panel

Panel berada di `/admin`. Halaman yang tersedia:

| Rute | Isi |
| --- | --- |
| `/admin` | Dasbor ringkas |
| `/admin/reports` | Daftar laporan dengan penyaring |
| `/admin/reports/:id` | Detail satu laporan dan tindakannya |
| `/admin/users` | Daftar pengguna dengan penyaring |
| `/admin/users/:username` | Detail pengguna, riwayat tindakan, dan pengaturan peran |
| `/admin/content` | Daftar konten terbaru untuk peninjauan |
| `/admin/audit` | Jejak audit seluruh tindakan |

## Dasbor

![Dasbor admin](screenshots/admin-dasbor.png)

Dasbor menampilkan:

- Jumlah laporan yang belum selesai.
- Jumlah pengguna terdaftar dan yang aktif dalam periode terakhir.
- Jumlah kiriman, proyek, dan peluang kolaborasi.
- Tindakan moderasi terbaru.

Angka dihitung langsung dari basis data setiap halaman dimuat. Tidak ada cache yang perlu dibersihkan.

## Menangani laporan

### Alur standar

```
Terbuka  →  Sedang ditinjau  →  Selesai
```

1. **Terbuka** — laporan baru masuk. Belum ada yang menyentuhnya.
2. **Sedang ditinjau** — seorang moderator mengambil alih. Status ini mencegah dua moderator menangani laporan yang sama secara bersamaan.
3. **Selesai** — keputusan sudah diambil dan dicatat.

### Daftar laporan

![Daftar laporan](screenshots/admin-laporan.png)

Penyaring yang tersedia:

- **Status** — Terbuka, Sedang ditinjau, Selesai.
- **Jenis sasaran** — Pengguna, Kiriman, Komentar, Pesan.
- **Alasan** — Spam, Pelecehan, Konten tidak pantas, Pelanggaran hak cipta, Informasi menyesatkan, Lainnya.

Urutan bawaan adalah yang terbaru lebih dahulu. Laporan dengan sasaran yang sama dan alasan serupa dikelompokkan agar tidak perlu ditangani satu per satu.

### Detail laporan

![Detail laporan](screenshots/admin-laporan.png)

Halaman detail memuat:

- Isi laporan: alasan, keterangan dari pelapor, dan waktu.
- Sasaran laporan: pratinjau kiriman, komentar, atau profil yang dilaporkan.
- Riwayat: laporan lain terhadap sasaran yang sama.
- Riwayat tindakan: apakah pengguna ini pernah ditindak sebelumnya.
- Formulir tindakan.

### Menyelesaikan laporan

Tekan "Tandai ditinjau" saat mulai menangani, lalu "Selesaikan" setelah keputusan diambil. Resolusi wajib berisi catatan singkat, misalnya:

- "Konten dihapus. Melanggar pedoman butir 3 tentang pelecehan."
- "Tidak ditemukan pelanggaran. Kiriman berisi kritik yang sah terhadap karya."
- "Pengguna ditangguhkan 7 hari. Pengulangan ketiga untuk spam."

Catatan resolusi dibaca oleh moderator lain, bukan oleh pelapor. Tulis dengan bahasa yang jelas dan tanpa informasi pribadi.

## Tindakan terhadap pengguna

![Detail pengguna](screenshots/admin-pengguna.png)

Halaman `/admin/users/:username` memuat profil, statistik, riwayat laporan, riwayat tindakan, dan formulir tindakan.

| Tindakan | Efek | Butuh tanggal berakhir |
| --- | --- | --- |
| `restrict` | Membatasi interaksi: tidak dapat mengirim pesan atau berkomentar | Ya |
| `suspend` | Menangguhkan akun; tidak dapat masuk sampai tanggal berakhir | Ya |
| `ban` | Melarang akun secara permanen | Tidak |
| `reinstate` | Mengembalikan akun ke status aktif | Tidak |

Setiap tindakan wajib menyertakan alasan. Alasan ini:

1. Disimpan pada tabel `moderation_actions`.
2. Dicatat pada jejak audit.
3. Dikirim ke pengguna sebagai notifikasi, sehingga ia tahu mengapa akunnya dibatasi.

Menangguhkan tanpa tanggal berakhir ditolak oleh server dengan galat `:butuh_tanggal_berakhir`. Ini disengaja: penangguhan tanpa batas waktu secara praktis sama dengan larangan permanen, dan perbedaan keduanya harus jelas.

### Mengubah peran

Hanya `admin` yang dapat mengubah peran. Peran yang tersedia: `member`, `moderator`, `admin`. Pengubahan peran dicatat di jejak audit dengan peran lama dan baru.

Administrator tidak dapat menurunkan perannya sendiri melalui antarmuka. Ini mencegah panel kehilangan seluruh administrator secara tidak sengaja.

## Meninjau konten

![Peninjauan konten](screenshots/admin-konten.png)

`/admin/content` menampilkan kiriman, komentar, dan proyek terbaru. Berguna untuk peninjauan rutin tanpa menunggu laporan masuk.

Tombol "Hapus" menghapus konten dari tampilan publik. Penghapusan:

- Menyembunyikan konten dari semua pengguna, termasuk pemiliknya.
- Tidak menghapus data secara fisik pada tabel, sehingga dapat ditinjau kembali bila ada banding.
- Dicatat di jejak audit dengan identitas penghapus.

Untuk kiriman yang jelas melanggar, hapus lalu selesaikan laporan terkait dengan catatan yang menyebutkan tindakan tersebut. Untuk kasus yang meragukan, jangan menghapus; ajukan pertanyaan pada moderator lain lebih dahulu.

## Jejak audit

![Jejak audit](screenshots/admin-audit.png)

`/admin/audit` mencatat setiap tindakan yang mengubah keadaan:

- Tindakan moderasi (`moderation.suspend`, `moderation.ban`, `moderation.restrict`, `moderation.reinstate`).
- Penyelesaian laporan.
- Penghapusan konten.
- Pengubahan peran.

Setiap entri memuat: waktu, aktor, jenis tindakan, jenis dan id sasaran, serta metadata tambahan seperti alasan.

Penyaring yang tersedia: jenis tindakan, aktor, dan rentang tanggal.

Jejak audit bersifat menambah saja. Tidak ada antarmuka untuk menyunting atau menghapus entri, dan hal ini disengaja: catatan yang dapat diubah tidak berguna sebagai alat pertanggungjawaban.

Bila pencatatan audit gagal, tindakan utama tetap dijalankan. Kegagalan pencatatan dicatat pada log aplikasi. Prinsipnya: jangan menggagalkan penanganan konten berbahaya hanya karena pencatatan riwayat bermasalah.

## Pedoman moderasi

### Prinsip

1. **Transparan kepada pihak yang ditindak.** Setiap tindakan menyertakan alasan yang dikirim ke pengguna.
2. **Proporsional.** Koreksi lebih dahulu untuk pelanggaran ringan. Penangguhan untuk pengulangan. Larangan permanen hanya untuk pelanggaran berat atau pengulangan yang terus berlanjut.
3. **Konsisten.** Kasus serupa mendapat perlakuan serupa. Periksa riwayat tindakan sebelum memutuskan.
4. **Tidak memihak.** Kritik terhadap karya bukan pelecehan. Perbedaan pendapat bukan pelanggaran.
5. **Dokumentasikan.** Tanpa catatan, keputusan tidak dapat ditinjau atau dipertanggungjawabkan.

### Yang biasanya bukan pelanggaran

- Kritik tajam terhadap sebuah karya, selama ditujukan pada karya dan bukan pada orangnya.
- Perbedaan pendapat tentang teknik, gaya, atau pilihan desain.
- Karya dengan tema sulit yang disajikan dengan konteks jelas.
- Penggunaan tagar yang relevan meskipun banyak.

### Yang biasanya merupakan pelanggaran

- Serangan pribadi, ancaman, atau ujaran kebencian.
- Spam: tautan berulang, promosi tanpa kaitan dengan karya, atau pesan massal.
- Peniruan identitas orang lain.
- Unggahan karya orang lain tanpa izin dan tanpa atribusi.
- Konten seksual eksplisit tanpa penandaan yang sesuai.
- Pelecehan seksual dalam bentuk apa pun, terutama yang menyasar anak. Kasus seperti ini ditangani dengan larangan permanen tanpa peringatan, dan bila melibatkan anak, wajib dilaporkan ke pihak berwenang sesuai hukum yang berlaku.

### Bila ragu

Jangan bertindak sendirian. Tandai laporan sebagai "Sedang ditinjau", tulis pertanyaan pada catatan internal, dan minta pendapat moderator lain. Kesalahan karena terlambat bertindak lebih mudah diperbaiki daripada kesalahan karena bertindak berlebihan.

## Tugas rutin

| Frekuensi | Tugas |
| --- | --- |
| Harian | Periksa laporan terbuka; tangani yang mengandung ancaman lebih dahulu |
| Harian | Periksa antrean laporan yang berumur lebih dari 48 jam |
| Mingguan | Tinjau `/admin/content` untuk konten yang lolos tanpa laporan |
| Mingguan | Periksa jejak audit untuk pola tindakan yang tidak biasa |
| Bulanan | Tinjau akun yang ditangguhkan; pulihkan yang masa berlakunya sudah lewat |
| Bulanan | Periksa pertumbuhan pengguna dan konten untuk mengenali pola spam |

## Operasi teknis

### Memeriksa status migrasi pada produksi

```bash
bin/ruang_karya eval "RuangKarya.Release.status()"
```

### Mencari akun bermasalah lewat IEx

```elixir
alias RuangKarya.{Repo, Accounts.User}
import Ecto.Query

# Akun yang ditangguhkan
Repo.all(from u in User, where: u.status == "suspended", select: {u.username, u.suspended_until})

# Akun dengan laporan terbanyak
Repo.all(
  from r in RuangKarya.Moderation.Report,
    where: r.status == "open" and r.subject_type == "user",
    group_by: r.subject_id,
    select: {r.subject_id, count(r.id)},
    order_by: [desc: count(r.id)],
    limit: 20
)
```

### Menjalankan migrasi

```bash
bin/ruang_karya eval "RuangKarya.Release.migrate()"
```

Jangan pernah menjalankan `mix ecto.reset` atau `priv/repo/seeds.exs` pada basis data produksi. Keduanya menghapus data.

## Keamanan akun admin

- Aktifkan kata sandi yang panjang dan unik; jangan pakai ulang dari layanan lain.
- Jangan membagikan akun moderator. Setiap moderator memakai akun sendiri agar jejak audit bermakna.
- Cabut peran segera setelah seseorang tidak lagi bertugas. Jejak audit tetap menyimpan riwayat tindakannya.
- Periksa `/admin/audit` secara berkala untuk tindakan yang tidak Anda kenali.
- Jangan pernah menyalin data pribadi pengguna ke luar sistem tanpa dasar yang jelas.

## Batasan yang perlu diketahui

- Panel tidak memiliki fitur penghapusan laporan permanen. Laporan yang selesai tetap tersimpan sebagai riwayat.
- Penghapusan konten tidak menghapus baris dari basis data; konten disembunyikan. Pemulihan memerlukan operasi langsung di basis data.
- Notifikasi tindakan dikirim ke pengguna, sehingga tindakan tidak dapat dilakukan secara senyap. Ini disengaja.
- Tidak ada antarmuka untuk menyunting jejak audit, dan tidak akan ditambahkan.
- Moderator tidak dapat mengubah peran pengguna; hanya administrator.
