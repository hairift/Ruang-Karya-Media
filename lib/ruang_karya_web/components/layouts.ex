defmodule RuangKaryaWeb.Layouts do
  @moduledoc """
  Tata letak halaman RUANGKARYA.

  Tersedia dua tata letak: `app/1` untuk halaman di dalam aplikasi dengan
  navigasi samping, dan `publik/1` untuk halaman yang dapat diakses tanpa
  masuk. Keduanya berbagi komponen pesan kilat dan pengalih tema.
  """

  use RuangKaryaWeb, :html

  import RuangKaryaWeb.Components.UI, only: [avatar: 1]

  embed_templates "layouts/*"

  @navigasi_utama [
    {:beranda, "Beranda", "/feed", "home"},
    {:jelajah, "Jelajah", "/explore", "compass"},
    {:proyek, "Proyek", "/projects", "folder-open"},
    {:kolaborasi, "Kolaborasi", "/collaborations", "handshake"}
  ]

  @navigasi_pribadi [
    {:pesan, "Pesan", "/messages", "mail"},
    {:notifikasi, "Notifikasi", "/notifications", "bell"},
    {:simpanan, "Simpanan", "/bookmarks", "bookmark"}
  ]

  attr :flash, :map, required: true
  attr :current_scope, :map, default: nil
  attr :halaman_aktif, :atom, default: nil
  attr :judul_halaman, :string, default: nil
  attr :lebar, :string, values: ~w(sempit lebar penuh), default: "sempit"
  attr :jumlah_notifikasi, :integer, default: 0
  attr :jumlah_pesan, :integer, default: 0
  slot :inner_block, required: true
  slot :rail

  @doc "Tata letak utama aplikasi dengan navigasi samping dan navigasi bawah."
  def app(assigns) do
    assigns =
      assigns
      |> assign(:pengguna, assigns.current_scope && assigns.current_scope.user)
      |> assign(:jumlah_notifikasi, assigns[:jumlah_notifikasi] || 0)
      |> assign(:jumlah_pesan, assigns[:jumlah_pesan] || 0)
      |> assign(:navigasi_utama, @navigasi_utama)
      |> assign(:navigasi_pribadi, @navigasi_pribadi)

    ~H"""
    <div class="min-h-dvh lg:grid lg:grid-cols-[16.5rem_minmax(0,1fr)]">
      <aside class="sticky top-0 hidden h-dvh flex-col border-r border-line bg-surface/70 px-3 py-5 lg:flex">
        <.logo />

        <nav class="mt-6 flex flex-col gap-0.5" aria-label="Navigasi utama">
          <.tautan_nav
            :for={{kunci, label, path, ikon} <- @navigasi_utama}
            kunci={kunci}
            label={label}
            path={path}
            ikon={ikon}
            aktif={@halaman_aktif}
          />
        </nav>

        <hr class="my-4 rk-rule" />

        <nav class="flex flex-col gap-0.5" aria-label="Navigasi pribadi">
          <.tautan_nav
            :for={{kunci, label, path, ikon} <- @navigasi_pribadi}
            kunci={kunci}
            label={label}
            path={path}
            ikon={ikon}
            aktif={@halaman_aktif}
            lencana={lencana_untuk(kunci, @jumlah_notifikasi, @jumlah_pesan)}
          />
        </nav>

        <div class="mt-auto flex flex-col gap-3 pt-6">
          <.tombol_tema />
          <.menu_pengguna :if={@pengguna} pengguna={@pengguna} />
        </div>
      </aside>

      <div class="flex min-h-dvh flex-col">
        <header class="sticky top-0 z-30 flex items-center gap-3 border-b border-line bg-canvas/90 px-4 py-3 backdrop-blur lg:hidden">
          <.logo kompak />
          <div class="ml-auto flex items-center gap-1">
            <.link navigate={~p"/search"} class="rk-btn rk-btn-ghost rk-btn-icon" aria-label="Cari">
              <RuangKaryaWeb.Components.Icon.icon name="search" class="size-5" />
            </.link>
            <.link
              navigate={~p"/notifications"}
              class="rk-btn rk-btn-ghost rk-btn-icon relative"
              aria-label={"Notifikasi" <> if(@jumlah_notifikasi > 0, do: " (#{@jumlah_notifikasi} belum dibaca)", else: "")}
            >
              <RuangKaryaWeb.Components.Icon.icon name="bell" class="size-5" />
              <span
                :if={@jumlah_notifikasi > 0}
                class="absolute right-1 top-1 flex size-4 items-center justify-center rounded-full bg-[var(--rk-danger)] text-[0.5625rem] font-bold text-white"
              >
                {min(@jumlah_notifikasi, 9)}
              </span>
            </.link>
          </div>
        </header>

        <main id="konten-utama" class="flex-1 px-4 pb-24 pt-5 sm:px-6 lg:px-8 lg:pb-10 lg:pt-8">
          <div class={[
            "mx-auto w-full",
            @lebar == "sempit" && "max-w-2xl",
            @lebar == "lebar" && "max-w-5xl",
            @lebar == "penuh" && "max-w-7xl"
          ]}>
            <h1 :if={@judul_halaman} class="sr-only">{@judul_halaman}</h1>
            {render_slot(@inner_block)}
          </div>
        </main>

        <nav
          class="fixed inset-x-0 bottom-0 z-30 flex items-center justify-around border-t border-line bg-surface px-2 pb-[env(safe-area-inset-bottom)] pt-1.5 lg:hidden"
          aria-label="Navigasi bawah"
        >
          <.tautan_bawah
            kunci={:beranda}
            path={~p"/feed"}
            label="Beranda"
            ikon="home"
            aktif={@halaman_aktif}
          />
          <.tautan_bawah
            kunci={:jelajah}
            path={~p"/explore"}
            label="Jelajah"
            ikon="compass"
            aktif={@halaman_aktif}
          />

          <.link
            navigate={~p"/posts/new"}
            class="mx-1 flex size-11 -translate-y-2 items-center justify-center rounded-full bg-accent text-[var(--rk-accent-ink)] shadow-[var(--rk-shadow-md)]"
            aria-label="Buat postingan baru"
          >
            <RuangKaryaWeb.Components.Icon.icon name="plus" class="size-5" />
          </.link>

          <.tautan_bawah
            kunci={:pesan}
            path={~p"/messages"}
            label="Pesan"
            ikon="mail"
            aktif={@halaman_aktif}
            lencana={@jumlah_pesan}
          />
          <.tautan_bawah
            :if={@pengguna}
            kunci={:profil}
            path={~p"/u/#{@pengguna.username}"}
            label="Profil"
            ikon="user"
            aktif={@halaman_aktif}
          />
        </nav>
      </div>
    </div>

    <.flash_group flash={@flash} />
    """
  end

  attr :flash, :map, required: true
  attr :current_scope, :map, default: nil
  attr :halaman_aktif, :atom, default: nil
  slot :inner_block, required: true

  @doc "Tata letak untuk halaman publik dan autentikasi."
  def publik(assigns) do
    assigns = assign(assigns, :pengguna, assigns.current_scope && assigns.current_scope.user)

    ~H"""
    <div class="flex min-h-dvh flex-col">
      <header class="border-b border-line/70">
        <div class="mx-auto flex w-full max-w-6xl items-center gap-4 px-5 py-4">
          <.logo />
          <nav class="ml-auto flex items-center gap-1.5" aria-label="Navigasi akun">
            <.link navigate={~p"/explore"} class="rk-btn rk-btn-ghost rk-btn-sm hidden sm:inline-flex">
              Jelajah
            </.link>
            <.link navigate={~p"/about"} class="rk-btn rk-btn-ghost rk-btn-sm hidden sm:inline-flex">
              Tentang
            </.link>
            <%= if @pengguna do %>
              <.link navigate={~p"/feed"} class="rk-btn rk-btn-primary rk-btn-sm">Buka Beranda</.link>
            <% else %>
              <.link navigate={~p"/users/log-in"} class="rk-btn rk-btn-ghost rk-btn-sm">Masuk</.link>
              <.link navigate={~p"/users/register"} class="rk-btn rk-btn-primary rk-btn-sm">Daftar</.link>
            <% end %>
          </nav>
        </div>
      </header>

      <main id="konten-utama" class="flex-1">
        {render_slot(@inner_block)}
      </main>

      <footer class="border-t border-line px-5 py-8">
        <div class="mx-auto flex w-full max-w-6xl flex-col gap-3 text-sm text-ink-muted sm:flex-row sm:items-center sm:justify-between">
          <p>RUANGKARYA · Ruang untuk berkarya dan bertumbuh bersama.</p>
          <nav class="flex flex-wrap gap-4" aria-label="Tautan kaki halaman">
            <.link navigate={~p"/about"} class="hover:text-ink">Tentang</.link>
            <.link navigate={~p"/explore"} class="hover:text-ink">Jelajah</.link>
            <a
              href="https://github.com/hairift/Ruang-Karya-Media"
              class="hover:text-ink"
              rel="noopener"
            >
              Sumber Terbuka
            </a>
          </nav>
        </div>
      </footer>
    </div>

    <.flash_group flash={@flash} />
    """
  end

  ## Bagian navigasi

  attr :kompak, :boolean, default: false

  defp logo(assigns) do
    ~H"""
    <.link
      navigate={if @kompak, do: ~p"/feed", else: ~p"/"}
      class="flex items-center gap-2.5 rounded-[var(--radius-field)] px-2 py-1"
      aria-label="RUANGKARYA, ke beranda"
    >
      <span class="flex size-9 items-center justify-center rounded-[0.6rem] bg-[var(--rk-navy)] text-[0.8125rem] font-bold tracking-tight text-[#f5f3ee]">
        RK
      </span>
      <span :if={!@kompak} class="flex flex-col leading-none">
        <span class="font-display text-[1.0625rem] font-semibold tracking-tight text-ink">RUANGKARYA</span>
        <span class="mt-0.5 text-[0.625rem] uppercase tracking-[0.16em] text-ink-muted">
          Ruang untuk berkarya
        </span>
      </span>
    </.link>
    """
  end

  attr :kunci, :atom, required: true
  attr :label, :string, required: true
  attr :path, :string, required: true
  attr :ikon, :string, required: true
  attr :aktif, :atom, default: nil
  attr :lencana, :integer, default: 0

  defp tautan_nav(assigns) do
    ~H"""
    <.link
      navigate={@path}
      class="rk-nav-link"
      aria-current={@aktif == @kunci && "page"}
    >
      <RuangKaryaWeb.Components.Icon.icon name={@ikon} class="size-[1.125rem] shrink-0" />
      <span>{@label}</span>
      <span
        :if={@lencana > 0}
        class="ml-auto rounded-full bg-[var(--rk-danger)] px-1.5 py-0.5 text-[0.625rem] font-bold text-white"
      >
        {@lencana}
      </span>
    </.link>
    """
  end

  attr :kunci, :atom, required: true
  attr :label, :string, required: true
  attr :path, :string, required: true
  attr :ikon, :string, required: true
  attr :aktif, :atom, default: nil
  attr :lencana, :integer, default: 0

  defp tautan_bawah(assigns) do
    ~H"""
    <.link
      navigate={@path}
      class={[
        "relative flex min-w-16 flex-col items-center gap-0.5 rounded-[var(--radius-field)] px-2 py-1.5 text-[0.6875rem] font-medium",
        if(@aktif == @kunci, do: "text-accent", else: "text-ink-muted")
      ]}
      aria-current={@aktif == @kunci && "page"}
    >
      <RuangKaryaWeb.Components.Icon.icon name={@ikon} class="size-5" />
      <span>{@label}</span>
      <span
        :if={@lencana > 0}
        class="absolute right-2 top-0.5 size-2 rounded-full bg-[var(--rk-danger)]"
        aria-hidden="true"
      ></span>
    </.link>
    """
  end

  defp lencana_untuk(:notifikasi, jumlah_notifikasi, _), do: jumlah_notifikasi
  defp lencana_untuk(:pesan, _, jumlah_pesan), do: jumlah_pesan
  defp lencana_untuk(_, _, _), do: 0

  attr :pengguna, :map, required: true

  defp menu_pengguna(assigns) do
    ~H"""
    <details class="group relative">
      <summary class="flex cursor-pointer list-none items-center gap-2.5 rounded-[var(--radius-field)] px-2 py-1.5 hover:bg-surface-2">
        <.avatar user={@pengguna} size="sm" />
        <span class="min-w-0 flex-1">
          <span class="block truncate text-sm font-semibold text-ink">{@pengguna.display_name}</span>
          <span class="block truncate text-xs text-ink-muted">@{@pengguna.username}</span>
        </span>
        <RuangKaryaWeb.Components.Icon.icon name="chevron-up" class="size-4 text-ink-muted" />
      </summary>

      <div class="absolute bottom-full left-0 z-40 mb-2 w-full rounded-[var(--radius-field)] border border-line bg-surface p-1 shadow-[var(--rk-shadow-md)]">
        <.link navigate={~p"/u/#{@pengguna.username}"} class="rk-nav-link text-sm">
          <RuangKaryaWeb.Components.Icon.icon name="user" class="size-4" /> Profil saya
        </.link>
        <.link navigate={~p"/settings"} class="rk-nav-link text-sm">
          <RuangKaryaWeb.Components.Icon.icon name="settings" class="size-4" /> Pengaturan
        </.link>
        <.link
          :if={RuangKarya.Accounts.User.moderator?(@pengguna)}
          navigate={~p"/admin"}
          class="rk-nav-link text-sm"
        >
          <RuangKaryaWeb.Components.Icon.icon name="shield" class="size-4" /> Panel Moderasi
        </.link>
        <.link
          href={~p"/users/log-out"}
          method="delete"
          class="rk-nav-link text-sm text-[var(--rk-danger)]"
        >
          <RuangKaryaWeb.Components.Icon.icon name="log-out" class="size-4" /> Keluar
        </.link>
      </div>
    </details>
    """
  end

  @doc """
  Pengalih tema terang, gelap, dan mengikuti sistem.
  """
  def tombol_tema(assigns) do
    ~H"""
    <div
      class="flex items-center gap-0.5 rounded-full border border-line bg-surface p-0.5"
      role="group"
      aria-label="Pilih tema tampilan"
    >
      <button
        type="button"
        class="flex size-7 items-center justify-center rounded-full text-ink-muted hover:text-ink"
        phx-click={Phoenix.LiveView.JS.dispatch("phx:set-theme")}
        data-phx-theme="light"
        aria-label="Tema terang"
        title="Tema terang"
      >
        <RuangKaryaWeb.Components.Icon.icon name="sun" class="size-4" />
      </button>
      <button
        type="button"
        class="flex size-7 items-center justify-center rounded-full text-ink-muted hover:text-ink"
        phx-click={Phoenix.LiveView.JS.dispatch("phx:set-theme")}
        data-phx-theme="dark"
        aria-label="Tema gelap"
        title="Tema gelap"
      >
        <RuangKaryaWeb.Components.Icon.icon name="moon" class="size-4" />
      </button>
      <button
        type="button"
        class="flex size-7 items-center justify-center rounded-full text-ink-muted hover:text-ink"
        phx-click={Phoenix.LiveView.JS.dispatch("phx:set-theme")}
        data-phx-theme="system"
        aria-label="Ikuti tema sistem"
        title="Ikuti tema sistem"
      >
        <RuangKaryaWeb.Components.Icon.icon name="monitor" class="size-4" />
      </button>
    </div>
    """
  end
end
