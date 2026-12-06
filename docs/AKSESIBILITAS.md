# Aksesibilitas

RUANGKARYA menargetkan WCAG 2.2 tingkat AA. Dokumen ini menjelaskan apa yang
diterapkan, bagaimana memeriksanya, dan bagian mana yang masih memiliki
keterbatasan.

## Prinsip yang dipegang

1. **HTML semantik lebih dahulu.** Elemen asli dipakai sebelum menambahkan peran
   ARIA. Tombol adalah `<button>`, tautan adalah `<a>`, judul adalah `<h1>`
   sampai `<h6>`.
2. **Dapat dipakai tanpa tetikus.** Setiap aksi dapat dicapai dengan papan
   ketik.
3. **Status tidak disampaikan hanya melalui warna.** Perubahan status selalu
   disertai teks atau ikon.
4. **Teks alternatif wajib.** Gambar tanpa teks alternatif tidak dapat
   disimpan.

## Struktur halaman

### Tautan lewati

Setiap halaman diawali tautan "Lewati ke konten utama" yang tersembunyi sampai
mendapat fokus:

```html
<a href="#konten-utama" class="rk-skip-link">Lewati ke konten utama</a>
```

Tautan ini menjadi elemen pertama yang dapat difokuskan, sehingga pengguna
pembaca layar dan papan ketik dapat melewati navigasi yang berulang.

### Hierarki judul

Setiap halaman memiliki satu `<h1>`. Bagian di dalamnya memakai `<h2>`, dan
subbagian memakai `<h3>`. Tidak ada tingkat yang dilompati.

Judul halaman pada `<title>` mengikuti pola `Nama Halaman · RUANGKARYA`.

### Wilayah penanda

| Wilayah | Penanda |
| --- | --- |
| Navigasi utama | `<nav aria-label="Navigasi utama">` |
| Navigasi pribadi | `<nav aria-label="Navigasi pribadi">` |
| Konten utama | `<main id="konten-utama">` |
| Komentar | `<section aria-labelledby="judul-komentar">` |
| Pengalih tema | `<div role="group" aria-label="Pilih tema tampilan">` |

## Fokus

Indikator fokus tidak pernah dihapus. Gaya bawaan diganti dengan garis luar yang
jelas:

```css
:focus-visible {
  outline: 2px solid var(--rk-accent);
  outline-offset: 2px;
}
```

Kontras garis fokus terhadap latar belakang terang maupun gelap berada di atas
3:1, sesuai syarat WCAG 2.2 untuk indikator fokus.

## Warna dan kontras

Seluruh pasangan warna teks dan latar diuji pada kedua tema. Nilai terendah
berada di atas 4,5:1 untuk teks normal dan 3:1 untuk teks besar.

| Peran | Terang | Gelap |
| --- | --- | --- |
| Latar halaman | `#F5F3EE` | `#151A26` |
| Permukaan | `#FFFFFF` | `#1C2333` |
| Teks utama | `#202B43` | `#E8E6E1` |
| Teks sekunder | `#5A6478` | `#A2AAB9` |
| Aksen | `#7C5FD3` | `#A58AE0` |

Status tidak pernah disampaikan hanya melalui warna:

- Laporan berstatus "baru" memakai label teks "BARU" di samping warna latar,
- tombol suka yang aktif memiliki `aria-pressed="true"` dan teks tersembunyi
  "Batalkan suka",
- galat pada formulir disertai teks pesan, bukan hanya garis merah.

## Ikon

Ikon Lucide dirender sebagai SVG sebaris dengan `aria-hidden="true"` karena
maknanya sudah disampaikan oleh teks di sekitarnya. Ikon yang berdiri sendiri
selalu memiliki `aria-label`:

```html
<button phx-click="balas" aria-label="Balas pesan">
  <.icon name="reply" />
</button>
```

Emoji tidak dipakai sebagai ikon antarmuka. Emoji hanya muncul sebagai isi
reaksi pesan, yang merupakan pilihan pengguna.

## Formulir

- Setiap input memiliki `<label>` yang terhubung melalui `for` dan `id`.
- Label yang tidak ingin ditampilkan memakai kelas `rk-sr-only`, bukan
  `display: none`.
- Pesan galat ditautkan ke input melalui `aria-describedby`.
- Input wajib ditandai `required` dan diberi keterangan teks.
- Tombol kirim menampilkan status memuat melalui `phx-disable-with`, dan status
  tersebut diumumkan karena tombol tetap memiliki nama yang dapat dibaca.

## Dialog dan menu

Dialog memakai elemen `<dialog>` asli melalui komponen `modal`. Perilaku yang
disediakan peramban mencakup:

- fokus terperangkap di dalam dialog,
- tombol Escape menutup dialog,
- fokus kembali ke elemen pemicu setelah dialog ditutup.

Menu tindakan pada kartu postingan memakai `<details>` dan `<summary>` sehingga
dapat dibuka dengan papan ketik tanpa JavaScript tambahan.

## Gambar

Setiap gambar memiliki teks alternatif:

| Konteks | Sumber teks alternatif |
| --- | --- |
| Media postingan | Kolom `alt_text` pada `post_media` |
| Galeri proyek | Kolom `alt_text` pada `project_media` |
| Avatar | Nama tampilan pengguna |
| Lampiran pesan | Teks tetap "Lampiran gambar pada pesan" |
| Gambar dekoratif | `alt=""` |

