defmodule RuangKaryaWeb.ProjectLive.Index do
  @moduledoc """
  Daftar proyek publik dengan penyaringan kategori, status, dan kata kunci.

  Penyaringan disimpan pada alamat sehingga hasil dapat dibagikan. Paginasi
  memakai tautan biasa agar dapat dibuka di tab baru dan diindeks mesin pencari.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.{Kategori, Projects}
  alias RuangKarya.Projects.Project

  @ukuran 12

  @impl true
  def mount(_params, _session, socket) do
    socket = assign(socket, :page_title, "Proyek")

    {:ok,
     assign(socket,
       kategori_opsi: [{"Semua kategori", ""} | Kategori.opsi()],
       status_opsi: [{"Semua status", ""} | Project.opsi_status()]
     )}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    kategori = if Kategori.valid?(params["kategori"]), do: params["kategori"]
    status = if params["status"] in Project.status(), do: params["status"]
    q = String.trim(params["q"] || "")
    halaman = halaman_valid(params["halaman"])

    opsi = [query: q, category: kategori, status: status, page: halaman, page_size: @ukuran]

    {:noreply,
     assign(socket,
       proyek: Projects.list_projects(opsi),
       total: Projects.count_projects(opsi),
       kategori: kategori,
       status: status,
       q: q,
       halaman: halaman,
       total_halaman: max(ceil(Projects.count_projects(opsi) / @ukuran), 1),
       ada_kolaborasi: Projects.list_looking_for_collaborators(4)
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
    alamat =
      "/projects"
      |> tambah_kueri([
        {"q", String.trim(params["q"] || "")},
        {"kategori", params["kategori"]},
        {"status", params["status"]}
      ])

    {:noreply, push_patch(socket, to: alamat)}
  end

  defp tambah_kueri(akar, pasangan) do
    kueri =
      pasangan
      |> Enum.reject(fn {_k, v} -> v in [nil, ""] end)
      |> URI.encode_query()

    if kueri == "", do: akar, else: akar <> "?" <> kueri
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={:proyek}
      judul_halaman="Proyek"
      lebar="penuh"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="mx-auto w-full max-w-6xl py-6 lg:py-8">
        <div class="flex flex-wrap items-end justify-between gap-4">
          <div class="max-w-2xl">
            <p class="text-xs font-semibold uppercase tracking-[0.18em] text-clay">Portofolio</p>
            
            <h1 class="mt-3 font-display text-3xl font-semibold leading-tight tracking-tight text-ink sm:text-4xl">
              Proyek yang dikerjakan orang sungguhan.
            </h1>
            
            <p class="mt-3 text-ink-soft">
              Setiap proyek mencantumkan status, teknologi, tonggak, dan anggota tim.
              Buka satu untuk melihat perjalanannya.
            </p>
          </div>
          
          <.link
            :if={@current_scope.user}
            navigate={~p"/projects/new"}
            class="rk-btn rk-btn-primary"
          >
            <.icon name="plus" class="size-4" /> Proyek baru
          </.link>
        </div>
         <%!-- Penyaring --%>
        <form
          id="form-saring-proyek"
          phx-change="saring"
          class="mt-8 grid gap-3 sm:grid-cols-[minmax(0,1fr)_auto_auto]"
        >
          <div>
            <label for="cari-proyek" class="rk-sr-only">Cari proyek</label>
            <input
              id="cari-proyek"
              type="search"
              name="q"
              value={@q}
              class="rk-input"
              placeholder="Cari judul atau ringkasan proyek"
              autocomplete="off"
              phx-debounce="400"
            />
          </div>
          
          <div>
            <label for="saring-kategori-proyek" class="rk-sr-only">Kategori</label>
            <select id="saring-kategori-proyek" name="kategori" class="rk-select">
              <option
                :for={{label, nilai} <- @kategori_opsi}
                value={nilai}
                selected={nilai == (@kategori || "")}
              >
                {label}
              </option>
            </select>
          </div>
          
          <div>
            <label for="saring-status-proyek" class="rk-sr-only">Status</label>
            <select id="saring-status-proyek" name="status" class="rk-select">
              <option
                :for={{label, nilai} <- @status_opsi}
                value={nilai}
                selected={nilai == (@status || "")}
              >
                {label}
              </option>
            </select>
          </div>
        </form>
        
        <p class="mt-4 text-xs text-ink-muted">{@total} proyek ditemukan</p>
        
        <div :if={@proyek == []} class="mt-6">
          <.empty_state
            icon="folder-open"
            title="Belum ada proyek yang cocok"
            description="Coba ubah penyaring, atau mulai proyek pertama Anda."
          >
            <:action>
              <.link navigate={~p"/projects"} class="rk-btn rk-btn-secondary rk-btn-sm">
                Bersihkan penyaring
              </.link>
            </:action>
          </.empty_state>
        </div>
        
        <div :if={@proyek != []} class="mt-6 grid gap-5 sm:grid-cols-2 lg:grid-cols-3">
          <.kartu_proyek :for={proyek <- @proyek} project={proyek} />
        </div>
        
        <.pagination
          page={@halaman}
          total_pages={@total_halaman}
          path="/projects"
          params={%{"q" => @q, "kategori" => @kategori, "status" => @status}}
        />
        <section :if={@ada_kolaborasi != []} class="mt-14" aria-labelledby="judul-kolaborasi">
          <div class="flex flex-wrap items-end justify-between gap-3">
            <div>
              <h2 id="judul-kolaborasi" class="font-display text-xl font-semibold text-ink">
                Mencari kolaborator
              </h2>
              
              <p class="mt-1 text-sm text-ink-muted">
                Proyek yang membuka kesempatan bagi anggota baru.
              </p>
            </div>
            
            <.link
              navigate={~p"/collaborations"}
              class="text-sm font-medium text-accent hover:underline"
            >
              Semua peluang
            </.link>
          </div>
          
          <div class="mt-4 grid gap-5 sm:grid-cols-2 lg:grid-cols-4">
            <.kartu_proyek :for={proyek <- @ada_kolaborasi} project={proyek} />
          </div>
        </section>
      </div>
    </Layouts.app>
    """
  end
end
