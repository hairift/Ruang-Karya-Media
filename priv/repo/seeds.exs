# Skrip data contoh untuk pengembangan dan pengambilan tangkapan layar.
#
# Jalankan dengan:
#
#     mix run priv/repo/seeds.exs
#
# Skrip ini idempoten pada tingkat akun: bila surel penanda sudah ada, seluruh
# data contoh dilewati agar tidak menumpuk saat dijalankan berulang.

alias RuangKarya.{
  Accounts,
  Collaborations,
  Messaging,
  Moderation,
  Notifications,
  Posts,
  Profiles,
  Projects,
  Repo,
  Social
}

alias RuangKarya.Accounts.User

dokumen = "Kata-sandi-panjang-123"

if Repo.get_by(User, email: "nara@ruangkarya.id") do
  IO.puts("Data contoh sudah ada. Skrip dilewati.")
  System.halt(0)
end

sekarang = DateTime.utc_now(:second)

daftar_pengguna = [
  %{
    email: "nara@ruangkarya.id",
    username: "narapradipta",
    display_name: "Nara Pradipta",
    avatar: "images/karya/avatar-nara.webp",
    sampul: "images/karya/karya-poster-tipografi.webp",
    headline: "Ilustrator editorial dan perancang sampul buku",
    bio:
      "Menggambar untuk media cetak dan digital. Tertarik pada narasi visual yang tenang, " <>
        "tipografi yang jujur, dan warna yang tidak berteriak.",
    location: "Yogyakarta",
    website: "https://narapradipta.example",
    expertise: "Ilustrasi, Tipografi, Arah Seni",
    availability: "open_to_work",
    keahlian: ["Ilustrasi editorial", "Tipografi", "Arah seni", "Cetak"],
    tautan: [
      %{label: "Portofolio", url: "https://narapradipta.example"},
      %{label: "Instagram", url: "https://instagram.com/narapradipta"}
    ]
  },
  %{
    email: "bagas@ruangkarya.id",
    username: "bagaspratama",
    display_name: "Bagas Pratama",
    avatar: "images/karya/avatar-bagas.webp",
    sampul: "images/karya/karya-meja-desainer.webp",
    headline: "Insinyur perangkat lunak, penggemar sistem yang rapi",
    bio:
      "Menulis Elixir dan TypeScript. Suka merapikan batas modul, menulis pengujian yang " <>
        "bermakna, dan menjelaskan keputusan teknis secara terbuka.",
    location: "Bandung",
    website: "https://bagaspratama.example",
    expertise: "Elixir, Phoenix, Basis Data",
    availability: "open_to_collab",
    keahlian: ["Elixir", "Phoenix", "MariaDB", "Pengujian"],
    tautan: [%{label: "GitHub", url: "https://github.com/bagaspratama"}]
  },
  %{
    email: "sinta@ruangkarya.id",
    username: "sintalarasati",
    display_name: "Sinta Larasati",
    avatar: "images/karya/avatar-sinta.webp",
    sampul: "images/karya/karya-arsitektur-atrium.webp",
    headline: "Desainer produk untuk aplikasi kesehatan",
    bio:
      "Bekerja di persimpangan riset pengguna dan antarmuka. Percaya bahwa kejelasan " <>
        "adalah bentuk empati yang paling murah.",
    location: "Jakarta",
    website: "https://sintalarasati.example",
    expertise: "Riset Pengguna, Desain Antarmuka",
    availability: "open_to_work",
    keahlian: ["Riset pengguna", "Desain antarmuka", "Prototipe", "Aksesibilitas"],
    tautan: [%{label: "Dribbble", url: "https://dribbble.com/sintalarasati"}]
  },
  %{
    email: "damar@ruangkarya.id",
    username: "damarwijaya",
    display_name: "Damar Wijaya",
    avatar: "images/karya/avatar-damar.webp",
    sampul: "images/karya/karya-tebing-laut.webp",
    headline: "Fotografer arsitektur dan ruang kota",
    bio:
      "Merekam bagaimana manusia menempati ruang. Sebagian besar bekerja dengan cahaya " <>
        "pagi karena bayangan yang panjang bercerita lebih banyak.",
    location: "Surabaya",
    website: "https://damarwijaya.example",
    expertise: "Fotografi Arsitektur, Dokumentasi",
    availability: "open_to_work",
    keahlian: ["Fotografi arsitektur", "Dokumentasi", "Pencahayaan alami"],
    tautan: [%{label: "Behance", url: "https://behance.net/damarwijaya"}]
  },
  %{
    email: "soraya@ruangkarya.id",
    username: "sorayahadi",
    display_name: "Soraya Hadi",
    avatar: "images/karya/avatar-soraya.webp",
    sampul: "images/karya/karya-styling-makanan.webp",
    headline: "Penulis naratif dan penyunting naskah",
    bio:
      "Menulis esai tentang proses kreatif dan menyunting naskah panjang. Menyukai kalimat " <>
        "pendek yang bekerja keras.",
    location: "Yogyakarta",
    website: "https://sorayahadi.example",
    expertise: "Penulisan, Penyuntingan",
    availability: "not_available",
    keahlian: ["Penulisan naratif", "Penyuntingan", "Riset"],
    tautan: [%{label: "Tulisan", url: "https://sorayahadi.example/tulisan"}]
  },
  %{
    email: "admin@ruangkarya.id",
    username: "adminruang",
    display_name: "Administrator Ruang",
    avatar: "images/karya/avatar-admin.webp",
    headline: "Menjaga ruang tetap layak ditinggali",
    bio: "Akun resmi untuk moderasi dan pengelolaan platform.",
    location: "Jakarta",
    expertise: "Moderasi",
    availability: "open_to_collab",
    keahlian: ["Moderasi"],
    tautan: [],
    peran: "admin"
  }
]

