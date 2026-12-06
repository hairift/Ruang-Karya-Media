// Mengambil tangkapan layar dokumentasi dari aplikasi yang benar-benar berjalan.
// Setiap gambar diambil setelah halaman selesai dimuat agar tampilan sesuai
// dengan keadaan sebenarnya, bukan hasil render sementara.
import { chromium } from "playwright"

const AKAR = "http://localhost:4000"
const OUT = "docs/screenshots"
const DOKUMEN = "Kata-sandi-panjang-123"

const b = await chromium.launch()

async function sesi({ email = null, lebar = 1440, tinggi = 950, tema = "light" } = {}) {
  const ctx = await b.newContext({
    viewport: { width: lebar, height: tinggi },
    colorScheme: tema,
    deviceScaleFactor: 1
  })
  const p = await ctx.newPage()
  await p.addInitScript((t) => {
    try {
      localStorage.setItem("rk:tema", t)
    } catch (_) {}
  }, tema)
  if (email) {
    await p.goto(`${AKAR}/users/log-in`, { waitUntil: "load", timeout: 60000 })
    await p.fill('input[name="user[email]"]', email)
    await p.fill('input[name="user[password]"]', DOKUMEN)
    await p.click('form button[type="submit"]')
    await p.waitForTimeout(2000)
  }
  return { ctx, p }
}

async function potret(p, jalur, nama, tunggu = 1200) {
  await p.goto(`${AKAR}${jalur}`, { waitUntil: "load", timeout: 60000 })
  await p.waitForTimeout(tunggu)
  await p.screenshot({ path: `${OUT}/${nama}.png` })
  console.log("ok", nama, "←", jalur)
}

// ---------- Pengunjung (belum masuk) ----------
{
  const { ctx, p } = await sesi()
  await potret(p, "/", "beranda")
  await potret(p, "/", "beranda-publik")
  await p.evaluate(() => document.documentElement.setAttribute("data-theme", "dark"))
  await p.waitForTimeout(600)
  await p.screenshot({ path: `${OUT}/beranda-gelap.png` })
  console.log("ok beranda-gelap")
  await potret(p, "/explore", "jelajah-tamu")
  await potret(p, "/users/log-in", "masuk")
  await potret(p, "/users/register", "daftar")
  await potret(p, "/about", "tentang")
  await p.evaluate(() => document.documentElement.setAttribute("data-theme", "dark"))
  await p.waitForTimeout(600)
  await p.screenshot({ path: `${OUT}/tentang-gelap.png` })
  console.log("ok tentang-gelap")
  await ctx.close()
}

// ---------- Anggota: Nara ----------
{
  const { ctx, p } = await sesi({ email: "nara@ruangkarya.id" })
  await potret(p, "/feed", "umpan")
  await potret(p, "/explore", "jelajah")
  await potret(p, "/projects", "proyek")
  await potret(p, "/projects/katalog-visual-arsip-batik-tnvac7", "proyek-detail")
  await potret(p, "/collaborations", "kolaborasi")
  await potret(p, "/feedback", "umpan-balik")
  await potret(p, "/posts/1", "postingan-detail")
  await potret(p, "/posts/new", "postingan-baru")
  await potret(p, "/u/narapradipta", "profil")
  await potret(p, "/profile/edit", "profil-sunting")
  await potret(p, "/messages", "pesan")
  await potret(p, "/messages/1", "percakapan")
  await potret(p, "/notifications", "notifikasi")
  await potret(p, "/bookmarks", "simpanan")
  await potret(p, "/settings", "pengaturan")
  await potret(p, "/search?q=tipografi", "pencarian")
  await potret(p, "/tags/tipografi", "tagar")
  await ctx.close()
}

// ---------- Administrator ----------
{
  const { ctx, p } = await sesi({ email: "admin@ruangkarya.id" })
  await potret(p, "/admin", "admin-dasbor")
  await potret(p, "/admin/reports", "admin-laporan")
  await potret(p, "/admin/users", "admin-pengguna")
  await potret(p, "/admin/content", "admin-konten")
  await potret(p, "/admin/audit", "admin-audit")
  await ctx.close()
}

// ---------- Tampilan seluler ----------
{
  const { ctx, p } = await sesi({ email: "nara@ruangkarya.id", lebar: 390, tinggi: 844 })
  await potret(p, "/feed", "seluler-beranda")
  await potret(p, "/messages/1", "seluler-pesan")
  await ctx.close()
}

await b.close()
console.log("selesai")
