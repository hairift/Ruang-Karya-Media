defmodule RuangKaryaWeb.ProfileLive.Edit do
  @moduledoc """
  Penyuntingan profil publik.

  Mencakup avatar, sampul, headline, bio, lokasi, situs web, keahlian, tautan
  sosial, dan status ketersediaan. Unggahan gambar memakai jalur yang sama
  dengan formulir proyek: divalidasi di server, diperkecil, dan disimpan dengan
  nama berkas acak.

  Jumlah keahlian dan tautan dibatasi di context agar halaman profil tidak
  berubah menjadi daftar panjang tanpa akhir.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.{Media, Profiles}

  @impl true
  def mount(_params, _session, socket) do
    socket = assign(socket, :page_title, "Sunting profil")

    user = socket.assigns.current_scope.user
    profil = Profiles.get_or_create_profile(user)

    {:ok,
     socket
     |> assign(:user, user)
     |> assign(:profil, profil)
     |> assign(:form, to_form(Profiles.change_profile(profil), as: "profile"))
     |> assign(:keahlian_form, to_form(%{"name" => ""}, as: "skill"))
     |> assign(:tautan_form, to_form(%{"label" => "", "url" => ""}, as: "link"))
     |> assign(:keahlian, Profiles.list_skills(user.id))
     |> assign(:tautan, Profiles.list_links(user.id))
     |> allow_upload(:avatar,
       accept: Media.ekstensi_diterima(),
       max_entries: 1,
       max_file_size: Media.ukuran_maksimal(),
       auto_upload: true,
       progress: &progres_unggah/3
     )
     |> allow_upload(:sampul,
       accept: Media.ekstensi_diterima(),
       max_entries: 1,
       max_file_size: Media.ukuran_maksimal(),
       auto_upload: true,
       progress: &progres_unggah/3
     )}
  end

  @impl true
  def handle_event("validate", %{"profile" => params}, socket) do
    changeset =
      socket.assigns.profil
      |> Profiles.change_profile(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(changeset, as: "profile"))}
  end

  def handle_event("simpan", %{"profile" => params}, socket) do
    case Profiles.update_profile(socket.assigns.profil, params) do
      {:ok, profil} ->
        {:noreply,
         socket
         |> assign(:profil, profil)
         |> put_flash(:info, "Profil diperbarui.")
         |> push_navigate(to: ~p"/u/#{socket.assigns.user.username}")}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset, as: "profile"))}
    end
  end

  @doc """
  Menyimpan avatar dan sampul begitu berkas dipilih.

  Unggahan sengaja tidak menunggu tombol simpan pada formulir teks: pengguna
  melihat hasilnya langsung, dan tidak kehilangan gambar bila menutup halaman
  tanpa menekan simpan.
  """
  # Berkas langsung diunggah begitu dipilih (`auto_upload: true`). Perubahan
  # formulir hanya menandai bahwa unggahan dimulai; penyimpanan dilakukan pada
  # laporan progres ketika berkas benar-benar selesai diterima.
  def handle_event("unggah_gambar", _params, socket), do: {:noreply, socket}

  def handle_event("hapus_avatar", _params, socket) do
    {:ok, profil} = Profiles.update_avatar(socket.assigns.profil, nil)
    {:noreply, assign(socket, :profil, profil)}
  end

  def handle_event("hapus_sampul", _params, socket) do
    {:ok, profil} = Profiles.update_cover(socket.assigns.profil, nil)
    {:noreply, assign(socket, :profil, profil)}
  end

  def handle_event("tambah_keahlian", %{"skill" => %{"name" => nama}}, socket) do
    case Profiles.add_skill(socket.assigns.user, nama) do
      {:ok, _} ->
        {:noreply,
         socket
         |> assign(:keahlian, Profiles.list_skills(socket.assigns.user.id))
         |> assign(:keahlian_form, to_form(%{"name" => ""}, as: "skill"))
         |> put_flash(:info, "Keahlian ditambahkan.")}

      {:error, :batas_tercapai} ->
        {:noreply, put_flash(socket, :error, "Jumlah keahlian sudah mencapai batas.")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Keahlian tidak dapat ditambahkan.")}
    end
  end

  def handle_event("hapus_keahlian", %{"id" => id}, socket) do
    Profiles.delete_skill(socket.assigns.user, id)
    {:noreply, assign(socket, :keahlian, Profiles.list_skills(socket.assigns.user.id))}
  end

  def handle_event("tambah_tautan", %{"link" => params}, socket) do
    case Profiles.add_link(socket.assigns.user, params) do
      {:ok, _} ->
        {:noreply,
         socket
         |> assign(:tautan, Profiles.list_links(socket.assigns.user.id))
         |> assign(:tautan_form, to_form(%{"label" => "", "url" => ""}, as: "link"))
         |> put_flash(:info, "Tautan ditambahkan.")}

      {:error, :batas_tercapai} ->
        {:noreply, put_flash(socket, :error, "Jumlah tautan sudah mencapai batas.")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :tautan_form, to_form(changeset, as: "link"))}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Tautan tidak dapat ditambahkan.")}
    end
  end

  def handle_event("hapus_tautan", %{"id" => id}, socket) do
    Profiles.delete_link(socket.assigns.user, id)
    {:noreply, assign(socket, :tautan, Profiles.list_links(socket.assigns.user.id))}
  end

  # Berkas disimpan tepat ketika unggahan selesai, bukan saat berkas dipilih.
  # Tanpa langkah ini berkas hanya singgah di berkas sementara dan tidak pernah
  # tercatat pada profil.
  defp progres_unggah(:avatar, entri, socket) do
    if entri.done?, do: {:noreply, simpan_avatar(socket)}, else: {:noreply, socket}
  end

  defp progres_unggah(:sampul, entri, socket) do
    if entri.done?, do: {:noreply, simpan_sampul(socket)}, else: {:noreply, socket}
  end

  defp simpan_avatar(socket) do
    hasil =
      consume_uploaded_entries(socket, :avatar, fn %{path: path}, entry ->
        unggahan = %Plug.Upload{
          path: path,
          filename: entry.client_name,
          content_type: entry.client_type
        }

        case Media.proses_avatar(unggahan) do
          {:ok, media} -> {:ok, media.path}
          {:error, _} -> {:postpone, :gagal}
        end
      end)

    case hasil do
      [path | _] ->
        Media.hapus(socket.assigns.profil.avatar_path)

        case Profiles.update_avatar(socket.assigns.profil, path) do
          {:ok, profil} ->
            socket
            |> assign(:profil, profil)
            |> put_flash(:info, "Avatar diperbarui.")

          {:error, _} ->
            put_flash(socket, :error, "Avatar gagal disimpan.")
        end

      _ ->
        socket
    end
  end

  defp simpan_sampul(socket) do
    hasil =
      consume_uploaded_entries(socket, :sampul, fn %{path: path}, entry ->
        unggahan = %Plug.Upload{
          path: path,
          filename: entry.client_name,
          content_type: entry.client_type
        }

        case Media.proses(unggahan) do
          {:ok, media} -> {:ok, media.path}
          {:error, _} -> {:postpone, :gagal}
        end
      end)

    case hasil do
      [path | _] ->
        Media.hapus(socket.assigns.profil.cover_path)

        case Profiles.update_cover(socket.assigns.profil, path) do
          {:ok, profil} ->
            socket
            |> assign(:profil, profil)
            |> put_flash(:info, "Sampul diperbarui.")

          {:error, _} ->
            put_flash(socket, :error, "Sampul gagal disimpan.")
        end

      _ ->
        socket
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={nil}
      judul_halaman="Sunting profil"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <div class="flex items-center justify-between gap-3">
          <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">Sunting profil</h1>

          <.link navigate={~p"/u/#{@user.username}"} class="text-sm text-ink-muted hover:text-ink">
            Lihat profil
          </.link>
        </div>
        <%!-- Gambar profil. Formulir tersendiri agar unggahan langsung tersimpan. --%>
        <form
          id="gambar_form"
          phx-change="unggah_gambar"
          class="rk-card space-y-4 p-4 sm:p-5"
          aria-labelledby="judul-gambar"
        >
          <div class="flex items-start justify-between gap-3">
            <h2 id="judul-gambar" class="text-base font-semibold text-ink">Foto dan sampul</h2>

            <p class="text-xs text-ink-muted">Tersimpan otomatis setelah dipilih</p>
          </div>

          <div class="flex flex-wrap items-start gap-5">
            <div class="space-y-2">
              <p class="rk-label">Avatar</p>

              <div class="flex items-center gap-3">
                <.avatar user={Map.put(@user, :profile, @profil)} size="lg" />
                <div class="space-y-2">
                  <label
                    for={@uploads.avatar.ref}
                    class="rk-btn rk-btn-secondary rk-btn-sm cursor-pointer"
                  >
                    Pilih avatar
                  </label>

                  <button
                    :if={@profil.avatar_path}
                    type="button"
                    phx-click="hapus_avatar"
                    data-confirm="Hapus avatar?"
                    class="rk-btn rk-btn-ghost rk-btn-sm block text-[var(--rk-danger)]"
                  >
                    Hapus
                  </button>
                </div>
              </div>
              <.live_file_input upload={@uploads.avatar} class="sr-only" />
              <p :for={pesan <- upload_errors(@uploads.avatar)} class="rk-error" role="alert">
                <.icon name="circle-alert" class="mt-0.5 size-3.5 shrink-0" />
                <span>{pesan_unggahan(pesan)}</span>
              </p>
            </div>

            <div class="min-w-0 flex-1 space-y-2">
              <p class="rk-label">Sampul</p>

              <div class="flex items-center gap-3">
                <div class="h-16 w-40 overflow-hidden rounded-[var(--radius-field)] bg-surface-2">
                  <img
                    :if={@profil.cover_path}
                    src={RuangKarya.Storage.url(@profil.cover_path)}
                    alt="Sampul profil"
                    class="size-full object-cover"
                  />
                </div>

                <div class="space-y-2">
                  <label
                    for={@uploads.sampul.ref}
                    class="rk-btn rk-btn-secondary rk-btn-sm cursor-pointer"
                  >
                    Pilih sampul
                  </label>

                  <button
                    :if={@profil.cover_path}
                    type="button"
                    phx-click="hapus_sampul"
                    data-confirm="Hapus sampul?"
                    class="rk-btn rk-btn-ghost rk-btn-sm block text-[var(--rk-danger)]"
                  >
                    Hapus
                  </button>
                </div>
              </div>
              <.live_file_input upload={@uploads.sampul} class="sr-only" />
              <p :for={pesan <- upload_errors(@uploads.sampul)} class="rk-error" role="alert">
                <.icon name="circle-alert" class="mt-0.5 size-3.5 shrink-0" />
                <span>{pesan_unggahan(pesan)}</span>
              </p>
            </div>
          </div>
        </form>
        <%!-- Data profil --%>
        <.form
          for={@form}
          id="profil_form"
          phx-change="validate"
          phx-submit="simpan"
          class="rk-card space-y-4 p-4 sm:p-5"
        >
          <h2 class="text-base font-semibold text-ink">Tentang Anda</h2>

          <.input
            field={@form[:headline]}
            label="Headline"
            maxlength="140"
            placeholder="Desainer antarmuka yang fokus pada sistem desain"
          />
          <.input
            field={@form[:bio]}
            type="textarea"
            label="Bio"
            rows="5"
            maxlength="1000"
            placeholder="Apa yang Anda kerjakan, bagaimana cara Anda bekerja, dan apa yang sedang Anda pelajari."
          />
          <div class="grid gap-4 sm:grid-cols-2">
            <.input
              field={@form[:location]}
              label="Lokasi"
              maxlength="100"
              placeholder="Bandung, Indonesia"
            />
            <.input
              field={@form[:website]}
              type="url"
              label="Situs web"
              placeholder="https://contoh.com"
            />
          </div>

          <div class="grid gap-4 sm:grid-cols-2">
            <.input
              field={@form[:expertise]}
              label="Bidang keahlian"
              maxlength="120"
              placeholder="Sistem desain, aksesibilitas"
            />
            <.input
              field={@form[:availability]}
              type="select"
              label="Ketersediaan"
              options={[
                {"Tidak menyebutkan", ""},
                {"Terbuka untuk peluang kerja", "open_to_work"},
                {"Terbuka untuk kolaborasi", "open_to_collab"},
                {"Tidak menerima kolaborasi", "not_available"}
              ]}
            />
          </div>

          <.input
            field={@form[:is_private]}
            type="checkbox"
            label="Profil privat"
            hint="Karya hanya terlihat oleh pengikut. Statistik dan bagian tentang tetap tampil."
          />
          <div class="flex justify-end border-t border-line pt-4">
            <.button type="submit" variant="primary" phx-disable-with="Menyimpan...">
              Simpan profil
            </.button>
          </div>
        </.form>
        <%!-- Keahlian --%>
        <section class="rk-card space-y-4 p-4 sm:p-5" aria-labelledby="judul-keahlian">
          <h2 id="judul-keahlian" class="text-base font-semibold text-ink">Keahlian</h2>

          <p :if={@keahlian == []} class="text-sm text-ink-muted">Belum ada keahlian.</p>

          <ul :if={@keahlian != []} class="flex flex-wrap gap-2" role="list">
            <li
              :for={keahlian <- @keahlian}
              class="flex items-center gap-1.5 rounded-full border border-line bg-surface-2 px-3 py-1 text-xs"
            >
              {keahlian.name}
              <button
                type="button"
                phx-click="hapus_keahlian"
                phx-value-id={keahlian.id}
                class="text-ink-muted hover:text-[var(--rk-danger)]"
                aria-label={"Hapus keahlian " <> keahlian.name}
              >
                <.icon name="x" class="size-3" />
              </button>
            </li>
          </ul>

          <.form
            for={@keahlian_form}
            id="keahlian_form"
            phx-submit="tambah_keahlian"
            class="flex gap-2"
          >
            <div class="flex-1">
              <.input
                field={@keahlian_form[:name]}
                placeholder="Contoh: Fotografi"
                label="Keahlian baru"
                maxlength="60"
              />
            </div>
            <.button type="submit" variant="secondary" size="sm" class="self-end">Tambah</.button>
          </.form>
        </section>
        <%!-- Tautan --%>
        <section class="rk-card space-y-4 p-4 sm:p-5" aria-labelledby="judul-tautan">
          <h2 id="judul-tautan" class="text-base font-semibold text-ink">Tautan sosial</h2>

          <p :if={@tautan == []} class="text-sm text-ink-muted">Belum ada tautan.</p>

          <ul :if={@tautan != []} class="space-y-2" role="list">
            <li
              :for={tautan <- @tautan}
              class="flex items-center gap-2 rounded-[var(--radius-field)] border border-line px-3 py-2"
            >
              <.icon name="link" class="size-3.5 shrink-0 text-ink-muted" />
              <span class="min-w-0 flex-1">
                <span class="block truncate text-sm text-ink">{tautan.label || tautan.url}</span>
                <span class="block truncate text-xs text-ink-muted">{tautan.url}</span>
              </span>

              <button
                type="button"
                phx-click="hapus_tautan"
                phx-value-id={tautan.id}
                class="text-xs text-ink-muted hover:text-[var(--rk-danger)]"
              >
                Hapus
              </button>
            </li>
          </ul>

          <.form
            for={@tautan_form}
            id="tautan_form"
            phx-submit="tambah_tautan"
            class="grid gap-3 sm:grid-cols-[minmax(0,10rem)_minmax(0,1fr)_auto]"
          >
            <.input field={@tautan_form[:label]} label="Label" placeholder="GitHub" maxlength="40" />
            <.input
              field={@tautan_form[:url]}
              type="url"
              label="URL"
              placeholder="https://github.com/..."
              required
            /> <.button type="submit" variant="secondary" size="sm" class="self-end">Tambah</.button>
          </.form>
        </section>
      </div>
    </Layouts.app>
    """
  end

  defp pesan_unggahan(:too_large), do: "berkas melebihi 8 MB"
  defp pesan_unggahan(:not_accepted), do: "format berkas tidak didukung"
  defp pesan_unggahan(:too_many_files), do: "hanya satu berkas yang dapat diunggah"
  defp pesan_unggahan(_), do: "berkas tidak dapat diunggah"
end