pengguna =
  Enum.map(daftar_pengguna, fn data ->
    {:ok, user} =
      Accounts.register_user(%{
        email: data.email,
        username: data.username,
        display_name: data.display_name,
        password: dokumen
      })

    {:ok, user} =
      user
      |> Ecto.Changeset.change(%{confirmed_at: sekarang, role: Map.get(data, :peran, "member")})
      |> Repo.update()

    profil = Profiles.get_or_create_profile(user)

    {:ok, _} =
      Profiles.update_profile(profil, %{
        headline: data.headline,
        bio: data.bio,
        location: data.location,
        website: Map.get(data, :website),
        expertise: data.expertise,
        availability: data.availability
      })

    Enum.each(data.keahlian, fn nama -> Profiles.add_skill(user, nama) end)
    Enum.each(data.tautan, fn tautan -> Profiles.add_link(user, tautan) end)

    # Foto profil dan gambar sampul memakai berkas nyata di
    # `priv/static/images/karya/`. Lokasi disimpan relatif terhadap akar
    # `priv/static` sehingga bisa disajikan langsung oleh endpoint statis.
    {:ok, _} = Profiles.update_avatar(profil, data.avatar)

    case Map.get(data, :sampul) do
      nil -> :ok
      jalur -> {:ok, _} = Profiles.update_cover(profil, jalur)
    end

    user
  end)

[nara, bagas, sinta, damar, soraya, admin] = pengguna

# Relasi mengikuti membentuk jaringan yang masuk akal pada umpan "Mengikuti".
Enum.each(
  [
    {bagas, nara},
    {sinta, nara},
    {damar, nara},
    {soraya, nara},
    {nara, sinta},
    {nara, bagas},
    {bagas, sinta},
    {damar, sinta},
    {soraya, damar},
    {sinta, soraya}
  ],
  fn {pengikut, sasaran} -> Social.follow(pengikut, sasaran) end
)

