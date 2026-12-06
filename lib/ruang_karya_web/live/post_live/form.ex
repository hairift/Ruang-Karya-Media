defmodule RuangKaryaWeb.PostLive.Form do
  @moduledoc """
  Formulir pembuatan dan penyuntingan postingan.

  Satu formulir menangani enam jenis konten. Kolom khusus permintaan umpan balik
  hanya muncul ketika jenisnya dipilih, sehingga pengguna tidak melihat kolom
  yang tidak relevan.

  Unggahan gambar divalidasi di server: jenis berkas ditentukan dari isi berkas,
  bukan dari `content_type`, dan gambar diperkecil sebelum disimpan. Berkas yang
  gagal diproses tidak pernah tersimpan.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.{Kategori, Media, Posts}
  alias RuangKarya.Posts.Post

  @impl true
  def mount(params, _session, socket) do
    viewer = socket.assigns.current_scope.user

    {post, perubahan} =
      case socket.assigns.live_action do
        :edit ->
          post = Posts.get_post!(params["id"])

          if Posts.can_manage?(post, viewer) do
            {post, %{}}
          else
            {nil, :tidak_diizinkan}
          end

        _ ->
          {%Post{user_id: viewer.id}, %{}}
      end

    if is_nil(post) do
      {:ok,
       socket
       |> put_flash(:error, "Anda tidak berhak menyunting postingan ini.")
       |> push_navigate(to: ~p"/feed")}
    else
      changeset = Post.changeset(post, perubahan)

      {:ok,
       socket
       |> assign(:post, post)
       |> assign(:form, to_form(changeset, as: "post"))
       |> assign(:kategori_opsi, [{"Tanpa kategori", ""} | Kategori.opsi()])
       |> assign(:jenis_opsi, jenis_opsi())
       |> assign(:umpan_opsi, Post.opsi_umpan_balik())
       |> assign(:visibilitas_opsi, Post.opsi_visibilitas())
       |> allow_upload(:foto,
         accept: Media.ekstensi_diterima(),
         max_entries: 4,
         max_file_size: Media.ukuran_maksimal()
       )}
    end
  end

  defp jenis_opsi do
    [
      {"Teks", "text"},
      {"Gambar tunggal", "image"},
      {"Galeri", "gallery"},
      {"Pembaruan proyek", "project_update"},
      {"Pameran karya", "showcase"},
      {"Permintaan umpan balik", "feedback"}
    ]
  end

  @impl true
  def handle_event("validate", %{"post" => params}, socket) do
    changeset =
      socket.assigns.post
      |> Post.changeset(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(changeset, as: "post"))}
  end

  def handle_event("hapus_media", %{"id" => id}, socket) do
    post = socket.assigns.post

    case Posts.delete_media(post, id) do
      {:ok, _} ->
        {:noreply,
         socket
         |> assign(:post, Posts.get_post!(post.id))
         |> put_flash(:info, "Gambar dihapus.")}

      _ ->
        {:noreply, put_flash(socket, :error, "Gambar tidak dapat dihapus.")}
    end
  end

  def handle_event("simpan", %{"post" => params, "aksi" => aksi}, socket) do
    params = terapkan_status(params, aksi)
    simpan(socket, params)
  end

  def handle_event("simpan", %{"post" => params}, socket) do
    simpan(socket, terapkan_status(params, "terbitkan"))
  end

  @impl true
  def handle_event("cancel-upload", %{"ref" => ref}, socket) do
    {:noreply, cancel_upload(socket, :foto, ref)}
  end

  defp terapkan_status(params, "draf"), do: Map.put(params, "status", "draft")
  defp terapkan_status(params, _), do: Map.put(params, "status", "published")

  defp simpan(socket, params) do
    viewer = socket.assigns.current_scope.user
    post = socket.assigns.post

    hasil =
      case socket.assigns.live_action do
        :edit -> Posts.update_post(post, params)
        _ -> Posts.create_post(viewer, params)
      end

    case hasil do
      {:ok, tersimpan} ->
        case simpan_unggahan(socket, tersimpan) do
          :ok ->
            pesan =
              if tersimpan.status == "draft", do: "Draf disimpan.", else: "Postingan diterbitkan."

            {:noreply,
             socket
             |> put_flash(:info, pesan)
             |> push_navigate(to: ~p"/posts/#{tersimpan.id}")}

          {:error, :gagal_unggah} ->
            {:noreply,
             socket
             |> put_flash(
               :error,
               "Postingan tersimpan, tetapi sebagian gambar gagal diproses. " <>
                 "Pastikan berkas berupa JPEG, PNG, atau GIF di bawah 8 MB."
             )
             |> push_navigate(to: ~p"/posts/#{tersimpan.id}")}
        end

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset, as: "post"))}
    end
  end

  # Setiap gambar diproses satu per satu. Bila salah satu gagal, gambar lain yang
  # sudah tersimpan tetap dipertahankan agar pengguna tidak kehilangan seluruh
  # unggahannya.
  defp simpan_unggahan(socket, post) do
    hasil =
      consume_uploaded_entries(socket, :foto, fn %{path: path}, entry ->
        unggahan = %Plug.Upload{
          path: path,
          filename: entry.client_name,
          content_type: entry.client_type
        }

        case Media.proses(unggahan) do
          {:ok, media} -> {:ok, Map.put(media, :alt_text, entry.client_name)}
          {:error, _} -> {:postpone, :gagal}
        end
      end)

    berhasil = Enum.reject(hasil, &(&1 == :gagal))

    if berhasil != [] do
      case Posts.add_media(post, berhasil) do
        {:ok, _} -> :ok
        _ -> {:error, :gagal_unggah}
      end
    else
      :ok
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={:beranda}
      judul_halaman={if @live_action == :edit, do: "Ubah postingan", else: "Postingan baru"}
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <div class="flex items-center justify-between gap-3">
          <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">
            {if @live_action == :edit, do: "Ubah postingan", else: "Postingan baru"}
          </h1>

          <.link
            navigate={if @live_action == :edit, do: ~p"/posts/#{@post.id}", else: ~p"/feed"}
            class="text-sm text-ink-muted hover:text-ink"
          >
            Batal
          </.link>
        </div>

        <.form
          for={@form}
          id="post_form"
          phx-change="validate"
          phx-submit="simpan"
          class="rk-card space-y-4 p-4 sm:p-5"
        >
          <.input
            field={@form[:kind]}
            type="select"
            label="Jenis konten"
            options={@jenis_opsi}
            required
          />
          <.input
            field={@form[:body]}
            type="textarea"
            label="Isi postingan"
            rows="7"
            maxlength="5000"
            placeholder="Ceritakan proses, keputusan desain, atau bagian yang membuat Anda buntu..."
            hint="Tagar ditulis dengan # dan sebutan dengan @. Keduanya otomatis dikenali."
          />
          <.input
            :if={@form[:kind].value == "feedback"}
            field={@form[:feedback_type]}
            type="select"
            label="Jenis umpan balik yang diharapkan"
            options={@umpan_opsi}
            hint="Pilih yang paling spesifik agar masukan yang masuk lebih terarah."
          />
          <div class="grid gap-4 sm:grid-cols-2">
            <.input
              field={@form[:category]}
              type="select"
              label="Kategori"
              options={@kategori_opsi}
            />
            <.input
              field={@form[:visibility]}
              type="select"
              label="Siapa yang dapat melihat"
              options={@visibilitas_opsi}
            />
          </div>
          <%!-- Unggahan gambar --%>
          <div>
            <p class="rk-label">Gambar</p>

            <p class="rk-hint mb-2">
              Maksimal empat gambar, masing-masing 8 MB. Format JPEG, PNG, atau GIF.
            </p>

            <div class="rounded-[var(--radius-field)] border border-dashed border-line-strong bg-surface-2/60 p-4">
              <label
                for={@uploads.foto.ref}
                class="rk-btn rk-btn-secondary rk-btn-sm cursor-pointer"
              >
                <.icon name="image-plus" class="size-4" /> Pilih gambar
              </label>

              <div
                id="pratinjau-unggahan"
                class="mt-3 grid grid-cols-4 gap-2"
                hidden
                aria-hidden="true"
              >
              </div>

              <.live_file_input
                upload={@uploads.foto}
                class="sr-only"
                data-pratinjau="pratinjau-unggahan"
                phx-hook="PratinjauGambar"
              />
            </div>

            <div :for={entry <- @uploads.foto.entries} class="mt-2 flex items-center gap-2 text-xs">
              <span class="truncate text-ink-soft">{entry.client_name}</span>
              <span :if={entry.progress > 0 and entry.progress < 100} class="text-ink-muted">
                {entry.progress}%
              </span>

              <button
                type="button"
                phx-click="cancel-upload"
                phx-value-ref={entry.ref}
                phx-target={@myself}
                class="ml-auto font-medium text-[var(--rk-danger)]"
                aria-label={"Batalkan unggahan " <> entry.client_name}
              >
                Batalkan
              </button>
            </div>

            <p
              :for={pesan <- upload_errors(@uploads.foto)}
              class="rk-error"
              role="alert"
            >
              <.icon name="circle-alert" class="mt-0.5 size-3.5 shrink-0" />
              <span>{pesan_unggahan(pesan)}</span>
            </p>
          </div>
          <%!-- Media yang sudah tersimpan pada postingan lama --%>
          <div :if={@live_action == :edit and @post.media != []}>
            <p class="rk-label">Gambar tersimpan</p>

            <ul class="mt-2 grid grid-cols-4 gap-2" role="list">
              <li :for={media <- @post.media} class="relative">
                <img
                  src={RuangKarya.Storage.url(media.thumb_path || media.path)}
                  alt={media.alt_text || "Gambar postingan"}
                  class="aspect-square w-full rounded-[var(--radius-field)] object-cover"
                />
                <button
                  type="button"
                  phx-click="hapus_media"
                  phx-value-id={media.id}
                  data-confirm="Hapus gambar ini?"
                  class="absolute right-1 top-1 flex size-6 items-center justify-center rounded-full bg-[rgb(18_24_38_/_0.7)] text-white"
                  aria-label="Hapus gambar"
                >
                  <.icon name="x" class="size-3.5" />
                </button>
              </li>
            </ul>
          </div>

          <div class="flex flex-wrap items-center justify-end gap-2 border-t border-line pt-4">
            <.button type="submit" name="aksi" value="draf" variant="ghost">
              Simpan sebagai draf
            </.button>

            <.button
              type="submit"
              name="aksi"
              value="terbitkan"
              variant="primary"
              phx-disable-with="Menyimpan..."
            >
              {if @live_action == :edit, do: "Simpan perubahan", else: "Terbitkan"}
            </.button>
          </div>
        </.form>
      </div>
    </Layouts.app>
    """
  end

  defp pesan_unggahan(:too_large), do: "berkas melebihi 8 MB"
  defp pesan_unggahan(:not_accepted), do: "format berkas tidak didukung"
  defp pesan_unggahan(:too_many_files), do: "jumlah gambar melebihi batas"
  defp pesan_unggahan(_), do: "berkas tidak dapat diunggah"
end
