// Pengalih tema terang, gelap, dan mengikuti sistem.
//
// Ditulis sebagai skrip biasa, bukan hook LiveView, karena halaman muka dan
// halaman autentikasi dirender controller dan tidak memiliki soket LiveView.
// Dengan cara ini pengalih tema bekerja di seluruh halaman tanpa kecuali.
//
// Nilai awal sudah diterapkan oleh skrip kecil di <head> agar tidak terjadi
// kedipan warna sebelum berkas ini dimuat. Modul ini yang menangani interaksi.

const KUNCI = "rk:tema"

function sistem() {
  return window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light"
}

function tersimpan() {
  try {
    return localStorage.getItem(KUNCI) || "system"
  } catch (_) {
    return "system"
  }
}

function perbaruiTombol(pilihan) {
  document.querySelectorAll("[data-tema-pilihan]").forEach((tombol) => {
    tombol.setAttribute("aria-pressed", String(tombol.dataset.temaPilihan === pilihan))
  })
}

/**
 * Menerapkan tema dan menyimpannya.
 *
 * @param {"light"|"dark"|"system"} tema
 */
export function terapkanTema(tema) {
  const akhir = tema === "system" ? sistem() : tema

  document.documentElement.setAttribute("data-theme", akhir)
  document.documentElement.setAttribute("data-theme-source", tema)

  try {
    localStorage.setItem(KUNCI, tema)
  } catch (_) {}

  perbaruiTombol(tema)
}

export function pasangPengalihTema() {
  perbaruiTombol(tersimpan())

  document.addEventListener(
    "click",
    (peristiwa) => {
      const tombol = peristiwa.target.closest("[data-phx-theme]")
      if (!tombol) return

      peristiwa.preventDefault()
      terapkanTema(tombol.dataset.phxTheme)
    },
    true
  )

  // Tetap dukung pemanggilan lewat `phx:set-theme` dari komponen lama.
  window.addEventListener("phx:set-theme", (peristiwa) => {
    const tema = peristiwa.target.dataset.phxTheme
    if (tema) terapkanTema(tema)
  })

  // Ikuti perubahan tema sistem selama pengguna memilih "system".
  window.matchMedia("(prefers-color-scheme: dark)").addEventListener("change", () => {
    if (tersimpan() === "system") terapkanTema("system")
  })

  // LiveView mengganti sebagian DOM, jadi status tombol perlu disegarkan.
  window.addEventListener("phx:page-loading-stop", () => perbaruiTombol(tersimpan()))
}