# Postingan
postingan = [
  %{
    penulis: nara,
    body:
      "Sampul untuk kumpulan cerpen yang terbit bulan depan. Ide awalnya sederhana: " <>
        "satu bidang warna, satu garis, satu huruf. Butuh sebelas percobaan sebelum " <>
        "garis itu terasa tepat. #tipografi #ilustrasi",
    category: "illustration",
    kind: "text"
  },
  %{
    penulis: nara,
    body:
      "Catatan proses: saya selalu mulai dari skala abu-abu. Warna masuk paling akhir " <>
        "supaya keputusan bentuk tidak tertutup oleh keputusan warna. #proses",
    category: "graphic_design",
    kind: "text"
  },
  %{
    penulis: bagas,
    body:
      "Merapikan satu modul yang tumbuh terlalu besar. Tiga jam memindahkan fungsi, " <>
        "nol perubahan perilaku, dan pengujian tetap hijau. Terkadang pekerjaan terbaik " <>
        "adalah yang tidak terlihat. #pemrograman",
    category: "programming",
    kind: "text"
  },
  %{
    penulis: bagas,
    body:
      "Pelajaran dari migrasi basis data: jangan pernah menebak isi kolom. Hitung dulu " <>
        "distribusi nilainya, baru tulis migrasi. #basisdata #pemrograman",
    category: "programming",
    kind: "text"
  },
  %{
    penulis: sinta,
    body:
      "Selesai uji kegunaan dengan lima peserta untuk alur pendaftaran layanan kesehatan. " <>
        "Empat dari lima berhenti di halaman yang sama: verifikasi nomor. Bukan karena " <>
        "sulit, tetapi karena tidak jelas mengapa nomor itu dibutuhkan. #uiux",
    category: "ui_ux",
    kind: "text"
  },
  %{
    penulis: sinta,
    body:
      "Membuat ulang pustaka komponen dengan aturan sederhana: setiap komponen harus " <>
        "bisa dipakai tanpa membaca dokumentasi. Bila perlu membaca, berarti namanya " <>
        "kurang jelas. #uiux #desain",
    category: "ui_ux",
    kind: "text"
  },
  %{
    penulis: damar,
    body:
      "Lorong pasar sebelum pedagang datang. Cahaya dari sisi timur masuk lewat celah " <>
        "atap dan membelah lantai jadi dua. #fotografi",
    category: "photography",
    kind: "text"
  },
  %{
    penulis: soraya,
    body:
      "Menulis ulang bab pembuka empat kali. Versi pertama terlalu sopan, versi kedua " <>
        "terlalu banyak menjelaskan, versi ketiga terlalu pintar. Versi keempat baru " <>
        "terdengar seperti manusia. #penulisan",
    category: "writing",
    kind: "text"
  },
  %{
    penulis: nara,
    body:
      "Permintaan umpan balik: mana yang lebih terbaca, varian A dengan kontras tinggi " <>
        "atau varian B yang lebih lembut? Konteksnya sampul buku non-fiksi untuk pembaca " <>
        "dewasa. #tipografi",
    category: "graphic_design",
    kind: "feedback",
    feedback_type: "design"
  },
  %{
    penulis: bagas,
    body:
      "Minta tinjauan kode: modul penanganan sesi ini menyimpan token di dua tempat dan " <>
        "saya tidak yakin itu perlu. Ada yang punya pengalaman serupa? #pemrograman",
    category: "programming",
    kind: "feedback",
    feedback_type: "code"
  },
  %{
    penulis: sinta,
    body:
      "Minta masukan: formulir ini punya sebelas kolom dan saya ingin memotongnya jadi " <>
        "tujuh tanpa kehilangan data penting. Mana yang paling aman dihapus? #uiux",
    category: "ui_ux",
    kind: "feedback",
    feedback_type: "ui_ux"
  },
  %{
    penulis: damar,
    body: "Draf yang belum selesai: seri ruang tunggu stasiun. Masih perlu tiga lokasi lagi.",
    category: "photography",
    kind: "text",
    status: "draft"
  }
]