Bila pengguna tidak mengisi teks alternatif pada unggahan, antarmuka memakai
teks bawaan yang menyebut konteksnya, bukan membiarkannya kosong tanpa
penjelasan.

## Gerakan

Dua lapis penanganan tersedia:

1. **Preferensi sistem.** `@media (prefers-reduced-motion: reduce)` mematikan
   animasi dan transisi.
2. **Preferensi aplikasi.** Pengguna dapat mengaktifkan "Kurangi gerak" pada
   `/settings`. Nilai ini disimpan pada `user_settings.reduced_motion` dan
   diterapkan sebagai atribut `data-reduced-motion="true"` pada elemen akar.

Keduanya bekerja terpisah: pengguna yang belum mengubah pengaturan sistem tetap
dapat mematikan gerakan dari dalam aplikasi.

## Teks yang dapat diperbesar

Tata letak memakai satuan `rem` untuk ukuran huruf dan `rem` atau persentase
untuk jarak. Memperbesar teks peramban sampai 200 persen tidak menyebabkan teks
terpotong atau tumpang tindih, karena:

- tidak ada tinggi baris yang dikunci pada nilai piksel,
- wadah teks memakai `min-width: 0` pada susunan flex agar dapat menyusut,
- tombol memakai `min-height`, bukan tinggi tetap.

## Tampilan responsif

| Lebar | Tata letak |
| --- | --- |
| < 640 px | Satu kolom, navigasi bawah, tombol aksi mengambang |
| 640–1023 px | Satu kolom dengan margin lebih lebar |
| ≥ 1024 px | Dua kolom: navigasi samping dan konten |

Target sentuh pada tampilan ponsel minimal 44 x 44 piksel.

## Pengumuman status

Perubahan yang tidak disertai perpindahan halaman tetap diumumkan:

- Pesan kilat dirender dalam wadah dengan `role="status"` dan `aria-live="polite"`.
- Jumlah notifikasi belum dibaca memiliki teks tersembunyi yang menjelaskan
  angkanya.
- Indikator mengetik memakai `aria-live="polite"` agar tidak mengganggu.

## Cara memeriksa

### Pemeriksaan manual

1. **Navigasi papan ketik.** Gunakan Tab dan Shift+Tab dari awal halaman.
   Pastikan setiap elemen interaktif dapat difokuskan, indikator fokus terlihat,
   dan urutan fokus masuk akal.
2. **Pembaca layar.** Uji dengan NVDA (Windows), VoiceOver (macOS), atau Orca
   (Linux). Pastikan setiap halaman dapat dipahami tanpa melihat layar.
3. **Perbesaran.** Setel peramban pada 200 persen dan 400 persen.
4. **Tema gelap.** Ulangi pemeriksaan kontras pada tema gelap.
5. **Kurangi gerak.** Aktifkan preferensi sistem, lalu ulangi pada pengaturan
   aplikasi.

### Perkakas otomatis

- Lighthouse pada panel Accessibility,
- axe DevTools,
- WAVE.

Perkakas otomatis hanya menemukan sebagian masalah. Pemeriksaan manual tetap
wajib, terutama untuk urutan fokus dan kejelasan bahasa.

### Daftar periksa per halaman

| Butir | Kriteria keberhasilan |
| --- | --- |
| Satu `<h1>` | 1.3.1 |
| Tautan lewati berfungsi | 2.4.1 |
| Urutan fokus logis | 2.4.3 |
| Indikator fokus terlihat | 2.4.7, 2.4.11 |
| Teks alternatif pada gambar | 1.1.1 |
| Kontras teks mencukupi | 1.4.3 |
| Status tidak hanya warna | 1.4.1 |
| Formulir berlabel | 3.3.2 |
| Galat dijelaskan dalam teks | 3.3.1, 3.3.3 |
| Dialog dapat ditutup dengan Escape | 2.1.2 |
| Target sentuh memadai | 2.5.8 |

## Keterbatasan yang diketahui

1. **Belum diuji dengan pengguna penyandang disabilitas.** Pemeriksaan dilakukan
   dengan pembaca layar dan perkakas otomatis, bukan melalui uji kegunaan dengan
   pengguna nyata.
2. **Belum ada mode kontras tinggi khusus.** Yang tersedia hanya tema terang dan
   gelap; mode kontras tinggi bawaan sistem operasi belum diuji menyeluruh.
3. **Belum ada pilihan bahasa antarmuka.** Seluruh teks berbahasa Indonesia.
4. **LiveView dan pembaca layar.** Perubahan yang disiarkan melalui PubSub
   diumumkan melalui `aria-live`, tetapi perilakunya berbeda antar pembaca layar
   dan perlu diuji lebih lanjut.
5. **Belum ada laporan audit aksesibilitas formal.** Daftar periksa di atas
   dijalankan secara manual, tanpa sertifikasi pihak ketiga.

## Berkas terkait

| Berkas | Isi |
| --- | --- |
| `assets/css/app.css` | Fokus, kontras, pengurangan gerak, kelas `rk-sr-only` |
| `lib/ruang_karya_web/components/layouts.ex` | Tautan lewati, wilayah penanda, pengalih tema |
| `lib/ruang_karya_web/components/core_components.ex` | Input berlabel, modal, tabel |
| `lib/ruang_karya_web/components/icon.ex` | Ikon dengan `aria-hidden` |
| `lib/ruang_karya_web/live/settings_live.ex` | Pengaturan kurangi gerak |
