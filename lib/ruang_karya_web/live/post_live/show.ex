defmodule RuangKaryaWeb.PostLive.Show do
  @moduledoc """
  Halaman detail postingan beserta komentar bertingkat.

  Kedalaman balasan dibatasi oleh `RuangKarya.Posts.Comment` sehingga tampilan
  tidak pernah melebar tanpa batas. Balasan pada tingkat terdalam tetap dapat
  ditulis, tetapi menempel pada induk yang sama.

  Bila postingan berjenis permintaan umpan balik, pemilik dapat menandai
  permintaan sebagai selesai dan penonton lain dapat menandai komentar yang
  membantu.
  """

  use RuangKaryaWeb, :live_view

  import RuangKaryaWeb.Live.Shell

  alias RuangKarya.Posts
  alias RuangKarya.Posts.Comment

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    case Posts.get_post(id) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "Postingan tidak ditemukan.")
         |> push_navigate(to: ~p"/feed")}

      post ->
        viewer = socket.assigns.current_scope.user

        if Posts.can_view?(post, viewer) do
          post = Posts.get_post!(post.id)
          penanda = muat_penanda([post], viewer)

          {:ok,
           assign(socket,
             post: post,
             komentar_form: to_form(%{"body" => ""}, as: "comment"),
             balasan_untuk: nil,
             penanda: penanda,
             membantu_ids: membantu_ids(post, viewer)
           )}
        else
          {:ok,
           socket
           |> put_flash(:error, "Anda tidak memiliki akses ke postingan ini.")
           |> push_navigate(to: ~p"/feed")}
        end
    end
  end

  defp membantu_ids(post, nil) do
    post.comments
    |> Enum.flat_map(fn akar -> [akar | akar.replies] end)
    |> Enum.map(& &1.id)
    |> MapSet.new()
  end

  defp membantu_ids(post, viewer) do
    post.comments
    |> Enum.flat_map(fn akar -> [akar | akar.replies] end)
    |> Enum.filter(&Posts.helpful_marked?(viewer, &1))
    |> Enum.map(& &1.id)
    |> MapSet.new()
  end

  @impl true
  def handle_event(aksi, params, socket)
      when aksi in ~w(like bookmark repost pin_post delete_post share) do
    {:noreply, socket} = tangani_aksi_postingan(aksi, params, socket)
    {:noreply, socket}
  end

  def handle_event("balas", %{"id" => id}, socket) do
    {:noreply, assign(socket, :balasan_untuk, to_integer(id))}
  end

  def handle_event("batal_balas", _params, socket) do
    {:noreply, assign(socket, :balasan_untuk, nil)}
  end

  def handle_event("kirim_komentar", %{"comment" => params}, socket) do
    viewer = socket.assigns.current_scope.user
    post = socket.assigns.post

    params =
      if socket.assigns.balasan_untuk do
        Map.put(params, "parent_id", socket.assigns.balasan_untuk)
      else
        params
      end

    case Posts.create_comment(viewer, post, params) do
      {:ok, _comment} ->
        {:noreply,
         socket
         |> assign(:post, Posts.get_post!(post.id))
         |> assign(:komentar_form, to_form(%{"body" => ""}, as: "comment"))
         |> assign(:balasan_untuk, nil)
         |> assign(:membantu_ids, membantu_ids(Posts.get_post!(post.id), viewer))
         |> put_flash(:info, "Komentar terkirim.")}

      {:error, :komentar_ditutup} ->
        {:noreply, put_flash(socket, :error, "Kolom komentar pada postingan ini ditutup.")}

      {:error, :kedalaman_maksimal} ->
        {:noreply,
         put_flash(socket, :error, "Balasan sudah terlalu dalam. Balas pada komentar induk.")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :komentar_form, to_form(changeset, as: "comment"))}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Komentar gagal dikirim. Coba lagi.")}
    end
  end

  def handle_event("hapus_komentar", %{"id" => id}, socket) do
    viewer = socket.assigns.current_scope.user
    post = socket.assigns.post

    komentar =
      post.comments
      |> Enum.flat_map(fn akar -> [akar | akar.replies] end)
      |> Enum.find(&(&1.id == to_integer(id)))

    case komentar && Posts.delete_comment(viewer, komentar) do
      {:ok, _} ->
        {:noreply,
         socket
         |> assign(:post, Posts.get_post!(post.id))
         |> put_flash(:info, "Komentar dihapus.")}

      _ ->
        {:noreply, put_flash(socket, :error, "Komentar tidak dapat dihapus.")}
    end
  end

  def handle_event("tandai_membantu", %{"id" => id}, socket) do
    viewer = socket.assigns.current_scope.user
    post = socket.assigns.post

    komentar =
      post.comments
      |> Enum.flat_map(fn akar -> [akar | akar.replies] end)
      |> Enum.find(&(&1.id == to_integer(id)))

    case komentar && Posts.mark_helpful(viewer, komentar) do
      {:ok, _} ->
        {:noreply,
         socket
         |> assign(:post, Posts.get_post!(post.id))
         |> assign(:membantu_ids, membantu_ids(Posts.get_post!(post.id), viewer))}

      {:error, :komentar_sendiri} ->
        {:noreply, put_flash(socket, :error, "Anda tidak dapat menandai komentar sendiri.")}

      _ ->
        {:noreply, put_flash(socket, :error, "Tidak dapat menandai komentar ini.")}
    end
  end

  def handle_event("selesaikan_umpan_balik", _params, socket) do
    post = socket.assigns.post

    if Posts.can_manage?(post, socket.assigns.current_scope.user) do
      {:ok, diperbarui} = Posts.resolve_feedback(post)

      {:noreply,
       socket
       |> assign(:post, %{post | feedback_status: diperbarui.feedback_status})
       |> put_flash(:info, "Permintaan umpan balik ditandai selesai.")}
    else
      {:noreply,
       put_flash(socket, :error, "Hanya pemilik postingan yang dapat menutup permintaan.")}
    end
  end

  def handle_event("tutup_komentar", _params, socket) do
    post = socket.assigns.post

    if Posts.can_manage?(post, socket.assigns.current_scope.user) do
      {:ok, diperbarui} = Posts.toggle_comments(post)

      {:noreply, assign(socket, :post, %{post | comments_locked: diperbarui.comments_locked})}
    else
      {:noreply, put_flash(socket, :error, "Anda tidak berhak mengubah pengaturan komentar.")}
    end
  end

  defp to_integer(nilai) when is_integer(nilai), do: nilai
  defp to_integer(nilai) when is_binary(nilai), do: String.to_integer(nilai)

  ## Tampilan

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={:beranda}
      judul_halaman={"Postingan oleh #{@post.user.display_name}"}
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <.link
          navigate={~p"/feed"}
          class="inline-flex items-center gap-1.5 text-sm text-ink-muted hover:text-ink"
        >
          <.icon name="arrow-left" class="size-4" /> Kembali ke beranda
        </.link>

        <.kartu_postingan
          post={@post}
          viewer={@current_scope.user}
          liked={MapSet.member?(@penanda.liked_ids, @post.id)}
          bookmarked={MapSet.member?(@penanda.bookmarked_ids, @post.id)}
          reposted={MapSet.member?(@penanda.reposted_ids, @post.id)}
        />

        <div
          :if={
            @post.kind == "feedback" and @post.feedback_status == "open" and
              Posts.can_manage?(@post, @current_scope.user)
          }
          class="rk-card flex flex-wrap items-center gap-3 p-4"
        >
          <p class="text-sm text-ink-soft">
            Permintaan umpan balik ini masih terbuka. Tutup bila Anda sudah cukup
            mendapat masukan.
          </p>
          <button
            type="button"
            phx-click="selesaikan_umpan_balik"
            class="rk-btn rk-btn-secondary rk-btn-sm ml-auto"
          >
            <.icon name="check" class="size-4" /> Tandai selesai
          </button>
        </div>

        <%!-- Kolom komentar --%>
        <section aria-labelledby="judul-komentar" class="rk-card p-4 sm:p-5">
          <div class="flex items-center justify-between gap-3">
            <h2 id="judul-komentar" class="text-base font-semibold text-ink">
              Komentar
              <span class="ml-1 text-sm font-normal text-ink-muted">({@post.comments_count})</span>
            </h2>

            <button
              :if={Posts.can_manage?(@post, @current_scope.user)}
              type="button"
              phx-click="tutup_komentar"
              class="text-xs font-medium text-ink-muted hover:text-ink"
            >
              {if @post.comments_locked, do: "Buka komentar", else: "Tutup komentar"}
            </button>
          </div>

          <div
            :if={@post.comments_locked}
            class="mt-3 rounded-[var(--radius-field)] bg-surface-2 px-3.5 py-3 text-sm text-ink-muted"
          >
            Kolom komentar ditutup oleh pemilik postingan.
          </div>

          <.form
            :if={!@post.comments_locked}
            for={@komentar_form}
            id="komentar_form"
            phx-submit="kirim_komentar"
            class="mt-4 space-y-3"
          >
            <div :if={@balasan_untuk} class="flex items-center gap-2 text-xs text-ink-muted">
              <.icon name="corner-down-right" class="size-3.5" /> Membalas komentar
              <button
                type="button"
                phx-click="batal_balas"
                class="font-medium text-accent hover:underline"
              >
                batalkan
              </button>
            </div>

            <.input
              field={@komentar_form[:body]}
              type="textarea"
              label="Tulis komentar"
              rows="3"
              placeholder="Sampaikan masukan yang spesifik dan sopan..."
              maxlength="1000"
              required
            />

            <div class="flex justify-end">
              <.button type="submit" variant="primary" size="sm" phx-disable-with="Mengirim...">
                Kirim komentar
              </.button>
            </div>
          </.form>

          <ol :if={@post.comments != []} class="mt-5 space-y-4" role="list">
            <.komentar
              :for={komentar <- @post.comments}
              komentar={komentar}
              viewer={@current_scope.user}
              membantu_ids={@membantu_ids}
            />
          </ol>

          <p :if={@post.comments == []} class="mt-5 text-sm text-ink-muted">
            Belum ada komentar. Jadilah yang pertama memberi masukan.
          </p>
        </section>
      </div>
    </Layouts.app>
    """
  end

  attr :komentar, :map, required: true
  attr :viewer, :map, default: nil
  attr :membantu_ids, :any, required: true

  defp komentar(assigns) do
    assigns =
      assign(assigns,
        sendiri: assigns.viewer && assigns.viewer.id == assigns.komentar.user_id,
        membantu: MapSet.member?(assigns.membantu_ids, assigns.komentar.id)
      )

    ~H"""
    <li class="border-l-2 border-line pl-3">
      <div class="flex items-start gap-2.5">
        <.avatar user={@komentar.user} size="xs" />
        <div class="min-w-0 flex-1">
          <div class="flex flex-wrap items-center gap-x-2 gap-y-0.5 text-xs">
            <.link
              navigate={~p"/u/#{@komentar.user.username}"}
              class="font-semibold text-ink hover:text-accent"
            >
              {@komentar.user.display_name}
            </.link>
            <.waktu at={@komentar.inserted_at} />
            <span :if={@komentar.helpful_count > 0} class="rk-badge rk-badge-sage">
              <RuangKaryaWeb.Components.Icon.icon name="check-check" class="size-3" />
              {@komentar.helpful_count} membantu
            </span>
          </div>

          <.teks_kaya body={@komentar.body} class="mt-1 text-sm leading-relaxed text-ink-soft" />

          <div class="mt-1.5 flex flex-wrap items-center gap-3 text-xs text-ink-muted">
            <button
              :if={@viewer && @komentar.depth < Comment.kedalaman_maksimal()}
              type="button"
              phx-click="balas"
              phx-value-id={@komentar.id}
              class="hover:text-ink"
            >
              Balas
            </button>

            <button
              :if={@viewer && !@sendiri && !@membantu}
              type="button"
              phx-click="tandai_membantu"
              phx-value-id={@komentar.id}
              class="hover:text-ink"
            >
              Tandai membantu
            </button>

            <button
              :if={@sendiri || RuangKarya.Accounts.User.moderator?(@viewer)}
              type="button"
              phx-click="hapus_komentar"
              phx-value-id={@komentar.id}
              data-confirm="Hapus komentar ini?"
              class="hover:text-[var(--rk-danger)]"
            >
              Hapus
            </button>
          </div>
        </div>
      </div>

      <ol :if={@komentar.replies != []} class="mt-3 space-y-3 pl-4" role="list">
        <.komentar
          :for={balasan <- @komentar.replies}
          komentar={balasan}
          viewer={@viewer}
          membantu_ids={@membantu_ids}
        />
      </ol>
    </li>
    """
  end
end