posting_terbuat =
  Enum.map(postingan, fn data ->
    attrs = %{
      "body" => data.body,
      "kind" => Map.get(data, :kind, "text"),
      "category" => data.category,
      "status" => Map.get(data, :status, "published"),
      "visibility" => "public"
    }

    attrs =
      if data.kind == "feedback" do
        Map.merge(attrs, %{"feedback_type" => data.feedback_type, "feedback_status" => "open"})
      else
        attrs
      end

    {:ok, post} = Posts.create_post(data.penulis, attrs)
    post
  end)

[
  post_sampul,
  post_skala,
  post_modul,
  post_migrasi,
  post_uji,
  post_komponen,
  post_lorong,
  post_bab,
  post_umpan_desain,
  post_umpan_kode,
  post_umpan_ui,
  _draf
] = posting_terbuat

# Media postingan.
#
# Berkas gambar yang dipakai adalah foto dan tangkapan karya nyata di
# `priv/static/images/karya/`, bukan kotak abu-abu. Dimensi asli ikut disimpan
# agar peramban bisa memesan ruang sebelum gambar selesai dimuat sehingga
# tata letak tidak melompat.
dimensi_karya = %{
  "meja-desainer" => {1400, 933},
  "poster-tipografi" => {1400, 933},
  "arsitektur-atrium" => {900, 675},
  "kamera-analog" => {900, 675},
  "panggung-musik" => {900, 675},
  "bunga-tunggal" => {900, 675},
  "styling-makanan" => {900, 675},
  "tebing-laut" => {900, 675}
}

pasang_media = fn post, kunci, teks_alt, keterangan ->
  jalur = "images/karya/karya-#{kunci}.webp"
  {lebar, tinggi} = Map.fetch!(dimensi_karya, kunci)
  ukuran = File.stat!(Path.join(["priv/static", jalur])).size

  {:ok, _} =
    Posts.add_media(post, [
      %{
        path: jalur,
        thumb_path: jalur,
        content_type: "image/webp",
        byte_size: ukuran,
        width: lebar,
        height: tinggi,
        alt_text: teks_alt,
        caption: keterangan
      }
    ])

  post
end

pasang_media.(
  post_sampul,
  "poster-tipografi",
  "Poster tipografi geometris berwarna lavender dan navy di dinding berplester",
  "Cetakan percobaan kesebelas, dipasang di dinding studio untuk melihat skala aslinya."
)

pasang_media.(
  post_skala,
  "meja-desainer",
  "Meja kayu dengan laptop menampilkan dasbor, kertas contoh warna, dan secangkir kopi",
  "Meja kerja pagi ini: semua keputusan bentuk diuji dulu dalam abu-abu."
)

pasang_media.(
  post_lorong,
  "arsitektur-atrium",
  "Pandangan ke atas melalui celah bangunan menuju langit terang",
  "Celah atap yang membuat cahaya masuk seperti garis lurus."
)

pasang_media.(
  post_uji,
  "bunga-tunggal",
  "Setangkai bunga putih di latar gelap dengan cahaya dari samping",
  "Satu objek, satu sumber cahaya, tanpa gangguan lain."
)

pasang_media.(
  post_komponen,
  "kamera-analog",
  "Tiga kamera analog dan lensa tersusun di atas meja kayu",
  "Perangkat lama yang masih mengajari cara berpikir tentang batas."
)

pasang_media.(
  post_bab,
  "styling-makanan",
  "Tangan memegang mangkuk keramik berisi air lemon di atas meja putih",
  "Ruang kosong di sekitar objek sering kali bagian yang paling sulit ditulis."
)

pasang_media.(
  post_umpan_desain,
  "tebing-laut",
  "Tebing batu menghadap laut terbuka pada pagi hari",
  "Varian B dengan kontras rendah, dilihat dari jarak baca normal."
)

