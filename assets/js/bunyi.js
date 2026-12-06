// Umpan bunyi untuk interaksi.
//
// Bunyi dibuat langsung dengan Web Audio API, bukan berkas audio. Alasannya:
// tidak ada permintaan jaringan tambahan, tidak ada aset yang harus diunduh,
// dan durasinya dapat disesuaikan tanpa alat penyunting audio.
//
// Prinsip yang dipegang:
//   * Volume rendah. Bunyi adalah penegas, bukan gangguan.
//   * Hanya berbunyi setelah pengguna berinteraksi, sesuai kebijakan autoplay.
//   * Dapat dimatikan, dan pilihan itu diingat antar kunjungan.
//   * Menghormati `prefers-reduced-motion` dengan durasi lebih pendek.

const KUNCI_SIMPAN = "rk:bunyi"

let konteks = null
let pasang = false

function mati() {
  try {
    return localStorage.getItem(KUNCI_SIMPAN) === "mati"
  } catch (_) {
    return false
  }
}

function aturMati(nilai) {
  try {
    localStorage.setItem(KUNCI_SIMPAN, nilai ? "mati" : "nyala")
  } catch (_) {}
  perbaruiTombol()
}

function ambilKonteks() {
  if (mati()) return null

  const AudioCtx = window.AudioContext || window.webkitAudioContext
  if (!AudioCtx) return null

  if (!konteks) konteks = new AudioCtx()
  if (konteks.state === "suspended") konteks.resume().catch(() => {})

  return konteks
}

function pendek() {
  return window.matchMedia("(prefers-reduced-motion: reduce)").matches
}

/**
 * Memainkan satu nada singkat.
 *
 * @param {AudioContext} ctx
 * @param {number} frekuensi awal
 * @param {number} frekuensi akhir
 * @param {number} mulai waktu mulai dalam detik, relatif terhadap sekarang
 * @param {number} durasi durasi dalam detik
 * @param {string} bentuk bentuk gelombang
 * @param {number} volume puncak volume
 */
function nada(ctx, frekuensi, frekuensiAkhir, mulai, durasi, bentuk, volume) {
  const osc = ctx.createOscillator()
  const gain = ctx.createGain()
  const t0 = ctx.currentTime + mulai
  const t1 = t0 + durasi

  osc.type = bentuk
  osc.frequency.setValueAtTime(frekuensi, t0)

  if (frekuensiAkhir && frekuensiAkhir !== frekuensi) {
    osc.frequency.exponentialRampToValueAtTime(frekuensiAkhir, t1)
  }

  // Amplop naik-turun singkat agar tidak ada klik di awal dan akhir nada.
  gain.gain.setValueAtTime(0.0001, t0)
  gain.gain.exponentialRampToValueAtTime(volume, t0 + Math.min(0.012, durasi / 3))
  gain.gain.exponentialRampToValueAtTime(0.0001, t1)

  osc.connect(gain)
  gain.connect(ctx.destination)
  osc.start(t0)
  osc.stop(t1 + 0.02)
}

const POLA = {
  suka: (ctx) => {
    nada(ctx, 587.33, 880, 0, 0.09, "sine", 0.07)
    nada(ctx, 880, 1174.66, 0.07, 0.1, "sine", 0.05)
  },
  batal: (ctx) => {
    nada(ctx, 523.25, 392, 0, 0.1, "sine", 0.05)
  },
  simpan: (ctx) => {
    nada(ctx, 784, 784, 0, 0.06, "triangle", 0.06)
    nada(ctx, 1046.5, 1046.5, 0.05, 0.07, "triangle", 0.045)
  },
  reaksi: (ctx) => {
    nada(ctx, 987.77, 1318.51, 0, 0.07, "sine", 0.06)
  },
  kirim: (ctx) => {
    nada(ctx, 320, 720, 0, 0.09, "sine", 0.05)
    nada(ctx, 720, 960, 0.08, 0.07, "sine", 0.035)
  },
  notifikasi: (ctx) => {
    nada(ctx, 880, 880, 0, 0.1, "sine", 0.06)
    nada(ctx, 1174.66, 1174.66, 0.11, 0.14, "sine", 0.05)
  },
  klik: (ctx) => {
    nada(ctx, 1400, 1200, 0, 0.03, "triangle", 0.025)
  },
  galat: (ctx) => {
    nada(ctx, 300, 220, 0, 0.14, "sawtooth", 0.04)
  },
}

/**
 * Memainkan bunyi berdasarkan nama pola. Nama yang tidak dikenal diabaikan.
 */
export function bunyi(nama) {
  const ctx = ambilKonteks()
  if (!ctx) return

  const pola = POLA[nama] || POLA.klik
  const skala = pendek() ? 0.6 : 1

  try {
    if (skala === 1) {
      pola(ctx)
    } else {
      // Durasi dipersingkat tanpa mengubah pola nada.
      nada(ctx, 880, 880, 0, 0.05, "sine", 0.04)
    }
  } catch (_) {
    // Peramban dapat menolak pemutaran; abaikan tanpa mengganggu interaksi.
  }
}

function perbaruiTombol() {
  document.querySelectorAll("[data-bunyi-toggle]").forEach((tombol) => {
    const aktif = !mati()
    tombol.setAttribute("aria-pressed", String(aktif))
    tombol.dataset.aktif = String(aktif)
    const label = aktif ? "Matikan bunyi antarmuka" : "Nyalakan bunyi antarmuka"
    tombol.setAttribute("aria-label", label)
    tombol.setAttribute("title", label)
  })
}

/**
 * Memasang satu pendengar klik untuk seluruh halaman.
 *
 * Pendekatan delegasi dipakai agar elemen yang dirender ulang LiveView tetap
 * berbunyi tanpa perlu memasang ulang pendengar.
 */
export function pasangUmpanBunyi() {
  if (pasang) {
    perbaruiTombol()
    return
  }

  pasang = true

  document.addEventListener(
    "click",
    (peristiwa) => {
      const pengalih = peristiwa.target.closest("[data-bunyi-toggle]")
      if (pengalih) {
        aturMati(!mati())
        if (!mati()) bunyi("klik")
        return
      }

      const pemicu = peristiwa.target.closest("[data-bunyi]")
      if (pemicu) bunyi(pemicu.dataset.bunyi)
    },
    true
  )

  // Perbarui status tombol setiap kali LiveView selesai menggambar ulang.
  window.addEventListener("phx:page-loading-stop", perbaruiTombol)
  document.addEventListener("DOMContentLoaded", perbaruiTombol)
  perbaruiTombol()
}

export function bunyiAktif() {
  return !mati()
}
