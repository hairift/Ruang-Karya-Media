defmodule RuangKaryaWeb.Live.Shell do
  @moduledoc """
  Perkakas bersama untuk LiveView di dalam aplikasi.

  Menyediakan hook `on_mount` yang mengisi jumlah notifikasi dan pesan belum
  dibaca, penyegaran angka tersebut saat notifikasi baru datang, serta penangan
  aksi standar pada kartu postingan.

  Aksi postingan (`like`, `bookmark`, `repost`, `pin_post`, `delete_post`)
  dijalankan melalui context sehingga aturan otorisasi tetap berada di satu
  tempat. Bila socket memiliki assign `:posts` berupa daftar, entri yang
  berubah diganti di tempat agar tampilan tidak perlu memuat ulang halaman.
  """

  import Phoenix.Component, only: [assign: 2, assign: 3]
  import Phoenix.LiveView, only: [attach_hook: 4, connected?: 1]

  alias RuangKarya.{Messaging, Notifications, Posts}
  alias RuangKarya.Accounts.User

  @doc """
  Hook `on_mount` untuk mengisi data kerangka aplikasi.
  """
  def on_mount(:assign_shell, _params, _session, socket) do
    user = pengguna(socket)

    socket =
      assign(socket,
        jumlah_notifikasi: Notifications.unread_count(user),
        jumlah_pesan: Messaging.total_unread(user)
      )

    if user do
      Notifications.subscribe(user)

      # Lencana notifikasi pada navigasi harus berubah di halaman mana pun,
      # bukan hanya di halaman notifikasi. Hook ini berjalan sebelum
      # `handle_info/2` milik LiveView sehingga halaman yang punya penanganan
      # sendiri (misalnya daftar notifikasi) tetap mendapat pesannya.
      socket =
        if connected?(socket) do
          attach_hook(socket, :notifikasi_kerangka, :handle_info, fn
            {:notifikasi_baru, notifikasi}, socket ->
              {:cont, terima_notifikasi(socket, notifikasi)}

            _pesan, socket ->
              {:cont, socket}
          end)
        else
          socket
        end

      {:cont, socket}
    else
      {:cont, socket}
    end
  end

  @doc """
  Menyegarkan lencana setelah satu notifikasi baru diterima.

  Bila socket memiliki assign `:notifikasi` berupa daftar, entri baru
  ditambahkan di depan agar halaman notifikasi ikut bertambah tanpa memuat
  ulang.
  """
  def terima_notifikasi(socket, notifikasi) do
    socket =
      if Map.has_key?(socket.assigns, :notifikasi) do
        Phoenix.Component.update(socket, :notifikasi, fn daftar ->
          [notifikasi | Enum.reject(daftar, &(&1.id == notifikasi.id))]
        end)
      else
        socket
      end

    assign(socket, :jumlah_notifikasi, Notifications.unread_count(pengguna(socket)))
  end

  defp pengguna(socket) do
    case socket.assigns[:current_scope] do
      %{user: %User{} = user} -> user
      _ -> nil
    end
  end

  @doc "Menyegarkan angka notifikasi dan pesan belum dibaca."
  def refresh_counts(socket) do
    user = pengguna(socket)

    assign(socket,
      jumlah_notifikasi: Notifications.unread_count(user),
      jumlah_pesan: Messaging.total_unread(user)
    )
  end

  @doc """
  Menangani aksi standar pada kartu postingan.

  Mengembalikan `{:noreply, socket}` bila aksi dikenali. Pemanggil dapat
  memakai pola `case` sederhana karena seluruh aksi yang didukung selalu
  menghasilkan `{:noreply, socket}`.
  """
  def tangani_aksi_postingan("like", %{"id" => id}, socket) do
    user = pengguna(socket)
    post = ambil_postingan(socket, id)

    cond do
      is_nil(user) ->
        {:noreply, socket}

      is_nil(post) ->
        {:noreply, socket}

      Posts.liked?(user, post) ->
        Posts.unlike(user, post)

        {:noreply,
         socket
         |> perbarui_postingan(id, %{likes_count: max(post.likes_count - 1, 0)})
         |> ubah_penanda(:liked_ids, post.id, false)}

      true ->
        Posts.like(user, post)

        {:noreply,
         socket
         |> perbarui_postingan(id, %{likes_count: post.likes_count + 1})
         |> ubah_penanda(:liked_ids, post.id, true)}
    end
  end

  def tangani_aksi_postingan("bookmark", %{"id" => id}, socket) do
    user = pengguna(socket)
    post = ambil_postingan(socket, id)

    cond do
      is_nil(user) or is_nil(post) ->
        {:noreply, socket}

      Posts.bookmarked?(user, post) ->
        Posts.unbookmark(user, post)

        {:noreply,
         socket
         |> perbarui_postingan(id, %{bookmarks_count: max(post.bookmarks_count - 1, 0)})
         |> ubah_penanda(:bookmarked_ids, post.id, false)}

      true ->
        Posts.bookmark(user, post)

        {:noreply,
         socket
         |> perbarui_postingan(id, %{bookmarks_count: post.bookmarks_count + 1})
         |> ubah_penanda(:bookmarked_ids, post.id, true)}
    end
  end

  def tangani_aksi_postingan("repost", %{"id" => id}, socket) do
    user = pengguna(socket)
    post = ambil_postingan(socket, id)

    cond do
      is_nil(user) or is_nil(post) ->
        {:noreply, socket}

      Posts.reposted?(user, post) ->
        Posts.unrepost(user, post)

        {:noreply,
         socket
         |> perbarui_postingan(id, %{reposts_count: max(post.reposts_count - 1, 0)})
         |> ubah_penanda(:reposted_ids, post.id, false)}

      true ->
        case Posts.repost(user, post) do
          {:ok, _} ->
            {:noreply,
             socket
             |> perbarui_postingan(id, %{reposts_count: post.reposts_count + 1})
             |> ubah_penanda(:reposted_ids, post.id, true)}

          {:error, _} ->
            {:noreply, socket}
        end
    end
  end

  def tangani_aksi_postingan("pin_post", %{"id" => id}, socket) do
    user = pengguna(socket)
    post = ambil_postingan(socket, id)

    if user && post && Posts.can_manage?(post, user) do
      {:ok, diperbarui} = Posts.toggle_pin(post)
      {:noreply, perbarui_postingan(socket, id, %{pinned: diperbarui.pinned})}
    else
      {:noreply, socket}
    end
  end

  def tangani_aksi_postingan("delete_post", %{"id" => id}, socket) do
    user = pengguna(socket)
    post = ambil_postingan(socket, id)

    if user && post && Posts.can_manage?(post, user) do
      {:ok, _} = Posts.delete_post(post)

      socket =
        socket
        |> hapus_dari_daftar(id)
        |> Phoenix.LiveView.put_flash(:info, "Postingan berhasil dihapus.")

      {:noreply, socket}
    else
      {:noreply,
       Phoenix.LiveView.put_flash(socket, :error, "Anda tidak berhak menghapus postingan ini.")}
    end
  end

  def tangani_aksi_postingan("share", %{"id" => id}, socket) do
    url = RuangKaryaWeb.Endpoint.url() <> "/posts/#{id}"
    {:noreply, Phoenix.LiveView.push_event(socket, "salin_tautan", %{tautan: url})}
  end

  def tangani_aksi_postingan(_event, _params, socket), do: {:noreply, socket}

  ## Pembantu internal

  defp ambil_postingan(socket, id) do
    id = to_integer(id)

    cond do
      is_map(socket.assigns[:post]) and socket.assigns.post.id == id ->
        socket.assigns.post

      is_list(socket.assigns[:posts]) ->
        Enum.find(socket.assigns.posts, &(&1.id == id))

      true ->
        Posts.get_post(id)
    end
  end

  defp perbarui_postingan(socket, id, perubahan) do
    id = to_integer(id)

    socket =
      if is_map(socket.assigns[:post]) and socket.assigns.post.id == id do
        assign(socket, :post, Map.merge(socket.assigns.post, perubahan))
      else
        socket
      end

    if is_list(socket.assigns[:posts]) do
      posts =
        Enum.map(socket.assigns.posts, fn post ->
          if post.id == id, do: Map.merge(post, perubahan), else: post
        end)

      assign(socket, :posts, posts)
    else
      socket
    end
  end

  # Menambah atau membuang id dari kumpulan penanda (`liked_ids`,
  # `bookmarked_ids`, `reposted_ids`) sehingga ikon pada kartu langsung berubah
  # tanpa menunggu halaman dimuat ulang.
  defp ubah_penanda(socket, kunci, id, aktif?) do
    case socket.assigns[:penanda] do
      %{} = penanda ->
        ids = Map.get(penanda, kunci) || MapSet.new()
        baru = if aktif?, do: MapSet.put(ids, id), else: MapSet.delete(ids, id)
        assign(socket, :penanda, Map.put(penanda, kunci, baru))

      _ ->
        socket
    end
  end

  defp hapus_dari_daftar(socket, id) do
    id = to_integer(id)

    if is_list(socket.assigns[:posts]) do
      assign(socket, :posts, Enum.reject(socket.assigns.posts, &(&1.id == id)))
    else
      socket
    end
  end

  defp to_integer(nilai) when is_integer(nilai), do: nilai
  defp to_integer(nilai) when is_binary(nilai), do: String.to_integer(nilai)

  @doc """
  Menghitung penanda like, simpanan, dan bagikan ulang untuk sekumpulan
  postingan.

  Tiga query dipakai untuk seluruh daftar sehingga tidak terjadi N+1.
  """
  def muat_penanda(posts, user) do
    ids = Enum.map(posts, & &1.id)

    %{
      liked_ids: Posts.liked_post_ids(user, ids),
      bookmarked_ids: Posts.bookmarked_post_ids(user, ids),
      reposted_ids: Posts.reposted_post_ids(user, ids)
    }
  end
end