# Komentar dan balasan
{:ok, komentar_1} =
  Posts.create_comment(bagas, post_sampul, %{
    "body" => "Garisnya terasa tepat karena tidak mencoba menjelaskan apa pun. Suka."
  })

{:ok, _} =
  Posts.create_comment(nara, post_sampul, %{
    "body" => "Itu yang saya kejar. Terima kasih sudah melihatnya begitu.",
    "parent_id" => komentar_1.id
  })

{:ok, komentar_2} =
  Posts.create_comment(sinta, post_sampul, %{
    "body" => "Hurufnya cocok dengan kertas yang dipakai?"
  })

{:ok, _} =
  Posts.create_comment(nara, post_sampul, %{
    "body" => "Cocok. Kertasnya sedikit kasar sehingga tinta tidak mengkilap.",
    "parent_id" => komentar_2.id
  })

{:ok, _} =
  Posts.create_comment(sinta, post_skala, %{
    "body" => "Cara ini menyelamatkan banyak revisi. Saya juga begitu untuk ikon."
  })

{:ok, komentar_kode} =
  Posts.create_comment(sinta, post_modul, %{
    "body" =>
      "Memindahkan tanpa mengubah perilaku adalah disiplin yang jarang dipuji. Apakah ada " <>
        "pengujian integrasi yang menjaga batas modulnya?"
  })

{:ok, _} =
  Posts.create_comment(bagas, post_modul, %{
    "body" => "Ada tiga, semuanya menyentuh jalur utama. Sisanya pengujian unit.",
    "parent_id" => komentar_kode.id
  })

{:ok, _} =
  Posts.create_comment(nara, post_uji, %{
    "body" =>
      "Pola yang sama muncul di formulir pendaftaran mana pun. Orang berhenti bukan karena " <>
        "kolomnya sulit, tetapi karena alasan kolomnya tidak dijelaskan."
  })

{:ok, _} =
  Posts.create_comment(damar, post_lorong, %{
    "body" => "Waktu pengambilan gambarnya sekitar pukul enam pagi?"
  })

{:ok, _} =
  Posts.create_comment(damar, post_lorong, %{
    "body" => "Sekitar pukul enam lewat seperempat, saat cahaya masih rendah."
  })

# Umpan balik yang ditandai membantu
{:ok, _} = Posts.mark_helpful(nara, komentar_kode)

# Suka, simpanan, dan bagikan ulang
Enum.each([post_sampul, post_skala, post_lorong, post_bab], fn post ->
  {:ok, _} = Posts.like(bagas, post)
  {:ok, _} = Posts.like(sinta, post)
end)

Enum.each([post_modul, post_migrasi, post_komponen, post_umpan_ui], fn post ->
  {:ok, _} = Posts.like(nara, post)
end)

{:ok, _} = Posts.like(damar, post_sampul)
{:ok, _} = Posts.bookmark(sinta, post_sampul)
{:ok, _} = Posts.bookmark(bagas, post_komponen)
{:ok, _} = Posts.repost(soraya, post_sampul)

# Proyek
{:ok, proyek_katalog} =
  Projects.create_project(nara, %{
    "title" => "Katalog Visual Arsip Batik",
    "summary" => "Menyusun katalog visual untuk arsip motif batik daerah.",
    "description" =>
      "Proyek ini mendokumentasikan 120 motif batik dari tiga daerah. Setiap motif " <>
        "difoto ulang dengan pencahayaan seragam, lalu dilengkapi catatan asal dan " <>
        "makna. Keluaran akhirnya berupa katalog cetak dan arsip digital terbuka.",
    "category" => "graphic_design",
    "status" => "in_progress",
    "is_public" => true,
    "looking_for_collaborators" => true
  })

