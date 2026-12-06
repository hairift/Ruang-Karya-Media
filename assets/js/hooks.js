// Hook LiveView untuk perilaku yang tidak dapat dicapai dengan CSS atau HEEx.
//
// Berkas ini sengaja kecil: sebagian besar interaksi sudah ditangani LiveView.
// Yang tersisa hanyalah hal yang memang hanya tersedia di peramban, yaitu papan
// klip, penggulungan otomatis, pratinjau berkas, penghitung karakter, dan bunyi
// umpan balik.

import {bunyi, pasangUmpanBunyi} from "./bunyi"

/**
 * Menyalin tautan ke papan klip lalu menampilkan pemberitahuan singkat.
 *
 * Dipicu oleh `push_event(socket, "salin_tautan", %{tautan: url})` dari server.
 * Pada perangkat sentuh yang mendukung Web Share API, lembar berbagi sistem
 * dipakai lebih dahulu karena di sanalah pengguna biasanya membagikan tautan.
 */
const SalinTautan = {
  mounted() {
    this.handleEvent("salin_tautan", ({tautan}) => this.bagikan(tautan))
  },
  bagikan(tautan) {
    const sentuh = window.matchMedia("(pointer: coarse)").matches

    if (sentuh && navigator.share) {
      navigator
        .share({title: document.title, url: tautan})
        .catch((galat) => {
          // Pengguna menutup lembar berbagi: bukan kesalahan.
          if (galat && galat.name === "AbortError") return
          salin(tautan)
        })
      return
    }

    salin(tautan)
  },
}

function salin(tautan) {
  const berhasil = () => {
    bunyi("simpan")
    tampilkanPesan("Tautan disalin ke papan klip.")
  }

  if (navigator.clipboard && window.isSecureContext) {
    navigator.clipboard.writeText(tautan).then(berhasil).catch(() => cadangan(tautan))
  } else {
    cadangan(tautan)
  }
}

// Cadangan untuk peramban tanpa izin papan klip: memakai kolom teks sementara.
function cadangan(teks) {
  const kolom = document.createElement("textarea")
  kolom.value = teks
  kolom.setAttribute("readonly", "")
  kolom.style.position = "fixed"
  kolom.style.opacity = "0"
  document.body.appendChild(kolom)
  kolom.select()

  try {
    document.execCommand("copy")
    tampilkanPesan("Tautan disalin ke papan klip.")
  } catch (_) {
    tampilkanPesan("Tidak dapat menyalin otomatis. Salin dari bilah alamat.")
  } finally {
    document.body.removeChild(kolom)
  }
}

export function tampilkanPesan(teks) {
  const lama = document.getElementById("rk-toast")
  if (lama) lama.remove()

  const kotak = document.createElement("div")
  kotak.id = "rk-toast"
  kotak.setAttribute("role", "status")
  kotak.textContent = teks
  kotak.style.cssText = [
    "position:fixed",
    "left:50%",
    "bottom:1.5rem",
    "transform:translateX(-50%)",
    "z-index:60",
    "padding:0.5rem 0.875rem",
    "border-radius:0.5rem",
    "font-size:0.8125rem",
    "background:var(--rk-ink)",
    "color:var(--rk-canvas)",
    "box-shadow:var(--rk-shadow-md)",
  ].join(";")

  document.body.appendChild(kotak)
  setTimeout(() => kotak.remove(), 2400)
}

/**
 * Menggulir kontainer ke bagian bawah setiap kali isinya bertambah.
 *
 * Dipakai pada percakapan agar pesan terbaru selalu terlihat, tanpa memaksa
 * gulir bila pengguna sedang membaca pesan lama.
 */
const GulirKeBawah = {
  mounted() {
    this.gulir(true)
    pasangUmpanBunyi()
  },
  updated() {
    this.gulir(false)
  },
  gulir(paksa) {
    const dekatBawah = this.el.scrollHeight - this.el.scrollTop - this.el.clientHeight < 160

    if (paksa || dekatBawah) {
      this.el.scrollTop = this.el.scrollHeight
    }
  },
}

/**
 * Menampilkan pratinjau gambar yang dipilih sebelum diunggah.
 *
 * Gambar dibaca dari berkas lokal sehingga pengguna melihat hasilnya tanpa
 * menunggu unggahan selesai. Pratinjau dibersihkan saat berkas berubah.
 */
const PratinjauGambar = {
  mounted() {
    this.wadah = document.getElementById(this.el.dataset.pratinjau)
    this.el.addEventListener("change", () => this.gambar())
    this.gambar()
  },
  destroyed() {
    this.bersihkan()
  },
  bersihkan() {
    if (!this.wadah) return
    this.wadah.querySelectorAll("img").forEach((img) => URL.revokeObjectURL(img.src))
    this.wadah.innerHTML = ""
  },
  gambar() {
    if (!this.wadah) return
    this.bersihkan()

    const berkas = Array.from(this.el.files || []).filter((f) => f.type.startsWith("image/"))
    this.wadah.hidden = berkas.length === 0

    berkas.slice(0, 6).forEach((berkas) => {
      const img = document.createElement("img")
      img.src = URL.createObjectURL(berkas)
      img.alt = ""
      img.className = "size-full object-cover"
      img.loading = "lazy"

      const bingkai = document.createElement("div")
      bingkai.className =
        "aspect-square overflow-hidden rounded-[var(--radius-field)] bg-surface-2"
      bingkai.appendChild(img)
      this.wadah.appendChild(bingkai)
    })
  },
}

/**
 * Menghitung sisa karakter pada kolom teks bertanda `data-hitung`.
 */
const HitungKarakter = {
  mounted() {
    this.keluaran = document.getElementById(this.el.dataset.hitung)
    this.el.addEventListener("input", () => this.hitung())
    this.hitung()
  },
  updated() {
    this.hitung()
  },
  hitung() {
    if (!this.keluaran) return
    const maks = Number(this.el.getAttribute("maxlength") || 0)
    const sisa = maks - this.el.value.length
    this.keluaran.textContent = maks
      ? `${this.el.value.length}/${maks}`
      : String(this.el.value.length)
    this.keluaran.dataset.penuh = sisa <= 0 ? "true" : "false"
  },
}

export default {SalinTautan, GulirKeBawah, PratinjauGambar, HitungKarakter}
