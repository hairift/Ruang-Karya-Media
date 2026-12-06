defmodule RuangKaryaWeb.FeedLive.Index do
  @moduledoc """
  Beranda dengan beberapa jenis umpan.

  Tab umpan disimpan pada query string (`?tab=`) sehingga tautan dapat dibagikan
  dan tombol kembali peramban tetap bekerja. Penyaringan kategori memakai pola
  yang sama. Setiap perubahan tab memuat ulang halaman pertama agar posisi gulir
  tidak melompat jauh.

  Aksi pada kartu postingan (suka, simpan, bagikan ulang, sematkan, hapus)
  diteruskan ke `RuangKaryaWeb.Live.Shell` supaya aturan otorisasi hanya ditulis
  sekali.
  """

  use RuangKaryaWeb, :live_view

  import RuangKaryaWeb.Live.Shell

  alias RuangKarya.{Kategori, Posts}

  @ukuran_halaman 10

  @tab [
    {"untuk-anda", "Untuk Anda"},
    {"mengikuti", "Mengikuti"},
    {"terbaru", "Terbaru"},
    {"populer", "Populer"}
  ]

  @impl true
  def mount(_params, _session, socket) do
    socket = assign(socket, :page_title, "Beranda")

    {:ok, assign(socket, :tab_daftar, @tab)}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    viewer = socket.assigns.current_scope.user
    tab = tab_valid(params["tab"])
    kategori = kategori_valid(params["kategori"])
    halaman = halaman_valid(params["halaman"])

    {posts, judul, subjudul} =
      muat(socket.assigns.live_action, params, viewer, tab, kategori, halaman)

    penanda = muat_penanda(posts, viewer)

    {:noreply,
     assign(socket,
       posts: posts,
       tab: tab,
       kategori: kategori,
       halaman: halaman,
       ada_lagi: length(posts) == @ukuran_halaman,
       judul: judul,
       subjudul: subjudul,
       topik: params["tag"],
       kategori_opsi: [{"Semua kategori", ""} | Kategori.opsi()],
       penanda: penanda
     )}
  end

  ## Pemuatan data

  defp muat(:tag, params, viewer, _tab, _kategori, halaman) do
    tag = params["tag"]
    opsi = [viewer: viewer, page: halaman, page_size: @ukuran_halaman]

    {Posts.feed_by_hashtag(tag, opsi), "#" <> tag, "Postingan dengan tagar ini"}
  end

  defp muat(:index, _params, viewer, tab, kategori, halaman) do
    opsi = [viewer: viewer, page: halaman, page_size: @ukuran_halaman]

    {posts, judul, subjudul} =
      case {tab, kategori} do
        {_, kategori} when is_binary(kategori) ->
          {Posts.feed_by_category(kategori, opsi), Kategori.label(kategori),
           "Postingan dalam kategori #{String.downcase(Kategori.label(kategori))}"}

        {"mengikuti", _} ->
          {Posts.feed_following(viewer, opsi), "Mengikuti",
           "Karya terbaru dari akun yang Anda ikuti"}

        {"terbaru", _} ->
          {Posts.feed_latest(opsi), "Terbaru", "Semua karya yang baru diterbitkan"}

        {"populer", _} ->
          {Posts.feed_trending(opsi), "Populer",
           "Karya dengan interaksi terbanyak dalam 30 hari terakhir"}

        _ ->
          {Posts.feed_for_you(viewer, opsi), "Untuk Anda",
           "Pilihan berdasarkan aktivitas dan keterlibatan"}
      end

    {posts, judul, subjudul}
  end

  defp tab_valid(nil), do: "untuk-anda"
  defp tab_valid(tab), do: if(tab in Enum.map(@tab, &elem(&1, 0)), do: tab, else: "untuk-anda")

  defp kategori_valid(kategori) do
    if Kategori.valid?(kategori), do: kategori, else: nil
  end

  defp halaman_valid(nil), do: 1

  defp halaman_valid(nilai) do
    case Integer.parse(to_string(nilai)) do
      {angka, ""} when angka > 0 -> min(angka, 200)
      _ -> 1
    end
  end

  ## Aksi

  @impl true
  def handle_event("muat_lagi", _params, socket) do
    halaman = socket.assigns.halaman + 1
    viewer = socket.assigns.current_scope.user

    {posts, _judul, _subjudul} =
      muat(
        socket.assigns.live_action,
        %{"tag" => socket.assigns.topik},
        viewer,
        socket.assigns.tab,
        socket.assigns.kategori,
        halaman
      )

    penanda = muat_penanda(posts, viewer)

    {:noreply,
     socket
     |> assign(:halaman, halaman)
     |> assign(:ada_lagi, length(posts) == @ukuran_halaman)
     |> assign(:penanda, gabung_penanda(socket.assigns.penanda, penanda))
     |> update(:posts, &(&1 ++ posts))}
  end

  def handle_event(aksi, params, socket)
      when aksi in ~w(like bookmark repost pin_post delete_post share) do
    {:noreply, socket} = tangani_aksi_postingan(aksi, params, socket)
    {:noreply, socket}
  end

  def handle_event("saring_kategori", %{"kategori" => kategori}, socket) do
    {:noreply, push_patch(socket, to: alamat_umpan(kategori: kategori, halaman: 1))}
  end

  ## Tampilan

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={:beranda}
      judul_halaman="Beranda"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <%!-- Penyusun postingan ringkas. Tamu diarahkan mendaftar lebih dahulu. --%>
        <.link
          :if={@current_scope.user}
          navigate={~p"/posts/new"}
          class="rk-card flex items-center gap-3 p-4 text-left hover:border-line-strong"
        >
          <.avatar user={@current_scope.user} size="sm" />
          <span class="flex-1 text-sm text-ink-muted">
            Bagikan karya, proses, atau minta umpan balik...
          </span>

          <span class="rk-btn rk-btn-primary rk-btn-sm">
            <.icon name="plus" class="size-4" /> Tulis
          </span>
        </.link>

        <div :if={!@current_scope.user} class="rk-card flex flex-wrap items-center gap-3 p-4">
          <span class="flex size-9 items-center justify-center rounded-full bg-accent-soft text-accent">
            <.icon name="sparkles" class="size-4" />
          </span>

          <p class="min-w-0 flex-1 text-sm text-ink-soft">
            Masuk untuk menerbitkan karya dan ikut berdiskusi di tagar ini.
          </p>
          <.link navigate={~p"/users/log-in"} class="rk-btn rk-btn-primary rk-btn-sm">Masuk</.link>
        </div>
        <%!-- Tab umpan --%>
        <div :if={@live_action == :index}>
          <div class="flex flex-wrap items-center gap-2 border-b border-line pb-2">
            <.link
              :for={{kunci, label} <- @tab_daftar}
              patch={alamat_umpan(tab: kunci, kategori: @kategori, halaman: 1)}
              class="rk-tab"
              aria-current={@tab == kunci && "page"}
            >
              {label}
            </.link>

            <form id="form-saring-kategori" phx-change="saring_kategori" class="ml-auto">
              <label for="saring-kategori" class="rk-sr-only">Saring kategori</label>
              <select
                id="saring-kategori"
                name="kategori"
                class="rk-select w-auto py-1.5 text-sm"
              >
                <option
                  :for={{label, nilai} <- @kategori_opsi}
                  value={nilai}
                  selected={nilai == (@kategori || "")}
                >
                  {label}
                </option>
              </select>
            </form>
          </div>
        </div>

        <div :if={@live_action == :tag} class="flex items-center gap-2">
          <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">
            #{@topik}
          </h1>
          <span class="rk-badge rk-badge-neutral">{length(@posts)} postingan terbaru</span>
        </div>

        <div class="flex items-baseline justify-between gap-3">
          <div>
            <h2 class="text-base font-semibold text-ink">{@judul}</h2>

            <p class="mt-0.5 text-xs text-ink-muted">{@subjudul}</p>
          </div>
        </div>
        <%!-- Daftar postingan --%>
        <div :if={@posts == []}>
          <.empty_state
            icon="feather"
            title="Belum ada karya di sini"
            description="Umpan ini masih kosong. Ikuti beberapa kreator atau terbitkan karya pertama Anda."
          >
            <:action>
              <.link navigate={~p"/explore"} class="rk-btn rk-btn-secondary rk-btn-sm">
                Jelajahi kreator
              </.link>
            </:action>
          </.empty_state>
        </div>

        <div :if={@posts != []} class="space-y-4">
          <.kartu_postingan
            :for={post <- @posts}
            post={post}
            viewer={@current_scope.user}
            liked={MapSet.member?(@penanda.liked_ids, post.id)}
            bookmarked={MapSet.member?(@penanda.bookmarked_ids, post.id)}
            reposted={MapSet.member?(@penanda.reposted_ids, post.id)}
          />
        </div>

        <div :if={@ada_lagi} class="pt-1 text-center">
          <button
            type="button"
            phx-click="muat_lagi"
            class="rk-btn rk-btn-secondary"
            phx-disable-with="Memuat..."
          >
            Muat lebih banyak
          </button>
        </div>
      </div>
    </Layouts.app>
    """
  end

  ## Pembantu alamat

  defp alamat_umpan(opsi) do
    kueri =
      opsi
      |> Enum.reject(fn {_k, v} -> v in [nil, "", 1] end)
      |> Enum.map(fn {k, v} -> {to_string(k), to_string(v)} end)
      |> URI.encode_query()

    if kueri == "", do: "/feed", else: "/feed?" <> kueri
  end

  defp gabung_penanda(lama, baru) do
    %{
      liked_ids: MapSet.union(lama.liked_ids, baru.liked_ids),
      bookmarked_ids: MapSet.union(lama.bookmarked_ids, baru.bookmarked_ids),
      reposted_ids: MapSet.union(lama.reposted_ids, baru.reposted_ids)
    }
  end
end
