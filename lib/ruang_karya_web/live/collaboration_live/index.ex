defmodule RuangKaryaWeb.CollaborationLive.Index do
  @moduledoc """
  Daftar peluang kolaborasi yang dibuka pemilik proyek.

  Penyaringan memakai kata kunci dan keahlian. Secara bawaan hanya peluang
  berstatus terbuka yang ditampilkan, karena peluang tertutup tidak lagi
  menerima lamaran.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.Collaborations

  @ukuran 10

  @impl true
  def mount(_params, _session, socket), do: {:ok, assign(socket, :page_title, "Kolaborasi")}

  @impl true
  def handle_params(params, _uri, socket) do
    q = String.trim(params["q"] || "")
    keahlian = String.trim(params["keahlian"] || "")
    status = if params["status"] in ["open", "closed"], do: params["status"], else: "open"
    halaman = halaman_valid(params["halaman"])

    opsi = [query: q, skill: keahlian, status: status, page: halaman, page_size: @ukuran]

    {:noreply,
     assign(socket,
       peluang: Collaborations.list_opportunities(opsi),
       total: Collaborations.count_opportunities(opsi),
       q: q,
       keahlian: keahlian,
       status: status,
       halaman: halaman,
       total_halaman: max(ceil(Collaborations.count_opportunities(opsi) / @ukuran), 1)
     )}
  end

  defp halaman_valid(nil), do: 1

  defp halaman_valid(nilai) do
    case Integer.parse(to_string(nilai)) do
      {angka, ""} when angka > 0 -> min(angka, 200)
      _ -> 1
    end
  end

  @impl true
  def handle_event("saring", params, socket) do
    kueri =
      [
        {"q", String.trim(params["q"] || "")},
        {"keahlian", String.trim(params["keahlian"] || "")},
        {"status", params["status"]}
      ]
      |> Enum.reject(fn {_k, v} -> v in [nil, ""] end)
      |> URI.encode_query()

    {:noreply,
     push_patch(socket,
       to: if(kueri == "", do: "/collaborations", else: "/collaborations?" <> kueri)
     )}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={:kolaborasi}
      judul_halaman="Kolaborasi"
      lebar="penuh"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="mx-auto w-full max-w-5xl py-6 lg:py-8">
        <div class="max-w-2xl">
          <p class="text-xs font-semibold uppercase tracking-[0.18em] text-clay">Kolaborasi</p>
          
          <h1 class="mt-3 font-display text-3xl font-semibold leading-tight tracking-tight text-ink sm:text-4xl">
            Bergabung ke proyek yang sedang berjalan.
          </h1>
          
          <p class="mt-3 text-ink-soft">
            Setiap peluang mencantumkan peran, keahlian yang dibutuhkan, dan komitmen
            waktu. Lamaran dibalas oleh pemilik proyek, bukan dibiarkan menggantung.
          </p>
        </div>
        
        <form
          id="form-saring-peluang"
          phx-change="saring"
          class="mt-8 grid gap-3 sm:grid-cols-[minmax(0,1fr)_minmax(0,14rem)_auto]"
        >
          <div>
            <label for="cari-peluang" class="rk-sr-only">Cari peluang</label>
            <input
              id="cari-peluang"
              type="search"
              name="q"
              value={@q}
              class="rk-input"
              placeholder="Cari peran atau judul peluang"
              autocomplete="off"
              phx-debounce="400"
            />
          </div>
          
          <div>
            <label for="saring-keahlian" class="rk-sr-only">Keahlian</label>
            <input
              id="saring-keahlian"
              type="text"
              name="keahlian"
              value={@keahlian}
              class="rk-input"
              placeholder="Keahlian, misal Elixir"
              autocomplete="off"
              phx-debounce="400"
            />
          </div>
          
          <div>
            <label for="saring-status-peluang" class="rk-sr-only">Status</label>
            <select id="saring-status-peluang" name="status" class="rk-select">
              <option value="open" selected={@status == "open"}>Terbuka</option>
              
              <option value="closed" selected={@status == "closed"}>Ditutup</option>
            </select>
          </div>
        </form>
        
        <p class="mt-4 text-xs text-ink-muted">{@total} peluang ditemukan</p>
        
        <div :if={@peluang == []} class="mt-6">
          <.empty_state
            icon="handshake"
            title="Belum ada peluang yang cocok"
            description="Coba kata kunci lain, atau buka peluang kolaborasi dari proyek Anda sendiri."
          >
            <:action>
              <.link
                :if={@current_scope.user}
                navigate={~p"/projects"}
                class="rk-btn rk-btn-secondary rk-btn-sm"
              >
                Pilih proyek
              </.link>
            </:action>
          </.empty_state>
        </div>
        
        <ul :if={@peluang != []} class="mt-6 space-y-3" role="list">
          <li :for={peluang <- @peluang} class="rk-card p-4 sm:p-5">
            <div class="flex flex-wrap items-start justify-between gap-3">
              <div class="min-w-0">
                <div class="flex flex-wrap items-center gap-2">
                  <span class={[
                    "rk-badge",
                    if(peluang.status == "open", do: "rk-badge-sage", else: "rk-badge-neutral")
                  ]}>
                    {if peluang.status == "open", do: "Terbuka", else: "Ditutup"}
                  </span>
                   <span :if={peluang.role_title} class="rk-chip text-xs">{peluang.role_title}</span>
                  <span :if={peluang.deadline} class="text-xs text-ink-muted">
                    Batas {RuangKaryaWeb.Components.UI.tanggal(peluang.deadline)}
                  </span>
                </div>
                
                <h2 class="mt-2 text-base font-semibold leading-snug text-ink">
                  <.link navigate={~p"/collaborations/#{peluang.id}"} class="hover:text-accent">
                    {peluang.title}
                  </.link>
                </h2>
                
                <p class="mt-1 text-xs text-ink-muted">
                  <.link navigate={~p"/projects/#{peluang.project.slug}"} class="hover:text-accent">
                    {peluang.project.title}
                  </.link>
                  · dibuka oleh {peluang.user.display_name}
                </p>
                
                <p
                  :if={peluang.description}
                  class="mt-2 line-clamp-2 text-sm leading-relaxed text-ink-soft"
                >
                  {peluang.description}
                </p>
                
                <ul :if={peluang.skills_needed} class="mt-3 flex flex-wrap gap-1.5" role="list">
                  <li
                    :for={keahlian <- RuangKarya.Collaborations.Opportunity.daftar_keahlian(peluang)}
                    class="rk-chip text-xs"
                  >
                    {keahlian}
                  </li>
                </ul>
              </div>
              
              <.link
                navigate={~p"/collaborations/#{peluang.id}"}
                class="rk-btn rk-btn-secondary rk-btn-sm shrink-0"
              >
                Lihat detail
              </.link>
            </div>
          </li>
        </ul>
        
        <.pagination
          page={@halaman}
          total_pages={@total_halaman}
          path="/collaborations"
          params={%{"q" => @q, "keahlian" => @keahlian, "status" => @status}}
        />
      </div>
    </Layouts.app>
    """
  end
end
