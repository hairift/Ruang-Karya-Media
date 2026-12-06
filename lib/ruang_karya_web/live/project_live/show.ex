defmodule RuangKaryaWeb.ProjectLive.Show do
  @moduledoc """
  Halaman detail proyek.

  Menampilkan galeri, deskripsi, teknologi, tonggak, anggota tim, catatan
  pembaruan, dan peluang kolaborasi yang dibuka untuk proyek tersebut.

  Pengelola proyek dapat menambah tonggak, memperbarui catatan, mengelola
  anggota, dan membuka peluang kolaborasi. Semua aksi diperiksa ulang di
  context melalui `Projects.can_manage?/2`.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.{Collaborations, Profiles, Projects}
  alias RuangKarya.Projects.ProjectMember

  @impl true
  def mount(%{"slug" => slug}, _session, socket) do
    case Projects.get_project_by_slug(slug) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "Proyek tidak ditemukan.")
         |> push_navigate(to: ~p"/projects")}

      proyek ->
        viewer = socket.assigns.current_scope.user

        if Projects.can_view?(proyek, viewer) do
          {:ok,
           socket
           |> assign(:proyek, proyek)
           |> assign(:viewer, viewer)
           |> assign(:kelola, Projects.can_manage?(proyek, viewer))
           |> assign(:anggota, Projects.member?(proyek, viewer))
           |> assign(:peluang, Collaborations.list_project_opportunities(proyek.id))
           |> assign(:tonggak_form, to_form(%{"title" => "", "due_on" => ""}, as: "milestone"))
           |> assign(:catatan_form, to_form(%{"body" => ""}, as: "update"))
           |> assign(:dialog, nil)
           |> assign(:kandidat, [])
           |> assign(:pemilik_profil, Profiles.statistik(proyek.user_id))}
        else
          {:ok,
           socket
           |> put_flash(:error, "Proyek ini bersifat privat.")
           |> push_navigate(to: ~p"/projects")}
        end
    end
  end

  ## Tonggak

  @impl true
  def handle_event("tambah_tonggak", %{"milestone" => params}, socket) do
    if socket.assigns.kelola do
      case Projects.add_milestone(socket.assigns.proyek, params) do
        {:ok, _} ->
          {:noreply,
           socket
           |> muat_ulang()
           |> assign(:tonggak_form, to_form(%{"title" => "", "due_on" => ""}, as: "milestone"))
           |> put_flash(:info, "Tonggak ditambahkan.")}

        {:error, changeset} ->
          {:noreply, assign(socket, :tonggak_form, to_form(changeset, as: "milestone"))}
      end
    else
      {:noreply, put_flash(socket, :error, "Hanya pengelola proyek yang dapat menambah tonggak.")}
    end
  end

  def handle_event("selesaikan_tonggak", %{"id" => id}, socket) do
    if socket.assigns.kelola do
      Projects.toggle_milestone(socket.assigns.proyek, id)
      {:noreply, muat_ulang(socket)}
    else
      {:noreply, put_flash(socket, :error, "Anda tidak berhak mengubah tonggak.")}
    end
  end

  def handle_event("hapus_tonggak", %{"id" => id}, socket) do
    if socket.assigns.kelola do
      Projects.delete_milestone(socket.assigns.proyek, id)
      {:noreply, muat_ulang(socket)}
    else
      {:noreply, put_flash(socket, :error, "Anda tidak berhak menghapus tonggak.")}
    end
  end

  ## Catatan pembaruan

  def handle_event("tulis_catatan", %{"update" => params}, socket) do
    viewer = socket.assigns.viewer

    cond do
      is_nil(viewer) ->
        {:noreply, put_flash(socket, :error, "Masuk untuk menulis catatan.")}

      not (socket.assigns.kelola or socket.assigns.anggota) ->
        {:noreply, put_flash(socket, :error, "Hanya anggota proyek yang dapat menulis catatan.")}

      true ->
        case Projects.add_update(socket.assigns.proyek, viewer, params) do
          {:ok, _} ->
            {:noreply,
             socket
             |> muat_ulang()
             |> assign(:catatan_form, to_form(%{"body" => ""}, as: "update"))
             |> put_flash(:info, "Catatan pembaruan ditambahkan.")}

          {:error, changeset} ->
            {:noreply, assign(socket, :catatan_form, to_form(changeset, as: "update"))}
        end
    end
  end

  def handle_event("hapus_catatan", %{"id" => id}, socket) do
    case socket.assigns.viewer do
      nil ->
        {:noreply, socket}

      viewer ->
        Projects.delete_update(socket.assigns.proyek, id, viewer)
        {:noreply, muat_ulang(socket)}
    end
  end

  ## Anggota

  def handle_event("buka_tambah_anggota", _params, socket) do
    {:noreply,
     assign(socket,
       dialog: "anggota",
       kandidat: RuangKarya.Accounts.list_users(status: "active", page_size: 8)
     )}
  end

  def handle_event("tutup_dialog", _params, socket), do: {:noreply, assign(socket, :dialog, nil)}

  def handle_event("tambah_anggota", %{"user_id" => user_id, "peran" => peran}, socket) do
    cond do
      not socket.assigns.kelola ->
        {:noreply, put_flash(socket, :error, "Hanya pengelola yang dapat menambah anggota.")}

      true ->
        with %{} = pengguna <- RuangKarya.Accounts.get_user(user_id),
             {:ok, _} <- Projects.add_member(socket.assigns.proyek, pengguna, peran) do
          {:noreply,
           socket
           |> assign(:dialog, nil)
           |> muat_ulang()
           |> put_flash(:info, "#{pengguna.display_name} ditambahkan sebagai anggota.")}
        else
          _ ->
            {:noreply, put_flash(socket, :error, "Anggota tidak dapat ditambahkan.")}
        end
    end
  end

  def handle_event("hapus_anggota", %{"user_id" => user_id}, socket) do
    if socket.assigns.kelola do
      Projects.remove_member(socket.assigns.proyek, user_id)
      {:noreply, muat_ulang(socket)}
    else
      {:noreply, put_flash(socket, :error, "Anda tidak berhak mengubah anggota.")}
    end
  end

  ## Pengelolaan proyek

  def handle_event("sematkan", _params, socket) do
    if RuangKarya.Accounts.User.moderator?(socket.assigns.viewer) do
      Projects.set_featured(socket.assigns.proyek, not socket.assigns.proyek.featured)
      {:noreply, muat_ulang(socket)}
    else
      {:noreply, put_flash(socket, :error, "Hanya moderator yang dapat menyorot proyek.")}
    end
  end

  def handle_event("hapus_proyek", _params, socket) do
    if socket.assigns.kelola do
      case Projects.delete_project(socket.assigns.proyek) do
        {:ok, _} ->
          {:noreply,
           socket
           |> put_flash(:info, "Proyek dihapus.")
           |> push_navigate(to: ~p"/projects")}

        {:error, _} ->
          {:noreply, put_flash(socket, :error, "Proyek gagal dihapus.")}
      end
    else
      {:noreply, put_flash(socket, :error, "Anda tidak berhak menghapus proyek ini.")}
    end
  end

  defp muat_ulang(socket) do
    proyek = Projects.get_project_by_slug(socket.assigns.proyek.slug)

    assign(socket,
      proyek: proyek,
      kelola: Projects.can_manage?(proyek, socket.assigns.viewer),
      anggota: Projects.member?(proyek, socket.assigns.viewer),
      peluang: Collaborations.list_project_opportunities(proyek.id)
    )
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={:proyek}
      judul_halaman={@proyek.title}
      lebar="lebar"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <.link
          navigate={~p"/projects"}
          class="inline-flex items-center gap-1.5 text-sm text-ink-muted hover:text-ink"
        >
          <.icon name="arrow-left" class="size-4" /> Semua proyek
        </.link>
        <%!-- Sampul dan judul --%>
        <section class="overflow-hidden rounded-[var(--radius-card)] border border-line bg-surface">
          <div class="aspect-[21/9] bg-surface-2">
            <img
              :if={@proyek.cover_path}
              src={RuangKarya.Storage.url(@proyek.cover_path)}
              alt={"Sampul proyek #{@proyek.title}"}
              class="size-full object-cover"
            />
            <div
              :if={!@proyek.cover_path}
              class="flex size-full items-center justify-center text-ink-muted"
            >
              <.icon name="frame" class="size-10" />
            </div>
          </div>

          <div class="p-4 sm:p-6">
            <div class="flex flex-wrap items-center gap-2">
              <.lencana_proyek status={@proyek.status} />
              <.chip_kategori category={@proyek.category} />
              <span :if={@proyek.featured} class="rk-badge rk-badge-accent">
                <.icon name="star" class="size-3" /> Sorotan
              </span>
              <span :if={!@proyek.is_public} class="rk-badge rk-badge-neutral">Privat</span>
            </div>

            <h1 class="mt-3 font-display text-2xl font-semibold leading-tight tracking-tight text-ink sm:text-3xl">
              {@proyek.title}
            </h1>

            <p :if={@proyek.summary} class="mt-2 text-[0.9375rem] leading-relaxed text-ink-soft">
              {@proyek.summary}
            </p>

            <div class="mt-4 flex flex-wrap items-center gap-x-5 gap-y-3 text-xs text-ink-muted">
              <.link
                navigate={~p"/u/#{@proyek.user.username}"}
                class="flex items-center gap-2 hover:text-accent"
              >
                <.avatar user={@proyek.user} size="xs" />
                <span class="font-medium text-ink">{@proyek.user.display_name}</span>
              </.link>

              <span :if={@proyek.started_on} class="flex items-center gap-1.5">
                <.icon name="calendar" class="size-3.5" /> {RuangKaryaWeb.Components.UI.tanggal(
                  @proyek.started_on
                )}
                <span :if={@proyek.ended_on}>— {RuangKaryaWeb.Components.UI.tanggal(@proyek.ended_on)}</span>
              </span>

              <a
                :if={@proyek.project_url}
                href={@proyek.project_url}
                target="_blank"
                rel="noopener noreferrer nofollow"
                class="flex items-center gap-1.5 hover:text-accent"
              >
                <.icon name="globe" class="size-3.5" /> Situs
              </a>

              <a
                :if={@proyek.github_url}
                href={@proyek.github_url}
                target="_blank"
                rel="noopener noreferrer nofollow"
                class="flex items-center gap-1.5 hover:text-accent"
              >
                <.icon name="github" class="size-3.5" /> Repositori
              </a>

              <a
                :if={@proyek.demo_url}
                href={@proyek.demo_url}
                target="_blank"
                rel="noopener noreferrer nofollow"
                class="flex items-center gap-1.5 hover:text-accent"
              >
                <.icon name="play" class="size-3.5" /> Demo
              </a>
            </div>

            <div :if={@kelola} class="mt-4 flex flex-wrap gap-2 border-t border-line pt-4">
              <.link
                navigate={~p"/projects/#{@proyek.slug}/edit"}
                class="rk-btn rk-btn-secondary rk-btn-sm"
              >
                <.icon name="pencil" class="size-4" /> Sunting proyek
              </.link>

              <.link
                navigate={~p"/collaborations/new?project=#{@proyek.id}"}
                class="rk-btn rk-btn-secondary rk-btn-sm"
              >
                <.icon name="user-plus" class="size-4" /> Buka peluang
              </.link>

              <button
                type="button"
                phx-click="buka_tambah_anggota"
                class="rk-btn rk-btn-ghost rk-btn-sm"
              >
                <.icon name="users" class="size-4" /> Kelola anggota
              </button>

              <button
                :if={RuangKarya.Accounts.User.moderator?(@viewer)}
                type="button"
                phx-click="sematkan"
                class="rk-btn rk-btn-ghost rk-btn-sm"
              >
                <.icon name="star" class="size-4" /> {if @proyek.featured,
                  do: "Lepas sorotan",
                  else: "Sorot proyek"}
              </button>

              <button
                type="button"
                phx-click="hapus_proyek"
                data-confirm="Hapus proyek ini beserta seluruh isinya?"
                class="rk-btn rk-btn-ghost rk-btn-sm ml-auto text-[var(--rk-danger)]"
              >
                <.icon name="trash-2" class="size-4" /> Hapus
              </button>
            </div>
          </div>
        </section>

        <div class="grid gap-5 lg:grid-cols-[minmax(0,1fr)_18rem]">
          <div class="space-y-5">
            <%!-- Deskripsi --%>
            <section class="rk-card p-4 sm:p-5" aria-labelledby="judul-deskripsi">
              <h2 id="judul-deskripsi" class="text-base font-semibold text-ink">Tentang proyek</h2>

              <p
                :if={@proyek.description}
                class="mt-3 whitespace-pre-line text-sm leading-relaxed text-ink-soft"
              >
                {@proyek.description}
              </p>

              <p :if={!@proyek.description} class="mt-3 text-sm text-ink-muted">
                Deskripsi proyek belum diisi.
              </p>
            </section>
            <%!-- Galeri --%>
            <section
              :if={@proyek.media != []}
              class="rk-card p-4 sm:p-5"
              aria-labelledby="judul-galeri"
            >
              <h2 id="judul-galeri" class="text-base font-semibold text-ink">Galeri</h2>

              <div class="mt-3 grid grid-cols-2 gap-2 sm:grid-cols-3">
                <figure
                  :for={media <- @proyek.media}
                  class="overflow-hidden rounded-[var(--radius-field)] bg-surface-2"
                >
                  <img
                    src={RuangKarya.Storage.url(media.thumb_path || media.path)}
                    alt={media.caption || "Gambar proyek #{@proyek.title}"}
                    class="aspect-square size-full object-cover"
                    loading="lazy"
                  />
                </figure>
              </div>
            </section>
            <%!-- Tonggak --%>
            <section class="rk-card p-4 sm:p-5" aria-labelledby="judul-tonggak">
              <div class="flex items-center justify-between gap-3">
                <h2 id="judul-tonggak" class="text-base font-semibold text-ink">Tonggak</h2>

                <span class="text-xs text-ink-muted">
                  {Enum.count(@proyek.milestones, & &1.completed_at)} dari {length(@proyek.milestones)} selesai
                </span>
              </div>

              <p :if={@proyek.milestones == []} class="mt-3 text-sm text-ink-muted">
                Belum ada tonggak yang dicatat.
              </p>

              <ol :if={@proyek.milestones != []} class="mt-3 space-y-2" role="list">
                <li
                  :for={tonggak <- Enum.sort_by(@proyek.milestones, & &1.position)}
                  class="flex items-start gap-3 rounded-[var(--radius-field)] border border-line px-3 py-2.5"
                >
                  <span class={[
                    "mt-0.5 flex size-4 shrink-0 items-center justify-center rounded-full border",
                    if(tonggak.completed_at,
                      do: "border-[var(--rk-success)] bg-[var(--rk-success)] text-white",
                      else: "border-line-strong"
                    )
                  ]}>
                    <.icon :if={tonggak.completed_at} name="check" class="size-2.5" />
                  </span>

                  <div class="min-w-0 flex-1">
                    <p class={[
                      "text-sm font-medium",
                      if(tonggak.completed_at, do: "text-ink-muted line-through", else: "text-ink")
                    ]}>
                      {tonggak.title}
                    </p>

                    <p :if={tonggak.description} class="mt-0.5 text-xs text-ink-muted">
                      {tonggak.description}
                    </p>

                    <p :if={tonggak.due_on} class="mt-0.5 text-xs text-ink-muted">
                      Target {RuangKaryaWeb.Components.UI.tanggal(tonggak.due_on)}
                    </p>
                  </div>

                  <div :if={@kelola} class="flex shrink-0 gap-1">
                    <button
                      type="button"
                      phx-click="selesaikan_tonggak"
                      phx-value-id={tonggak.id}
                      class="rk-btn rk-btn-ghost rk-btn-icon"
                      aria-label={
                        if tonggak.completed_at, do: "Batalkan penyelesaian", else: "Tandai selesai"
                      }
                    >
                      <.icon
                        name={if tonggak.completed_at, do: "rotate-ccw", else: "check"}
                        class="size-3.5"
                      />
                    </button>

                    <button
                      type="button"
                      phx-click="hapus_tonggak"
                      phx-value-id={tonggak.id}
                      data-confirm="Hapus tonggak ini?"
                      class="rk-btn rk-btn-ghost rk-btn-icon text-[var(--rk-danger)]"
                      aria-label="Hapus tonggak"
                    >
                      <.icon name="trash-2" class="size-3.5" />
                    </button>
                  </div>
                </li>
              </ol>

              <.form
                :if={@kelola}
                for={@tonggak_form}
                id="tonggak_form"
                phx-submit="tambah_tonggak"
                class="mt-4 grid gap-2 sm:grid-cols-[minmax(0,1fr)_10rem_auto]"
              >
                <.input
                  field={@tonggak_form[:title]}
                  placeholder="Nama tonggak baru"
                  label="Tonggak"
                  required
                /> <.input field={@tonggak_form[:due_on]} type="date" label="Target" />
                <.button type="submit" variant="secondary" size="sm" class="self-end">
                  Tambah
                </.button>
              </.form>
            </section>
            <%!-- Catatan pembaruan --%>
            <section class="rk-card p-4 sm:p-5" aria-labelledby="judul-catatan">
              <h2 id="judul-catatan" class="text-base font-semibold text-ink">Catatan pembaruan</h2>

              <p :if={@proyek.updates == []} class="mt-3 text-sm text-ink-muted">
                Belum ada catatan pembaruan.
              </p>

              <ol :if={@proyek.updates != []} class="mt-3 space-y-4" role="list">
                <li
                  :for={catatan <- Enum.sort_by(@proyek.updates, & &1.inserted_at, {:desc, DateTime})}
                  class="border-l-2 border-line pl-3"
                >
                  <div class="flex items-center gap-2 text-xs text-ink-muted">
                    <.avatar user={catatan.user} size="xs" />
                    <span class="font-medium text-ink">{catatan.user.display_name}</span>
                    <.waktu at={catatan.inserted_at} />
                    <button
                      :if={@viewer && (@kelola or @viewer.id == catatan.user_id)}
                      type="button"
                      phx-click="hapus_catatan"
                      phx-value-id={catatan.id}
                      data-confirm="Hapus catatan ini?"
                      class="ml-auto hover:text-[var(--rk-danger)]"
                    >
                      Hapus
                    </button>
                  </div>

                  <p class="mt-1.5 whitespace-pre-line text-sm leading-relaxed text-ink-soft">
                    {catatan.body}
                  </p>
                </li>
              </ol>

              <.form
                :if={@kelola or @anggota}
                for={@catatan_form}
                id="catatan_form"
                phx-submit="tulis_catatan"
                class="mt-4 space-y-2"
              >
                <.input
                  field={@catatan_form[:body]}
                  type="textarea"
                  label="Catatan baru"
                  rows="3"
                  maxlength="2000"
                  placeholder="Apa yang berubah sejak catatan terakhir?"
                  required
                />
                <.button type="submit" variant="secondary" size="sm" phx-disable-with="Menyimpan...">
                  Tambah catatan
                </.button>
              </.form>
            </section>
          </div>
          <%!-- Kolom samping --%>
          <aside class="space-y-5">
            <section class="rk-card p-4" aria-labelledby="judul-teknologi">
              <h2 id="judul-teknologi" class="text-sm font-semibold text-ink">Teknologi</h2>

              <p :if={!@proyek.technologies} class="mt-2 text-xs text-ink-muted">Belum diisi.</p>

              <ul :if={@proyek.technologies} class="mt-2 flex flex-wrap gap-1.5" role="list">
                <li :for={teknologi <- pisah(@proyek.technologies)} class="rk-chip text-xs">
                  {teknologi}
                </li>
              </ul>

              <h2 class="mt-4 text-sm font-semibold text-ink">Alat</h2>

              <p :if={!@proyek.tools} class="mt-2 text-xs text-ink-muted">Belum diisi.</p>

              <ul :if={@proyek.tools} class="mt-2 flex flex-wrap gap-1.5" role="list">
                <li :for={alat <- pisah(@proyek.tools)} class="rk-chip text-xs">{alat}</li>
              </ul>
            </section>

            <section class="rk-card p-4" aria-labelledby="judul-anggota">
              <h2 id="judul-anggota" class="text-sm font-semibold text-ink">Tim</h2>

              <ul class="mt-2 space-y-2" role="list">
                <li :for={anggota <- @proyek.members} class="flex items-center gap-2.5">
                  <.avatar user={anggota.user} size="xs" />
                  <div class="min-w-0 flex-1">
                    <.link
                      navigate={~p"/u/#{anggota.user.username}"}
                      class="block truncate text-xs font-medium text-ink hover:text-accent"
                    >
                      {anggota.user.display_name}
                    </.link>

                    <p class="text-[0.6875rem] text-ink-muted">
                      {ProjectMember.label_peran(anggota.role)}
                    </p>
                  </div>

                  <button
                    :if={@kelola and anggota.role != "owner"}
                    type="button"
                    phx-click="hapus_anggota"
                    phx-value-user_id={anggota.user_id}
                    data-confirm="Keluarkan anggota ini dari proyek?"
                    class="text-[0.6875rem] text-ink-muted hover:text-[var(--rk-danger)]"
                  >
                    Keluarkan
                  </button>
                </li>
              </ul>
            </section>

            <section class="rk-card p-4" aria-labelledby="judul-peluang">
              <h2 id="judul-peluang" class="text-sm font-semibold text-ink">Peluang kolaborasi</h2>

              <p :if={@peluang == []} class="mt-2 text-xs text-ink-muted">
                Belum ada peluang yang dibuka.
              </p>

              <ul :if={@peluang != []} class="mt-2 space-y-2" role="list">
                <li :for={peluang <- @peluang}>
                  <.link
                    navigate={~p"/collaborations/#{peluang.id}"}
                    class="block rounded-[var(--radius-field)] border border-line px-3 py-2 text-xs hover:border-accent"
                  >
                    <span class="block font-medium text-ink">{peluang.title}</span>
                    <span class="mt-0.5 block text-ink-muted">
                      {if peluang.status == "open", do: "Terbuka", else: "Ditutup"}
                    </span>
                  </.link>
                </li>
              </ul>
            </section>

            <section class="rk-card p-4">
              <h2 class="text-sm font-semibold text-ink">Pemilik proyek</h2>

              <div class="mt-2 flex items-center gap-2.5">
                <.avatar user={@proyek.user} size="sm" />
                <div class="min-w-0">
                  <p class="truncate text-xs font-semibold text-ink">{@proyek.user.display_name}</p>

                  <p class="text-[0.6875rem] text-ink-muted">
                    {@pemilik_profil.postingan} karya · {@pemilik_profil.proyek} proyek
                  </p>
                </div>
              </div>
            </section>
          </aside>
        </div>
      </div>

      <.modal
        :if={@dialog == "anggota"}
        id="dialog-anggota"
        title="Tambah anggota tim"
        description="Cari pengguna lalu tentukan perannya."
        show
        on_cancel={JS.push("tutup_dialog")}
      >
        <form phx-submit="tambah_anggota" class="space-y-3">
          <div>
            <label for="pilih-anggota" class="rk-label">Pengguna</label>
            <select id="pilih-anggota" name="user_id" class="rk-select" required>
              <option value="">Pilih pengguna</option>

              <option :for={pengguna <- @kandidat} value={pengguna.id}>
                {pengguna.display_name} (@{pengguna.username})
              </option>
            </select>
          </div>

          <div>
            <label for="peran-anggota" class="rk-label">Peran</label>
            <select id="peran-anggota" name="peran" class="rk-select">
              <option value="contributor">Kontributor</option>

              <option value="maintainer">Pengelola</option>
            </select>
          </div>

          <div class="flex justify-end gap-2">
            <button type="button" phx-click="tutup_dialog" class="rk-btn rk-btn-ghost rk-btn-sm">
              Batal
            </button>
            <button type="submit" class="rk-btn rk-btn-primary rk-btn-sm">Tambah anggota</button>
          </div>
        </form>
      </.modal>
    </Layouts.app>
    """
  end

  defp pisah(teks) do
    teks
    |> String.split(",")
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
  end
end