{:ok, proyek_papan} =
  Projects.create_project(bagas, %{
    "title" => "Papan Kualitas Udara Lingkungan",
    "summary" => "Dasbor terbuka yang menampilkan data kualitas udara beberapa titik kota.",
    "description" =>
      "Perangkat sederhana membaca partikulat dan mengirim data setiap lima menit. " <>
        "Dasbor menampilkan riwayat tujuh hari serta peringatan ketika nilai melewati " <>
        "ambang batas. Seluruh kode dan data mentah dibuka untuk umum.",
    "category" => "programming",
    "status" => "in_progress",
    "is_public" => true,
    "looking_for_collaborators" => true
  })

{:ok, proyek_panduan} =
  Projects.create_project(sinta, %{
    "title" => "Panduan Aksesibilitas Antarmuka",
    "summary" => "Panduan praktis penerapan WCAG 2.2 untuk tim produk kecil.",
    "description" =>
      "Kumpulan pola antarmuka yang sudah diuji dengan pembaca layar dan navigasi papan " <>
        "ketik, ditulis dalam bahasa yang bisa langsung dipakai tanpa latar belakang " <>
        "standar web.",
    "category" => "ui_ux",
    "status" => "completed",
    "is_public" => true,
    "looking_for_collaborators" => false
  })

{:ok, proyek_ruang} =
  Projects.create_project(damar, %{
    "title" => "Ruang Tunggu: Seri Fotografi",
    "summary" => "Dokumentasi ruang tunggu di stasiun dan terminal kota.",
    "description" =>
      "Seri ini merekam bagaimana orang menunggu: duduk, berdiri, membaca papan " <>
        "keberangkatan, atau tidur dengan tas sebagai bantal. Direncanakan menjadi buku " <>
        "foto berisi 60 gambar.",
    "category" => "photography",
    "status" => "planning",
    "is_public" => true,
    "looking_for_collaborators" => true
  })

# Gambar sampul proyek. Berkasnya sama dengan media postingan di atas sehingga
# tidak ada duplikasi berkas di repositori.
Enum.each(
  [
    {proyek_katalog, "poster-tipografi"},
    {proyek_papan, "meja-desainer"},
    {proyek_panduan, "arsitektur-atrium"},
    {proyek_ruang, "tebing-laut"}
  ],
  fn {proyek, kunci} ->
    jalur = "images/karya/karya-#{kunci}.webp"
    {:ok, _} = Projects.update_cover(proyek, jalur, jalur)
  end
)

# Tonggak proyek
Enum.each(
  [
    {"Pemotretan 40 motif pertama", "2026-01-20"},
    {"Penyuntingan warna dan retouch", "2026-02-15"},
    {"Penyusunan tata letak katalog", "2026-03-10"}
  ],
  fn {judul, target} ->
    {:ok, _} = Projects.add_milestone(proyek_katalog, %{"title" => judul, "due_on" => target})
  end
)

Enum.each(
  [
    {"Kalibrasi sensor selesai", "2026-01-10"},
    {"Dasbor versi beta", "2026-02-01"}
  ],
  fn {judul, target} ->
    {:ok, _} = Projects.add_milestone(proyek_papan, %{"title" => judul, "due_on" => target})
  end
)

{:ok, tonggak_selesai} =
  Projects.add_milestone(proyek_katalog, %{
    "title" => "Inventarisasi arsip daerah",
    "due_on" => "2025-12-15"
  })

{:ok, _} = Projects.toggle_milestone(proyek_katalog, tonggak_selesai.id)

# Catatan pembaruan proyek
{:ok, _} =
  Projects.add_update(proyek_katalog, nara, %{
    "body" =>
      "Pemotretan tahap pertama selesai untuk 42 motif. Warna sudah disamakan memakai " <>
        "kartu abu-abu, sehingga perbedaan antar sesi tidak lagi terlihat."
  })

{:ok, _} =
  Projects.add_update(proyek_papan, bagas, %{
    "body" =>
      "Dasbor beta sudah daring di lingkungan uji. Tiga sensor berjalan stabil selama " <>
        "sepuluh hari tanpa kehilangan data."
  })

