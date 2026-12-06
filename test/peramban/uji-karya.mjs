import { chromium } from "playwright"
const AKAR = "http://localhost:4000"
const hasil = []
const catat = (n, l, k = "") => { hasil.push(l); console.log(`${l ? "LULUS" : "GAGAL"}  ${n}${k ? "  — " + k : ""}`) }

const b = await chromium.launch()
const ctx = await b.newContext({ viewport: { width: 1280, height: 1000 } })
const p = await ctx.newPage()
p.on("pageerror", (e) => console.log("GALAT JS:", String(e).slice(0, 200)))
await p.goto(`${AKAR}/users/log-in`, { waitUntil: "networkidle" })
await p.fill('input[name="user[email]"]', "sinta@ruangkarya.id")
await p.fill('input[name="user[password]"]', "Kata-sandi-panjang-123")
await p.click('form button[type="submit"]')
await p.waitForTimeout(2000)

// --- Buat karya dengan gambar
await p.goto(`${AKAR}/posts/new`, { waitUntil: "networkidle" })
await p.waitForTimeout(800)
const cap = Date.now().toString().slice(-6)
const isi = `KARYA-UJI-${cap} Catatan proses singkat untuk pengujian unggah gambar.`
await p.fill('textarea[name="post[body]"], input[name="post[body]"]', isi)
await p.locator('input[type="file"]').first().setInputFiles(".local/uji-lampiran.png")
await p.waitForTimeout(1500)
await p.click('form[phx-submit="simpan"] button[value="terbitkan"]')
await p.waitForTimeout(4000)
catat("Karya baru dengan gambar terbit", !p.url().includes("/posts/new"), p.url())

await p.goto(`${AKAR}/feed`, { waitUntil: "networkidle" })
await p.waitForTimeout(1200)
const kartu = p.locator("article").filter({ hasText: `KARYA-UJI-${cap}` }).first()
const ada = await kartu.count()
catat("Karya baru tampil di umpan", ada > 0)
if (ada > 0) {
  const gambar = await kartu.evaluate((el) =>
    [...el.querySelectorAll("img")].map((i) => ({ src: i.getAttribute("src"), w: i.naturalWidth }))
  )
  const termuat = gambar.filter((g) => /\/uploads\//.test(g.src) && g.w > 0)
  catat("Gambar karya benar-benar termuat", termuat.length > 0, termuat.map((g) => `${g.w}px`).join(", "))
}

// --- Buat proyek dengan sampul
await p.goto(`${AKAR}/projects/new`, { waitUntil: "networkidle" })
await p.waitForTimeout(800)
await p.fill('input[name="project[title]"]', `PROYEK-UJI-${cap}`)
await p.fill('input[name="project[summary]"], textarea[name="project[summary]"]', "Ringkasan proyek untuk pengujian unggah sampul.")
const area = p.locator('textarea[name="project[description]"]')
if (await area.count()) await area.fill("Deskripsi proyek untuk pengujian.")
await p.locator('input[type="file"]').first().setInputFiles(".local/uji-lampiran.png")
await p.waitForTimeout(1500)
await p.click('form[phx-submit="simpan"] button[type="submit"]')
await p.waitForTimeout(4000)
catat("Proyek baru dengan sampul tersimpan", !p.url().includes("/projects/new"), p.url())

const gagal = hasil.filter((x) => !x).length
console.log(`\nRINGKASAN: ${hasil.length - gagal}/${hasil.length} lulus`)
await b.close()
process.exit(gagal === 0 ? 0 : 1)
