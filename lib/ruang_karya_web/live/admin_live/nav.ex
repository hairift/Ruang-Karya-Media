defmodule RuangKaryaWeb.AdminLive.Nav do
  @moduledoc """
  Navigasi bersama untuk panel moderasi.

  Setiap tautan menandai halaman yang sedang aktif melalui `aria-current`,
  sehingga pembaca layar mengumumkan posisi pengguna dengan benar.
  """

  use Phoenix.Component
  use RuangKaryaWeb, :verified_routes

  @tautan [
    {:ringkasan, "Ringkasan", "/admin", "layout-dashboard"},
    {:laporan, "Laporan", "/admin/reports", "flag"},
    {:pengguna, "Pengguna", "/admin/users", "users"},
    {:konten, "Konten", "/admin/content", "layers"},
    {:audit, "Jejak audit", "/admin/audit", "scroll-text"}
  ]

  attr :aktif, :atom, required: true

  @doc "Deretan tautan navigasi panel moderasi."
  def nav(assigns) do
    assigns = assign(assigns, :daftar, @tautan)

    ~H"""
    <nav
      class="flex gap-1 overflow-x-auto border-b border-line pb-1 rk-scroll-thin"
      aria-label="Navigasi panel moderasi"
    >
      <.link
        :for={{kunci, label, path, ikon} <- @daftar}
        navigate={path}
        class={[
          "flex shrink-0 items-center gap-1.5 rounded-t-[var(--radius-field)] px-3 py-2 text-sm font-medium",
          if(@aktif == kunci,
            do: "border-b-2 border-accent text-accent",
            else: "text-ink-muted hover:text-ink"
          )
        ]}
        aria-current={@aktif == kunci && "page"}
      >
        <RuangKaryaWeb.Components.Icon.icon name={ikon} class="size-4" />
        {label}
      </.link>
    </nav>
    """
  end
end
