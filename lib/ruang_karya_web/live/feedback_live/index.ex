defmodule RuangKaryaWeb.FeedbackLive.Index do
  @moduledoc """
  Daftar permintaan umpan balik yang masih terbuka.

  Halaman ini memudahkan kreator menemukan karya yang sedang membutuhkan
  masukan, dikelompokkan menurut jenis umpan balik yang diminta: antarmuka,
  kode, desain, fotografi, saran umum, dan umpan balik umum.
  """

  use RuangKaryaWeb, :live_view

  import RuangKaryaWeb.Live.Shell

  alias RuangKarya.Posts
  alias RuangKarya.Posts.Post

  @ukuran 10

  @impl true
  def mount(_params, _session, socket) do
    socket = assign(socket, :page_title, "Umpan balik")

    {:ok, assign(socket, :jenis_opsi, [{"Semua jenis", ""} | Post.opsi_umpan_balik()])}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    viewer = socket.assigns.current_scope.user
    jenis = if params["jenis"] in Post.jenis_umpan_balik(), do: params["jenis"], else: nil
    halaman = halaman_valid(params["halaman"])

    posts =
      Posts.list_open_feedback(
        viewer: viewer,
        feedback_type: jenis,
        page: halaman,
        page_size: @ukuran
      )

    {:noreply,
     assign(socket,
       posts: posts,
       jenis: jenis,
       halaman: halaman,
       ada_lagi: length(posts) == @ukuran,
       penanda: muat_penanda(posts, viewer)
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
  def handle_event("saring", %{"jenis" => jenis}, socket) do
    alamat = if jenis in [nil, ""], do: "/feedback", else: "/feedback?jenis=" <> jenis
    {:noreply, push_patch(socket, to: alamat)}
  end

  def handle_event(aksi, params, socket)
      when aksi in ~w(like bookmark repost pin_post delete_post share) do
    {:noreply, socket} = tangani_aksi_postingan(aksi, params, socket)
    {:noreply, socket}
  end

  @impl true
  def handle_event("muat_lagi", _params, socket) do
    halaman = socket.assigns.halaman + 1
    viewer = socket.assigns.current_scope.user

    posts =
      Posts.list_open_feedback(
        viewer: viewer,
        feedback_type: socket.assigns.jenis,
        page: halaman,
        page_size: @ukuran
      )

    {:noreply,
     socket
     |> assign(:halaman, halaman)
     |> assign(:ada_lagi, length(posts) == @ukuran)
     |> update(:posts, &(&1 ++ posts))}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={nil}
      judul_halaman="Umpan balik"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <div class="flex flex-wrap items-end justify-between gap-3">
          <div>
            <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">
              Minta dan beri umpan balik
            </h1>

            <p class="mt-1 text-sm text-ink-muted">
              Karya yang masih menunggu masukan. Baca dengan saksama, lalu tulis yang
              benar-benar membantu.
            </p>
          </div>

          <.link navigate={~p"/posts/new"} class="rk-btn rk-btn-secondary rk-btn-sm">
            <.icon name="plus" class="size-4" /> Minta umpan balik
          </.link>
        </div>

        <form id="form-saring-umpan-balik" phx-change="saring">
          <label for="saring-jenis" class="rk-sr-only">Saring jenis umpan balik</label>
          <select id="saring-jenis" name="jenis" class="rk-select w-auto">
            <option
              :for={{label, nilai} <- @jenis_opsi}
              value={nilai}
              selected={nilai == (@jenis || "")}
            >
              {label}
            </option>
          </select>
        </form>

        <div :if={@posts == []}>
          <.empty_state
            icon="message-square-quote"
            title="Belum ada permintaan terbuka"
            description="Ketika ada kreator yang meminta masukan, permintaannya muncul di sini."
          >
            <:action>
              <.link navigate={~p"/explore"} class="rk-btn rk-btn-secondary rk-btn-sm">
                Jelajahi karya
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

        <div :if={@ada_lagi} class="text-center">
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
end
