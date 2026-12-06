// Uji unggah berkas: foto profil, gambar lampiran pesan, dan dokumen.
import { chromium } from "playwright"

const AKAR = "http://localhost:4000"
const OUT = ".local/tangkapan"

const hasil = []
const catat = (nama, lulus, keterangan = "") => {
  hasil.push({ nama, lulus })
  console.log(`${lulus ? "LULUS" : "GAGAL"}  ${nama}${keterangan ? "  — " + keterangan : ""}`)
}

async function masuk(browser, email) {
  const ctx = await browser.newContext({ viewport: { width: 1280, height: 900 } })
  const page = await ctx.newPage()
  page.on("pageerror", (e) => console.log("GALAT JS:", String(e).slice(0, 200)))
  await page.goto(`${AKAR}/users/log-in`, { waitUntil: "networkidle" })
  await page.fill('input[name="user[email]"]', email)
  await page.fill('input[name="user[password]"]', "Kata-sandi-panjang-123")
  await page.click('form button[type="submit"]')
  await page.waitForTimeout(2000)
  return { ctx, page }
}

const browser = await chromium.launch()
const nara = await masuk(browser, "nara@ruangkarya.id")
const bagas = await masuk(browser, "bagas@ruangkarya.id")

// ---- 1. Unggah foto profil.
await nara.page.goto(`${AKAR}/profile/edit`, { waitUntil: "networkidle" })
await nara.page.waitForTimeout(600)

const inputAvatar = nara.page.locator('form#gambar_form input[type="file"]').first()
catat("Kolom unggah foto profil ada di dalam formulir", (await inputAvatar.count()) > 0)

await inputAvatar.setInputFiles(".local/uji-avatar.png")
await nara.page.waitForTimeout(3500)

const teksHalaman = await nara.page.evaluate(() => document.body.innerText)
const adaKonfirmasi = /diperbarui|tersimpan|berhasil/i.test(teksHalaman)
catat("Unggah foto profil memberi konfirmasi", adaKonfirmasi)

// Avatar pada navigasi harus memakai berkas unggahan, bukan inisial.
const avatarNav = await nara.page.evaluate(() => {
  const gambar = [...document.querySelectorAll("img")].filter((i) =>
    /\/uploads\//.test(i.getAttribute("src") || "")
  )
  return gambar.map((i) => ({ src: i.getAttribute("src"), lebar: i.naturalWidth }))
})
catat(
  "Foto profil baru tampil di navigasi",
  avatarNav.length > 0 && avatarNav[0].lebar > 0,
  avatarNav[0] ? `${avatarNav[0].src} (${avatarNav[0].lebar}px)` : "tidak ada gambar unggahan"
)
await nara.page.screenshot({ path: `${OUT}/uji-unggah-avatar.png` })

// ---- 2. Kirim gambar sebagai lampiran pesan.
await bagas.page.goto(`${AKAR}/messages/1`, { waitUntil: "networkidle" })
await nara.page.goto(`${AKAR}/messages/1`, { waitUntil: "networkidle" })
await nara.page.waitForTimeout(800)

const inputLampiran = nara.page.locator('#pesan_form input[type="file"]').first()
catat("Kolom lampiran pesan tersedia", (await inputLampiran.count()) > 0)

await inputLampiran.setInputFiles(".local/uji-lampiran.png")
await nara.page.waitForTimeout(2500)

const pratinjau = await nara.page.evaluate(() =>
  /lampiran|terlampir|uji-lampiran/i.test(document.body.innerText)
)
catat("Berkas terpilih tampil sebagai pratinjau", pratinjau)

await nara.page.fill('textarea[name="message[body]"]', "Lampiran gambar untuk uji")
await nara.page.click('#pesan_form button[type="submit"]')
await nara.page.waitForTimeout(3000)

const gambarPesan = await nara.page.evaluate(() =>
  [...document.querySelectorAll("img")]
    .filter((i) => /\/uploads\//.test(i.getAttribute("src") || ""))
    .map((i) => ({ src: i.getAttribute("src"), lebar: i.naturalWidth }))
)
catat(
  "Gambar terkirim, tampil, dan benar-benar termuat",
  gambarPesan.length > 0 && gambarPesan.every((g) => g.lebar > 0),
  gambarPesan.map((g) => `${g.lebar}px`).join(", ")
)

let diterimaBagas = false
try {
  await bagas.page.waitForFunction(
    () =>
      [...document.querySelectorAll("img")].some(
        (i) => /\/uploads\//.test(i.getAttribute("src") || "") && i.naturalWidth > 0
      ),
    null,
    { timeout: 8000 }
  )
  diterimaBagas = true
} catch (_) {}
catat("Gambar sampai ke lawan bicara tanpa muat ulang", diterimaBagas)

// ---- 3. Kirim dokumen (PDF).
await nara.page.locator('#pesan_form input[type="file"]').first().setInputFiles(".local/uji-dokumen.pdf")
await nara.page.waitForTimeout(2500)
await nara.page.fill('textarea[name="message[body]"]', "Dokumen PDF untuk uji")
await nara.page.click('#pesan_form button[type="submit"]')
await nara.page.waitForTimeout(3000)

const adaTautanUnduh = await nara.page.evaluate(() =>
  [...document.querySelectorAll("a[download]")].some((a) =>
    /pdf/i.test(a.getAttribute("download") || "")
  )
)
catat("Dokumen tampil dengan tautan unduh", adaTautanUnduh)

await nara.page.screenshot({ path: `${OUT}/uji-unggah-pesan.png` })
await bagas.page.screenshot({ path: `${OUT}/uji-terima-lampiran.png` })

// ---- 4. Bunyi antarmuka benar-benar dibunyikan (AudioContext dibuat).
await nara.page.goto(`${AKAR}/feed`, { waitUntil: "networkidle" })
await nara.page.waitForTimeout(800)
await nara.page.evaluate(() => {
  window.__bunyiDibuat = 0
  const Asli = window.AudioContext || window.webkitAudioContext
  window.AudioContext = class extends Asli {
    constructor(...args) {
      super(...args)
      window.__bunyiDibuat += 1
    }
  }
})
const tombolSukaBunyi = nara.page.locator('button[data-bunyi="suka"], button[data-bunyi="batal"]').first()
if ((await tombolSukaBunyi.count()) > 0) {
  await tombolSukaBunyi.click()
  await nara.page.waitForTimeout(700)
}
const jumlahBunyi = await nara.page.evaluate(() => window.__bunyiDibuat)
catat("Klik tombol suka membunyikan umpan suara", jumlahBunyi > 0, `AudioContext dibuat ${jumlahBunyi}x`)

const jumlahGagal = hasil.filter((h) => !h.lulus).length
console.log(`\nRINGKASAN: ${hasil.length - jumlahGagal}/${hasil.length} lulus`)
await browser.close()
process.exit(jumlahGagal === 0 ? 0 : 1)
