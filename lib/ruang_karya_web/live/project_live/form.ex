defmodule RuangKaryaWeb.ProjectLive.Form do
  @moduledoc """
  Formulir pembuatan dan penyuntingan proyek.

  Selain data teks, formulir menangani unggahan sampul. Sampul diproses menjadi
  dua berkas: gambar utama untuk halaman detail dan thumbnail untuk kartu daftar,
  sehingga daftar proyek tidak memuat gambar berukuran penuh.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.{Kategori, Media, Projects}
  alias RuangKarya.Projects.Project

  @impl true
  def mount(params, _session, socket) do
    viewer = socket.assigns.current_scope.user

    case muat_proyek(socket, params, viewer) do
      {:ok, proyek} ->
        {:ok,
         socket
         |> assign(:proyek, proyek)
         |> assign(:form, to_form(Projects.change_project(proyek), as: "project"))
         |> assign(:kategori_opsi, [{"Tanpa kategori", ""} | Kategori.opsi()])
         |> assign(:status_opsi, Project.opsi_status())
         |> allow_upload(:sampul,
           accept: Media.ekstensi_diterima(),
           max_entries: 1,
           max_file_size: Media.ukuran_maksimal()
         )}

      {:error, :tidak_ditemukan} ->
        {:ok,
         socket
         |> put_flash(:error, "Proyek tidak ditemukan.")
         |> push_navigate(to: ~p"/projects")}

      {:error, :tidak_diizinkan} ->
        {:ok,
         socket
         |> put_flash(:error, "Anda tidak berhak menyunting proyek ini.")
         |> push_navigate(to: ~p"/projects")}
    end
  end

  # Rute menyunting memakai slug, sedangkan formulir baru belum memiliki proyek.
  defp muat_proyek(socket, params, viewer) do
    case socket.assigns.live_action do
      :edit ->
        case Projects.get_project_by_slug(params["slug"]) do
          nil ->
            {:error, :tidak_ditemukan}

          proyek ->
            if Projects.can_manage?(proyek, viewer) do
              {:ok, proyek}
            else
              {:error, :tidak_diizinkan}
            end
        end

      _ ->
        {:ok, %Project{user_id: viewer.id}}
    end
  end

  @impl true
  def handle_event("validate", %{"project" => params}, socket) do
    changeset =
      socket.assigns.proyek
      |> Projects.change_project(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(changeset, as: "project"))}
  end

  def handle_event("hapus_sampul", _params, socket) do
    proyek = socket.assigns.proyek

    if Projects.can_manage?(proyek, socket.assigns.current_scope.user) do
      if proyek.cover_path, do: RuangKarya.Storage.hapus(proyek.cover_path)
      if proyek.thumb_path, do: RuangKarya.Storage.hapus(proyek.thumb_path)

      {:ok, proyek} = Projects.update_cover(proyek, nil, nil)

      {:noreply,
       socket
       |> assign(:proyek, proyek)
       |> put_flash(:info, "Sampul dihapus.")}
    else
      {:noreply, put_flash(socket, :error, "Anda tidak berhak mengubah sampul.")}
    end
  end

  def handle_event("simpan", %{"project" => params}, socket) do
    viewer = socket.assigns.current_scope.user

    hasil =
      case socket.assigns.live_action do
        :edit -> Projects.update_project(socket.assigns.proyek, params)
        _ -> Projects.create_project(viewer, params)
      end

    case hasil do
      {:ok, proyek} ->
        case simpan_sampul(socket, proyek) do
          :ok ->
            {:noreply,
             socket
             |> put_flash(:info, "Proyek disimpan.")
             |> push_navigate(to: ~p"/projects/#{proyek.slug}")}

          {:error, _} ->
            {:noreply,
             socket
             |> put_flash(
               :error,
               "Proyek tersimpan, tetapi sampul gagal diproses. Gunakan JPEG, PNG, atau GIF di bawah 8 MB."
             )
             |> push_navigate(to: ~p"/projects/#{proyek.slug}")}
        end

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset, as: "project"))}
    end
  end

  @impl true
  def handle_event("cancel-upload", %{"ref" => ref}, socket) do
    {:noreply, cancel_upload(socket, :sampul, ref)}
  end

  defp simpan_sampul(socket, proyek) do
    hasil =
      consume_uploaded_entries(socket, :sampul, fn %{path: path}, entry ->
        unggahan = %Plug.Upload{
          path: path,
          filename: entry.client_name,
          content_type: entry.client_type
        }

        case Media.proses(unggahan) do
          {:ok, media} -> {:ok, media}
          {:error, _} -> {:postpone, :gagal}
        end
      end)

    case hasil do
      [media | _] ->
        case Projects.update_cover(proyek, media.path, media.thumb_path) do
          {:ok, _} -> :ok
          {:error, _} -> {:error, :gagal}
        end

      _ ->
        :ok
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={:proyek}
      judul_halaman={if @live_action == :edit, do: "Ubah proyek", else: "Proyek baru"}
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <div class="flex items-center justify-between gap-3">
          <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">
            {if @live_action == :edit, do: "Ubah proyek", else: "Proyek baru"}
          </h1>
          
          <.link
            navigate={
              if @live_action == :edit, do: ~p"/projects/#{@proyek.slug}", else: ~p"/projects"
            }
            class="text-sm text-ink-muted hover:text-ink"
          >
            Batal
          </.link>
        </div>
        
        <.form
          for={@form}
          id="proyek_form"
          phx-change="validate"
          phx-submit="simpan"
          class="space-y-4"
        >
          <div class="rk-card space-y-4 p-4 sm:p-5">
            <h2 class="text-base font-semibold text-ink">Identitas proyek</h2>
            
            <.input
              field={@form[:title]}
              label="Judul proyek"
              maxlength="140"
              placeholder="Papan pemantau kualitas udara"
              required
              phx-mounted={JS.focus()}
            />
            <.input
              field={@form[:summary]}
              type="textarea"
              label="Ringkasan"
              rows="2"
              maxlength="300"
              placeholder="Satu atau dua kalimat yang menjelaskan proyek."
              hint="Tampil pada kartu proyek di daftar dan halaman muka."
            />
            <div class="grid gap-4 sm:grid-cols-2">
              <.input
                field={@form[:category]}
                type="select"
                label="Kategori"
                options={@kategori_opsi}
              />
              <.input
                field={@form[:status]}
                type="select"
                label="Status"
                options={@status_opsi}
              />
            </div>
            
            <.input
              field={@form[:description]}
              type="textarea"
              label="Deskripsi lengkap"
              rows="8"
              maxlength="8000"
              placeholder="Latar belakang, pendekatan, tantangan, dan hasil."
            />
          </div>
          
          <div class="rk-card space-y-4 p-4 sm:p-5">
            <h2 class="text-base font-semibold text-ink">Sampul</h2>
            
            <div :if={@proyek.cover_path} class="flex items-center gap-3">
              <img
                src={RuangKarya.Storage.url(@proyek.thumb_path || @proyek.cover_path)}
                alt={"Sampul proyek #{@proyek.title}"}
                class="h-20 w-32 rounded-[var(--radius-field)] object-cover"
              />
              <button
                type="button"
                phx-click="hapus_sampul"
                data-confirm="Hapus sampul proyek?"
                class="rk-btn rk-btn-ghost rk-btn-sm text-[var(--rk-danger)]"
              >
                Hapus sampul
              </button>
            </div>
            
            <div class="rounded-[var(--radius-field)] border border-dashed border-line-strong bg-surface-2/60 p-4">
              <label
                for={@uploads.sampul.ref}
                class="rk-btn rk-btn-secondary rk-btn-sm cursor-pointer"
              >
                <.icon name="image-plus" class="size-4" /> {if @proyek.cover_path,
                  do: "Ganti sampul",
                  else: "Pilih sampul"}
              </label>
              
              <p class="rk-hint mt-2">Rasio yang disarankan 21:9. Maksimal 8 MB.</p>
              
              <.live_file_input
                upload={@uploads.sampul}
                class="sr-only"
              />
              <div
                :for={entry <- @uploads.sampul.entries}
                class="mt-2 flex items-center gap-2 text-xs"
              >
                <span class="truncate text-ink-soft">{entry.client_name}</span>
                <button
                  type="button"
                  phx-click="cancel-upload"
                  phx-value-ref={entry.ref}
                  class="ml-auto font-medium text-[var(--rk-danger)]"
                >
                  Batalkan
                </button>
              </div>
              
              <p :for={pesan <- upload_errors(@uploads.sampul)} class="rk-error" role="alert">
                <.icon name="circle-alert" class="mt-0.5 size-3.5 shrink-0" />
                <span>{pesan_unggahan(pesan)}</span>
              </p>
            </div>
          </div>
          
          <div class="rk-card space-y-4 p-4 sm:p-5">
            <h2 class="text-base font-semibold text-ink">Detail teknis</h2>
            
            <div class="grid gap-4 sm:grid-cols-2">
              <.input
                field={@form[:technologies]}
                label="Teknologi"
                maxlength="300"
                placeholder="Elixir, Phoenix, MariaDB"
                hint="Pisahkan dengan koma."
              />
              <.input
                field={@form[:tools]}
                label="Alat"
                maxlength="300"
                placeholder="Figma, VS Code, Blender"
                hint="Pisahkan dengan koma."
              />
            </div>
            
            <div class="grid gap-4 sm:grid-cols-2">
              <.input field={@form[:started_on]} type="date" label="Tanggal mulai" />
              <.input field={@form[:ended_on]} type="date" label="Tanggal selesai" />
            </div>
            
            <div class="grid gap-4 sm:grid-cols-3">
              <.input
                field={@form[:project_url]}
                type="url"
                label="Situs proyek"
                placeholder="https://contoh.com"
              />
              <.input
                field={@form[:github_url]}
                type="url"
                label="Repositori"
                placeholder="https://github.com/..."
              />
              <.input
                field={@form[:demo_url]}
                type="url"
                label="Demo"
                placeholder="https://demo.contoh.com"
              />
            </div>
            
            <.input
              field={@form[:is_public]}
              type="checkbox"
              label="Tampilkan proyek kepada publik"
              hint="Bila dimatikan, proyek hanya terlihat oleh Anda dan anggota tim."
            />
          </div>
          
          <div class="flex justify-end gap-2">
            <.button type="submit" variant="primary" phx-disable-with="Menyimpan...">
              {if @live_action == :edit, do: "Simpan perubahan", else: "Buat proyek"}
            </.button>
          </div>
        </.form>
      </div>
    </Layouts.app>
    """
  end

  defp pesan_unggahan(:too_large), do: "berkas melebihi 8 MB"
  defp pesan_unggahan(:not_accepted), do: "format berkas tidak didukung"
  defp pesan_unggahan(:too_many_files), do: "hanya satu sampul yang dapat diunggah"
  defp pesan_unggahan(_), do: "berkas tidak dapat diunggah"
end