# Anggota proyek
{:ok, _} = Projects.add_member(proyek_katalog, sinta, "contributor")
{:ok, _} = Projects.add_member(proyek_papan, sinta, "maintainer")
{:ok, _} = Projects.add_member(proyek_ruang, soraya, "contributor")

# Peluang kolaborasi
{:ok, peluang_1} =
  Collaborations.create_opportunity(nara, proyek_katalog, %{
    "title" => "Fotografer untuk 80 motif tersisa",
    "description" =>
      "Membutuhkan fotografer yang nyaman bekerja dengan pencahayaan terkontrol. " <>
        "Peralatan disediakan di studio Yogyakarta. Jadwal fleksibel selama enam minggu.",
    "role_title" => "Fotografer",
    "skills_needed" => "fotografi produk, pencahayaan studio",
    "commitment" => "Paruh waktu, 6 minggu",
    "status" => "open"
  })

{:ok, peluang_2} =
  Collaborations.create_opportunity(bagas, proyek_papan, %{
    "title" => "Pengembang antarmuka untuk dasbor",
    "description" =>
      "Membangun dasbor LiveView untuk menampilkan data sensor. Fokus pada grafik " <>
        "riwayat dan tabel yang tetap terbaca di layar kecil.",
    "role_title" => "Pengembang Elixir",
    "skills_needed" => "elixir, phoenix liveview, css",
    "commitment" => "Sekitar 10 jam per minggu",
    "status" => "open"
  })

{:ok, peluang_3} =
  Collaborations.create_opportunity(damar, proyek_ruang, %{
    "title" => "Penyunting naskah untuk buku foto",
    "description" =>
      "Menyunting 12 esai pendek pendamping foto. Naskah sudah tersedia dalam bentuk draf " <>
        "kasar dan perlu dirapikan tanpa kehilangan suara penulisnya.",
    "role_title" => "Penyunting",
    "skills_needed" => "penyuntingan, penulisan naratif",
    "commitment" => "Fleksibel",
    "status" => "open"
  })

# Lamaran kolaborasi
{:ok, lamaran_1} =
  Collaborations.apply(damar, peluang_1, %{
    "message" =>
      "Saya sudah lima tahun memotret arsip tekstil dan terbiasa dengan pencahayaan " <>
        "terkontrol. Bisa mulai minggu depan."
  })

{:ok, _lamaran_2} =
  Collaborations.apply(sinta, peluang_2, %{
    "message" =>
      "Saya desainer, bukan pengembang, tetapi sudah membangun dua dasbor LiveView untuk " <>
        "proyek internal. Bisa membantu bagian antarmuka dan pengujian aksesibilitas."
  })

{:ok, lamaran_3} =
  Collaborations.apply(soraya, peluang_3, %{
    "message" => "Saya menulis dan menyunting esai foto. Boleh lihat dua naskah contohnya?"
  })

{:ok, _} = Collaborations.accept_request(lamaran_1, nara)
{:ok, _} = Collaborations.reject_request(lamaran_3, damar)

# Percakapan
{:ok, percakapan_1} = Messaging.find_or_create_direct(nara, bagas)
{:ok, percakapan_2} = Messaging.find_or_create_direct(nara, sinta)
{:ok, percakapan_3} = Messaging.find_or_create_direct(bagas, sinta)

{:ok, _} =
  Messaging.send_message(bagas, percakapan_1, %{
    "body" => "Nara, sampul yang kamu unggah tadi bagus. Hurufnya pakai apa?"
  })

{:ok, _} =
  Messaging.send_message(nara, percakapan_1, %{
    "body" => "Terima kasih. Itu huruf serif dengan ketebalan sedang, saya sesuaikan manual."
  })

{:ok, pesan_terakhir} =
  Messaging.send_message(bagas, percakapan_1, %{
    "body" => "Boleh kirim berkas aslinya? Saya ingin lihat proporsi garisnya lebih dekat."
  })

