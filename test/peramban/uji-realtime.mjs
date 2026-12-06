// Uji waktu-nyata dengan dua peramban terpisah.
// Nara dan Bagas masuk dari konteks berbeda, lalu saling mengirim pesan.
// Setiap konteks diberi penanda di `window` agar bisa dibuktikan bahwa
// halaman tidak pernah dimuat ulang selama pengujian.
import { chromium } from "playwright"

const AKAR = "http://localhost:4000"
const OUT = ".local/tangkapan"
const CONV = "/messages/1"

const hasil = []
const catat = (nama, lulus, keterangan = "") => {
  hasil.push({ nama, lulus, keterangan })
  console.log(`${lulus ? "LULUS" : "GAGAL"}  ${nama}${keterangan ? "  — " + keterangan : ""}`)
}

async function masuk(browser, email) {
  const ctx = await browser.newContext({ viewport: { width: 1280, height: 900 } })
  const page = await ctx.newPage()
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

// Penanda bertahan hanya bila halaman tidak dimuat ulang.
await nara.page.goto(`${AKAR}${CONV}`, { waitUntil: "networkidle" })
await bagas.page.goto(`${AKAR}${CONV}`, { waitUntil: "networkidle" })
await nara.page.evaluate(() => (window.__tanpaMuatUlang = "nara"))
await bagas.page.evaluate(() => (window.__tanpaMuatUlang = "bagas"))

const cap = Date.now().toString().slice(-6)
const pesanNara = `Uji waktu-nyata dari Nara ${cap}`
const pesanBagas = `Balasan waktu-nyata dari Bagas ${cap}`

// ---- 1. Nara mengirim pesan, Bagas harus menerimanya tanpa memuat ulang.
await nara.page.fill('textarea[name="message[body]"], input[name="message[body]"]', pesanNara)
await nara.page.click('#pesan_form button[type="submit"]')

let diterimaBagas = false
try {
  await bagas.page.waitForFunction(
    (teks) => document.body.innerText.includes(teks),
    pesanNara,
    { timeout: 8000 }
  )
  diterimaBagas = true
} catch (_) {}
catat("Pesan Nara muncul di layar Bagas tanpa muat ulang", diterimaBagas)

const bagasTanpaMuatUlang = await bagas.page.evaluate(() => window.__tanpaMuatUlang === "bagas")
catat("Halaman Bagas tidak dimuat ulang", bagasTanpaMuatUlang)

// ---- 2. Bagas membalas, Nara harus menerimanya.
await bagas.page.fill('textarea[name="message[body]"], input[name="message[body]"]', pesanBagas)
await bagas.page.click('#pesan_form button[type="submit"]')

let diterimaNara = false
try {
  await nara.page.waitForFunction(
    (teks) => document.body.innerText.includes(teks),
    pesanBagas,
    { timeout: 8000 }
  )
  diterimaNara = true
} catch (_) {}
catat("Balasan Bagas muncul di layar Nara tanpa muat ulang", diterimaNara)

const naraTanpaMuatUlang = await nara.page.evaluate(() => window.__tanpaMuatUlang === "nara")
catat("Halaman Nara tidak dimuat ulang", naraTanpaMuatUlang)

// ---- 3. Indikator mengetik.
await bagas.page.fill('textarea[name="message[body]"], input[name="message[body]"]', "sedang menulis")
await bagas.page.waitForTimeout(600)
let adaMengetik = false
try {
  await nara.page.waitForFunction(
    () => /mengetik|menulis/i.test(document.body.innerText),
    null,
    { timeout: 5000 }
  )
  adaMengetik = true
} catch (_) {}
catat("Indikator mengetik terlihat oleh lawan bicara", adaMengetik)
await bagas.page.fill('textarea[name="message[body]"], input[name="message[body]"]', "")

await nara.page.screenshot({ path: `${OUT}/realtime-pesan-nara.png` })
await bagas.page.screenshot({ path: `${OUT}/realtime-pesan-bagas.png` })

// ---- 4. Suka postingan Bagas: status berubah langsung, lencana Bagas ikut naik.
// Bagas sengaja dibiarkan di halaman umpan (bukan halaman notifikasi) untuk
// membuktikan lencana ikut berubah di halaman mana pun.
await bagas.page.goto(`${AKAR}/feed`, { waitUntil: "networkidle" })
await bagas.page.evaluate(() => (window.__tanpaMuatUlang = "bagas"))
await bagas.page.waitForTimeout(800)

const bacaLencana = async (page) =>
  page.evaluate(() => {
    const tautan = document.querySelector('a[href="/notifications"]')
    if (!tautan) return -1
    const angka = tautan.innerText.match(/\d+/)
    return angka ? Number(angka[0]) : 0
  })

const lencanaAwal = await bacaLencana(bagas.page)

// Bagas menerbitkan karya baru lewat antarmuka. Notifikasi hanya dibuat sekali
// untuk satu kombinasi pelaku, sasaran, dan jenis, sehingga pengujian butuh
// sasaran yang benar-benar baru setiap kali dijalankan.
await bagas.page.goto(`${AKAR}/posts/new`, { waitUntil: "networkidle" })
await bagas.page.waitForTimeout(600)
await bagas.page.fill(
  'textarea[name="post[body]"], input[name="post[body]"]',
  `PENANDA-UJI-${cap} Catatan teknis singkat untuk pengujian waktu-nyata.`
)
await bagas.page.click('form[phx-submit="simpan"] button[value="terbitkan"]')
await bagas.page.waitForTimeout(3000)
catat("Bagas dapat menerbitkan karya baru", !bagas.page.url().includes("/posts/new"), bagas.page.url())

// Penanda dipasang ulang setelah navigasi terakhir Bagas, agar pemeriksaan
// "tanpa muat ulang" berikutnya hanya mengukur kejadian setelah titik ini.
await bagas.page.evaluate(() => (window.__tanpaMuatUlang = "bagas"))

// Nara membuka umpan "Terbaru" agar karya yang baru terbit pasti terlihat.
await nara.page.goto(`${AKAR}/feed?tab=terbaru`, { waitUntil: "networkidle" })
await nara.page.waitForTimeout(1200)
await nara.page.evaluate(() => (window.__tanpaMuatUlang = "nara"))

// Postingan uji baru dibuat oleh Bagas lewat skrip persiapan sehingga
// notifikasi yang timbul benar-benar baru setiap kali pengujian dijalankan.
const kartuBagas = nara.page
  .locator("article")
  .filter({ hasText: `PENANDA-UJI-${cap}` })
  .first()
catat("Karya baru Bagas tampil di umpan Nara", (await kartuBagas.count()) > 0)
const tombolSuka = kartuBagas.locator('button[phx-click="like"]').first()

// Pastikan keadaan awal belum disukai agar pengujian dapat diulang.
if ((await tombolSuka.getAttribute("aria-pressed")) === "true") {
  await tombolSuka.click()
  await nara.page.waitForTimeout(800)
}
const sukaAwal = await tombolSuka.getAttribute("aria-pressed")
await tombolSuka.click()
await nara.page.waitForTimeout(900)
const sukaAkhir = await tombolSuka.getAttribute("aria-pressed")
catat(
  "Status tombol suka berubah tanpa muat ulang",
  sukaAwal === "false" && sukaAkhir === "true",
  `${sukaAwal} -> ${sukaAkhir}`
)
catat(
  "Umpan tidak dimuat ulang saat menyukai",
  await nara.page.evaluate(() => window.__tanpaMuatUlang === "nara")
)

// ---- 5. Simpan (bookmark) langsung berubah.
const tombolSimpan = kartuBagas.locator('button[phx-click="bookmark"]').first()
const simpanAwal = await tombolSimpan.getAttribute("aria-pressed")
await tombolSimpan.click()
await nara.page.waitForTimeout(900)
const simpanAkhir = await tombolSimpan.getAttribute("aria-pressed")
catat(
  "Tombol simpan berubah tanpa muat ulang",
  simpanAwal === "false" && simpanAkhir === "true",
  `${simpanAwal} -> ${simpanAkhir}`
)

// ---- 5b. Lencana notifikasi Bagas naik tanpa muat ulang.
let lencanaAkhir = lencanaAwal
try {
  await bagas.page.waitForFunction(
    (awal) => {
      const t = document.querySelector('a[href="/notifications"]')
      if (!t) return false
      const n = t.innerText.match(/\d+/)
      return (n ? Number(n[0]) : 0) > awal
    },
    lencanaAwal,
    { timeout: 8000 }
  )
  lencanaAkhir = await bacaLencana(bagas.page)
} catch (_) {}
catat(
  "Lencana notifikasi bertambah tanpa muat ulang",
  lencanaAkhir > lencanaAwal,
  `${lencanaAwal} -> ${lencanaAkhir}`
)
catat(
  "Halaman Bagas tidak dimuat ulang saat notifikasi tiba",
  await bagas.page.evaluate(() => window.__tanpaMuatUlang === "bagas")
)

await bagas.page.screenshot({ path: `${OUT}/realtime-notifikasi-bagas.png` })
await nara.page.screenshot({ path: `${OUT}/realtime-umpan-nara.png` })

// ---- 6. Bagikan: harus muncul pemberitahuan bahwa tautan tersalin.
const tombolBagikan = nara.page.locator('button[aria-label*="Bagikan" i]').first()
let adaToastBagikan = false
try {
  await tombolBagikan.click()
  await nara.page.waitForTimeout(900)
  adaToastBagikan = await nara.page.evaluate(() =>
    /tersalin|disalin|bagikan|tautan/i.test(document.body.innerText)
  )
} catch (_) {}
catat("Tombol bagikan memberi umpan balik", adaToastBagikan)

// ---- 7. Pengalih bunyi bertahan setelah muat ulang.
const tombolBunyi = nara.page.locator("[data-bunyi-toggle]").first()
let bunyiAwal = null
let bunyiAkhir = null
try {
  bunyiAwal = await tombolBunyi.getAttribute("aria-pressed")
  await tombolBunyi.click()
  await nara.page.waitForTimeout(400)
  bunyiAkhir = await tombolBunyi.getAttribute("aria-pressed")
  await nara.page.reload({ waitUntil: "networkidle" })
  await nara.page.waitForTimeout(700)
  const setelahMuatUlang = await nara.page
    .locator("[data-bunyi-toggle]")
    .first()
    .getAttribute("aria-pressed")
  catat(
    "Preferensi bunyi tersimpan setelah muat ulang",
    setelahMuatUlang === bunyiAkhir && bunyiAwal !== bunyiAkhir,
    `${bunyiAwal} -> ${bunyiAkhir} -> ${setelahMuatUlang}`
  )
} catch (e) {
  catat("Preferensi bunyi tersimpan setelah muat ulang", false, String(e).slice(0, 80))
}

// ---- 8. Pengalih tema di halaman muka (tanpa LiveView) harus bekerja.
const tamu = await browser.newContext({ viewport: { width: 1280, height: 900 } })
const halTamu = await tamu.newPage()
await halTamu.goto(`${AKAR}/`, { waitUntil: "networkidle" })
const temaAwal = await halTamu.evaluate(() => document.documentElement.getAttribute("data-theme"))
await halTamu.click('[data-phx-theme="dark"]')
await halTamu.waitForTimeout(400)
const temaGelap = await halTamu.evaluate(() => document.documentElement.getAttribute("data-theme"))
await halTamu.click('[data-phx-theme="light"]')
await halTamu.waitForTimeout(400)
const temaTerang = await halTamu.evaluate(() => document.documentElement.getAttribute("data-theme"))
catat(
  "Halaman muka dapat berganti tema tanpa LiveView",
  temaGelap === "dark" && temaTerang === "light",
  `${temaAwal} -> ${temaGelap} -> ${temaTerang}`
)
await tamu.close()

const jumlahGagal = hasil.filter((h) => !h.lulus).length
console.log(`\nRINGKASAN: ${hasil.length - jumlahGagal}/${hasil.length} lulus`)

await browser.close()
process.exit(jumlahGagal === 0 ? 0 : 1)
