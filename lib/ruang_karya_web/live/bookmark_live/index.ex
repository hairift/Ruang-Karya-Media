defmodule RuangKaryaWeb.BookmarkLive.Index do
  @moduledoc """
  Daftar postingan yang disimpan pengguna.

  Simpanan bersifat pribadi: hanya pemilik akun yang dapat melihatnya, dan
  postingan yang sudah dihapus atau tidak lagi boleh dilihat otomatis tidak
  muncul.
  """

  use RuangKaryaWeb, :live_view

  import RuangKaryaWeb.Live.Shell

  alias RuangKarya.Posts

  @ukuran 12

  @impl true
  def mount(_params, _session, socket) do
    socket = assign(socket, :page_title, "Simpanan")

    {:ok, socket}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    viewer = socket.assigns.current_scope.user
    halaman = halaman_valid(params["halaman"])

    posts = Posts.list_bookmarks(viewer, page: halaman, page_size: @ukuran)

    {:noreply,
     assign(socket,
       posts: posts,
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
  def handle_event(aksi, params, socket)
      when aksi in ~w(like bookmark repost pin_post delete_post share) do
    {:noreply, socket} = tangani_aksi_postingan(aksi, params, socket)

    # Postingan yang dihapus dari simpanan langsung hilang dari daftar.
    if aksi == "bookmark" do
      id = String.to_integer(to_string(params["id"]))
      {:noreply, update(socket, :posts, &Enum.reject(&1, fn post -> post.id == id end))}
    else
      {:noreply, socket}
    end
  end

  def handle_event("muat_lagi", _params, socket) do
    halaman = socket.assigns.halaman + 1
    viewer = socket.assigns.current_scope.user
    posts = Posts.list_bookmarks(viewer, page: halaman, page_size: @ukuran)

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
      halaman_aktif={:simpanan}
      judul_halaman="Simpanan"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <div>
          <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">Simpanan</h1>

          <p class="mt-1 text-sm text-ink-muted">
            Karya yang Anda simpan untuk dibaca ulang. Hanya Anda yang dapat melihat daftar ini.
          </p>
        </div>

        <div :if={@posts == []}>
          <.empty_state
            icon="bookmark"
            title="Belum ada simpanan"
            description="Tekan ikon simpan pada postingan untuk menyimpannya di sini."
          >
            <:action>
              <.link navigate={~p"/feed"} class="rk-btn rk-btn-secondary rk-btn-sm">
                Kembali ke beranda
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
            bookmarked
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