{:ok, _} = Messaging.add_reaction(nara, pesan_terakhir, "👍")

{:ok, _} =
  Messaging.send_message(sinta, percakapan_2, %{
    "body" => "Uji kegunaan kemarin membuka banyak hal. Saya kirim ringkasannya nanti."
  })

{:ok, _} =
  Messaging.send_message(nara, percakapan_2, %{
    "body" => "Ditunggu. Bagian verifikasi nomor itu memang perlu dibongkar ulang."
  })

{:ok, _} =
  Messaging.send_message(sinta, percakapan_3, %{
    "body" => "Bagas, apakah dasbor kualitas udara masih menerima kontributor?"
  })

# Grup percakapan
{:ok, grup} = Messaging.create_group(bagas, "Tim Papan Kualitas Udara", [sinta.id, nara.id])

{:ok, _} =
  Messaging.send_message(bagas, grup, %{
    "body" => "Selamat datang. Minggu ini kita bereskan tampilan grafik riwayat dulu."
  })

{:ok, _} =
  Messaging.send_message(sinta, grup, %{
    "body" => "Siap. Saya sudah buat dua alternatif tata letak untuk layar kecil."
  })

# Notifikasi
{:ok, _} =
  Notifications.notify(nara.id, %{
    type: "new_follower",
    actor_id: soraya.id,
    subject_type: "user",
    subject_id: soraya.id,
    data: %{"username" => soraya.username}
  })

{:ok, _} =
  Notifications.notify(nara.id, %{
    type: "new_comment",
    actor_id: sinta.id,
    subject_type: "post",
    subject_id: post_sampul.id,
    data: %{
      "post_id" => post_sampul.id,
      "ringkas" => "Hurufnya cocok dengan kertas yang dipakai?"
    }
  })

{:ok, _} =
  Notifications.notify(nara.id, %{
    type: "collaboration_accepted",
    actor_id: damar.id,
    subject_type: "opportunity",
    subject_id: peluang_1.id,
    data: %{"judul" => "Fotografer untuk 80 motif tersisa"}
  })

{:ok, _} =
  Notifications.notify(bagas.id, %{
    type: "mention",
    actor_id: nara.id,
    subject_type: "post",
    subject_id: post_modul.id,
    data: %{"post_id" => post_modul.id, "ringkas" => "Merapikan satu modul"}
  })

# Laporan moderasi
{:ok, laporan_1} =
  Moderation.report(sinta, "post", post_migrasi.id, %{
    "reason" => "spam",
    "details" => "Judulnya berulang dan isinya mengarahkan ke tautan luar."
  })

{:ok, laporan_2} =
  Moderation.report(damar, "user", soraya.id, %{
    "reason" => "harassment",
    "details" => "Komentar pada salah satu karya terasa menyerang penulisnya."
  })

{:ok, _} = Moderation.mark_reviewing(laporan_2)

{:ok, _} =
  Moderation.report(nara, "comment", komentar_2.id, %{
    "reason" => "misinformation",
    "details" => "Klaim pada komentar tidak didukung sumber."
  })

{:ok, _} =
  Moderation.log(admin, "moderation.report_reviewed", "report", laporan_1.id, %{
    "catatan" => "Menunggu tanggapan penulis."
  })

# Preferensi dan pengaturan bawaan untuk seluruh akun
Enum.each(pengguna, fn user ->
  Profiles.ensure_settings(user)
  Notifications.ensure_preferences(user)
end)

IO.puts("""
Data contoh selesai dibuat.

Akun yang tersedia (kata sandi semua akun: #{dokumen})
  narapradipta  (Nara Pradipta)
  bagaspratama  (Bagas Pratama)
  sintalarasati (Sinta Larasati)
  damarwijaya   (Damar Wijaya)
  sorayahadi    (Soraya Hadi)
  adminruang    (Administrator, peran admin)

Masuk memakai nama pengguna atau alamat surel.
""")
