defmodule RuangKaryaWeb.SearchLive.Index do
  @moduledoc """
  Halaman pencarian dengan penyaringan per jenis entitas.

  Hasil dikelompokkan agar pengguna dapat berpindah antara kreator, postingan,
  dan proyek tanpa mengetik ulang. Kata kunci dan tab disimpan pada alamat
  sehingga dapat dibagikan.
  """

  use RuangKaryaWeb, :live_view

  import RuangKaryaWeb.Live.Shell

  alias RuangKarya.Search

  @tab [
    {"semua", "Semua"},
    {"pengguna", "Kreator"},
    {"postingan", "Postingan"},
    {"proyek", "Proyek"}
  ]

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, tab_daftar: @tab, page_title: "Pencarian")}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    viewer = socket.assigns.current_scope.user
    q = String.trim(params["q"] || "")
    tab = tab_valid(params["tab"])

    hasil = Search.semua(q, viewer, batas: 12)

    {:noreply,
     assign(socket,
       q: q,
       tab: tab,
       hasil: hasil,
       penanda: muat_penanda(hasil.postingan, viewer),
       ada_hasil:
         hasil.pengguna != [] or hasil.postingan != [] or hasil.proyek != [] or hasil.tagar != []
     )}
  end

  defp tab_valid(tab) when is_binary(tab) do
    if tab in Enum.map(@tab, &elem(&1, 0)), do: tab, else: "semua"
  end

  defp tab_valid(_), do: "semua"

  @impl true
  def handle_event("cari", %{"q" => q}, socket) do
    q = String.trim(q)
    alamat = if q == "", do: "/search", else: "/search?q=" <> URI.encode_www_form(q)
    {:noreply, push_patch(socket, to: alamat)}
  end

  def handle_event(aksi, params, socket)
      when aksi in ~w(like bookmark repost pin_post delete_post share) do
    {:noreply, socket} = tangani_aksi_postingan(aksi, params, socket)
    {:noreply, socket}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={:jelajah}
      judul_halaman="Pencarian"
      lebar="sempit"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">Pencarian</h1>

        <form id="form-pencarian" phx-change="cari" phx-submit="cari" role="search">
          <label for="pencarian" class="rk-sr-only">Cari karya, kreator, atau proyek</label>
          <div class="relative">
            <span class="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-ink-muted">
              <.icon name="search" class="size-4" />
            </span>

            <input
              id="pencarian"
              type="search"
              name="q"
              value={@q}
              class="rk-input pl-9"
              placeholder="Ketik nama kreator, judul proyek, atau tagar"
              autocomplete="off"
              phx-debounce="300"
              phx-mounted={JS.focus()}
            />
          </div>
        </form>

        <.tabs items={
          Enum.map(@tab_daftar, fn {kunci, label} ->
            {label, alamat_cari(@q, kunci), @tab == kunci}
          end)
        } />
        <div :if={@q == ""}>
          <.empty_state
            icon="search"
            title="Mulai dengan satu kata kunci"
            description="Pencarian mencakup nama kreator, isi postingan, judul proyek, dan tagar."
          />
        </div>

        <div :if={@q != "" and not @ada_hasil}>
          <.empty_state
            icon="search-x"
            title="Tidak ada hasil"
            description={"Tidak ada yang cocok dengan “#{@q}”. Coba kata kunci lain."}
          >
            <:action>
              <.link navigate={~p"/explore"} class="rk-btn rk-btn-secondary rk-btn-sm">
                Jelajahi halaman jelajah
              </.link>
            </:action>
          </.empty_state>
        </div>

        <div :if={@q != "" and @ada_hasil} class="space-y-6">
          <section
            :if={@tab in ["semua", "pengguna"] and @hasil.pengguna != []}
            aria-labelledby="hasil-kreator"
          >
            <h2
              id="hasil-kreator"
              class="text-sm font-semibold uppercase tracking-wider text-ink-muted"
            >
              Kreator
            </h2>

            <ul
              class="mt-3 divide-y divide-line rounded-[var(--radius-card)] border border-line bg-surface"
              role="list"
            >
              <li :for={pengguna <- @hasil.pengguna} class="flex items-center gap-3 p-3.5">
                <.avatar user={pengguna} size="sm" />
                <div class="min-w-0">
                  <.link
                    navigate={~p"/u/#{pengguna.username}"}
                    class="block truncate text-sm font-semibold text-ink hover:text-accent"
                  >
                    {pengguna.display_name}
                  </.link>

                  <p class="truncate text-xs text-ink-muted">@{pengguna.username}</p>
                </div>
              </li>
            </ul>
          </section>

          <section
            :if={@tab in ["semua", "proyek"] and @hasil.proyek != []}
            aria-labelledby="hasil-proyek"
          >
            <h2
              id="hasil-proyek"
              class="text-sm font-semibold uppercase tracking-wider text-ink-muted"
            >
              Proyek
            </h2>

            <div class="mt-3 grid gap-4 sm:grid-cols-2">
              <.kartu_proyek :for={proyek <- @hasil.proyek} project={proyek} />
            </div>
          </section>

          <section
            :if={@tab in ["semua", "postingan"] and @hasil.postingan != []}
            aria-labelledby="hasil-postingan"
          >
            <h2
              id="hasil-postingan"
              class="text-sm font-semibold uppercase tracking-wider text-ink-muted"
            >
              Postingan
            </h2>

            <div class="mt-3 space-y-4">
              <.kartu_postingan
                :for={post <- @hasil.postingan}
                post={post}
                viewer={@current_scope.user}
                liked={MapSet.member?(@penanda.liked_ids, post.id)}
                bookmarked={MapSet.member?(@penanda.bookmarked_ids, post.id)}
                reposted={MapSet.member?(@penanda.reposted_ids, post.id)}
              />
            </div>
          </section>

          <section :if={@tab == "semua" and @hasil.tagar != []} aria-labelledby="hasil-tagar">
            <h2 id="hasil-tagar" class="text-sm font-semibold uppercase tracking-wider text-ink-muted">
              Tagar
            </h2>

            <div class="mt-3 flex flex-wrap gap-2">
              <.link
                :for={tagar <- @hasil.tagar}
                navigate={~p"/tags/#{tagar.name}"}
                class="rk-chip hover:border-accent hover:text-accent"
              >
                #{tagar.name}
              </.link>
            </div>
          </section>
        </div>
      </div>
    </Layouts.app>
    """
  end

  defp alamat_cari("", _tab), do: "/search"
  defp alamat_cari(q, "semua"), do: "/search?q=" <> URI.encode_www_form(q)
  defp alamat_cari(q, tab), do: "/search?q=" <> URI.encode_www_form(q) <> "&tab=" <> tab
end
