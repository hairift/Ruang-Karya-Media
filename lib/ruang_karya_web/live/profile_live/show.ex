defmodule RuangKaryaWeb.ProfileLive.Show do
  @moduledoc """
  Profil publik seorang kreator.

  Menampilkan identitas, statistik, karya, proyek, keahlian, dan tautan. Profil
  privat hanya memperlihatkan statistik dan bagian tentang; karya disembunyikan
  sampai pengunjung mengikuti pemiliknya.

  Tombol tindak lanjut (ikuti, pesan, blokir, bisukan, laporkan) diperiksa di
  server. Menyembunyikan tombol bukan perlindungan, sehingga setiap aksi tetap
  divalidasi di context.
  """

  use RuangKaryaWeb, :live_view

  import RuangKaryaWeb.Live.Shell

  alias RuangKarya.{Accounts, Messaging, Moderation, Posts, Profiles, Projects, Social}
  alias RuangKarya.Accounts.User

  @tab [{"karya", "Karya"}, {"proyek", "Proyek"}, {"tentang", "Tentang"}]

  @impl true
  def mount(%{"username" => username}, _session, socket) do
    case Accounts.get_user_with_profile_by_username(username) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "Profil tidak ditemukan.")
         |> push_navigate(to: ~p"/explore")}

      pemilik ->
        viewer = socket.assigns.current_scope.user

        {:ok,
         socket
         |> assign(:pemilik, pemilik)
         |> assign(:viewer, viewer)
         |> assign(:tab_daftar, @tab)
         |> assign(:statistik, Profiles.statistik(pemilik.id))
         |> assign(:relasi, relasi(viewer, pemilik))
         |> assign(:tersembunyi, tersembunyi?(pemilik, viewer))
         |> assign(:dialog, nil)
         |> muat_konten("karya")}
    end
  end

  defp relasi(nil, _pemilik), do: :belum
  defp relasi(%User{id: id}, %User{id: id}), do: :diri_sendiri

  defp relasi(%User{} = viewer, %User{} = pemilik) do
    cond do
      Social.blocked?(viewer, pemilik) -> :diblokir
      Social.following?(viewer, pemilik) -> :mengikuti
      true -> :belum
    end
  end

  defp tersembunyi?(%User{profile: %{is_private: true}} = pemilik, viewer) do
    case viewer do
      nil -> true
      %User{id: id} when id == pemilik.id -> false
      %User{} = v -> not Social.following?(v, pemilik)
    end
  end

  defp tersembunyi?(_pemilik, _viewer), do: false

  @impl true
  def handle_params(params, _uri, socket) do
    {:noreply, muat_konten(socket, tab_valid(params["tab"]))}
  end

  defp tab_valid(nil), do: "karya"
  defp tab_valid(tab), do: if(tab in Enum.map(@tab, &elem(&1, 0)), do: tab, else: "karya")

  defp muat_konten(socket, tab) do
    pemilik = socket.assigns.pemilik
    viewer = socket.assigns.viewer

    {posts, penanda, proyek} =
      if socket.assigns.tersembunyi do
        {[], muat_penanda([], viewer), []}
      else
        posts = Posts.list_user_posts(pemilik.id, viewer, page_size: 10)

        {posts, muat_penanda(posts, viewer),
         Projects.list_user_projects(pemilik.id, viewer, page_size: 6)}
      end

    assign(socket,
      tab: tab,
      posts: posts,
      penanda: penanda,
      proyek: proyek,
      disematkan:
        if(tab == "karya" and not socket.assigns.tersembunyi,
          do: Posts.pinned_posts(pemilik.id, viewer),
          else: []
        )
    )
  end

  ## Aksi

  @impl true
  def handle_event(aksi, params, socket)
      when aksi in ~w(like bookmark repost pin_post delete_post share) do
    {:noreply, socket} = tangani_aksi_postingan(aksi, params, socket)
    {:noreply, socket}
  end

  def handle_event("ikuti", _params, socket) do
    case {socket.assigns.viewer, socket.assigns.relasi} do
      {nil, _} ->
        {:noreply, put_flash(socket, :error, "Masuk terlebih dahulu untuk mengikuti kreator.")}

      {viewer, :belum} ->
        case Social.follow(viewer, socket.assigns.pemilik) do
          {:ok, _} ->
            {:noreply,
             socket
             |> assign(:relasi, :mengikuti)
             |> assign(:statistik, Profiles.statistik(socket.assigns.pemilik.id))}

          {:error, :diblokir} ->
            {:noreply, put_flash(socket, :error, "Tidak dapat mengikuti akun ini.")}
        end

      {viewer, :mengikuti} ->
        Social.unfollow(viewer, socket.assigns.pemilik)

        {:noreply,
         socket
         |> assign(:relasi, :belum)
         |> assign(:statistik, Profiles.statistik(socket.assigns.pemilik.id))}

      _ ->
        {:noreply, socket}
    end
  end

  def handle_event("kirim_pesan", _params, socket) do
    case socket.assigns.viewer do
      nil ->
        {:noreply, put_flash(socket, :error, "Masuk terlebih dahulu untuk mengirim pesan.")}

      viewer ->
        case Messaging.find_or_create_direct(viewer, socket.assigns.pemilik) do
          {:ok, percakapan} ->
            {:noreply, push_navigate(socket, to: ~p"/messages/#{percakapan.id}")}

          {:error, _} ->
            {:noreply, put_flash(socket, :error, "Percakapan tidak dapat dibuka.")}
        end
    end
  end

  def handle_event("blokir", _params, socket) do
    case socket.assigns.viewer do
      nil ->
        {:noreply, socket}

      viewer ->
        Social.block(viewer, socket.assigns.pemilik)

        {:noreply,
         socket
         |> assign(:relasi, :diblokir)
         |> assign(:tersembunyi, true)
         |> assign(:posts, [])
         |> put_flash(:info, "Akun diblokir. Anda tidak lagi melihat karyanya.")}
    end
  end

  def handle_event("buka_blokir", _params, socket) do
    case socket.assigns.viewer do
      nil ->
        {:noreply, socket}

      viewer ->
        Social.unblock(viewer, socket.assigns.pemilik)

        {:noreply,
         socket
         |> assign(:relasi, :belum)
         |> put_flash(:info, "Blokir dibuka.")}
    end
  end

  def handle_event("bisukan", _params, socket) do
    case socket.assigns.viewer do
      nil ->
        {:noreply, socket}

      viewer ->
        if Social.muted?(viewer, socket.assigns.pemilik) do
          Social.unmute(viewer, socket.assigns.pemilik)
          {:noreply, put_flash(socket, :info, "Bisukan dibatalkan.")}
        else
          Social.mute(viewer, socket.assigns.pemilik)

          {:noreply,
           put_flash(socket, :info, "Akun dibisukan. Karyanya tidak muncul di beranda.")}
        end
    end
  end

  def handle_event("buka_dialog", %{"dialog" => dialog}, socket) do
    {:noreply, assign(socket, :dialog, dialog)}
  end

  def handle_event("tutup_dialog", _params, socket) do
    {:noreply, assign(socket, :dialog, nil)}
  end

  def handle_event("laporkan", %{"alasan" => alasan}, socket) do
    case socket.assigns.viewer do
      nil ->
        {:noreply, socket}

      viewer ->
        Moderation.report(viewer, "user", socket.assigns.pemilik.id, %{"reason" => alasan})

        {:noreply,
         socket
         |> assign(:dialog, nil)
         |> put_flash(:info, "Laporan diterima. Tim moderasi akan meninjau dalam 2x24 jam.")}
    end
  end

  ## Tampilan

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={nil}
      judul_halaman={"Profil #{@pemilik.display_name}"}
      lebar="lebar"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <%!-- Sampul dan identitas --%>
        <section class="overflow-hidden rounded-[var(--radius-card)] border border-line bg-surface">
          <div class="relative aspect-[3/1] bg-surface-2">
            <img
              :if={@pemilik.profile && @pemilik.profile.cover_path}
              src={RuangKarya.Storage.url(@pemilik.profile.cover_path)}
              alt={"Sampul profil #{@pemilik.display_name}"}
              class="size-full object-cover"
            />
            <div
              :if={is_nil(@pemilik.profile) or is_nil(@pemilik.profile.cover_path)}
              class="flex size-full items-center justify-center text-ink-muted"
            >
              <.icon name="image" class="size-8" />
            </div>
          </div>

          <div class="px-4 pb-5 sm:px-6">
            <div class="-mt-10 flex flex-wrap items-end justify-between gap-4">
              <div class="flex items-end gap-4">
                <.avatar user={@pemilik} size="xl" class="ring-4 ring-[var(--rk-surface)]" />
              </div>

              <div class="flex flex-wrap items-center gap-2">
                <%= if @relasi == :diri_sendiri do %>
                  <.link navigate={~p"/profile/edit"} class="rk-btn rk-btn-secondary rk-btn-sm">
                    <.icon name="pencil" class="size-4" /> Sunting profil
                  </.link>
                  <.link navigate={~p"/settings"} class="rk-btn rk-btn-ghost rk-btn-sm">
                    Pengaturan
                  </.link>
                <% else %>
                  <%= if @viewer do %>
                    <button
                      :if={@relasi == :diblokir}
                      type="button"
                      phx-click="buka_blokir"
                      class="rk-btn rk-btn-secondary rk-btn-sm"
                    >
                      Buka blokir
                    </button>

                    <button
                      :if={@relasi == :mengikuti}
                      type="button"
                      phx-click="ikuti"
                      class="rk-btn rk-btn-secondary rk-btn-sm"
                    >
                      <.icon name="user-check" class="size-4" /> Mengikuti
                    </button>

                    <button
                      :if={@relasi == :belum}
                      type="button"
                      phx-click="ikuti"
                      class="rk-btn rk-btn-primary rk-btn-sm"
                    >
                      <.icon name="user-plus" class="size-4" /> Ikuti
                    </button>

                    <button
                      :if={@relasi != :diblokir}
                      type="button"
                      phx-click="kirim_pesan"
                      class="rk-btn rk-btn-secondary rk-btn-sm"
                    >
                      <.icon name="mail" class="size-4" /> Pesan
                    </button>
                  <% else %>
                    <.link navigate={~p"/users/log-in"} class="rk-btn rk-btn-primary rk-btn-sm">
                      Masuk untuk mengikuti
                    </.link>
                  <% end %>

                  <div :if={@viewer} class="relative">
                    <details class="group">
                      <summary
                        class="rk-btn rk-btn-ghost rk-btn-icon list-none cursor-pointer"
                        aria-label="Tindakan lain"
                      >
                        <.icon name="more-horizontal" class="size-4" />
                      </summary>
                      <div class="absolute right-0 z-20 mt-1 w-52 rounded-[var(--radius-field)] border border-line bg-surface p-1 shadow-[var(--rk-shadow-md)]">
                        <button
                          type="button"
                          phx-click="bisukan"
                          class="rk-nav-link w-full text-left text-sm"
                        >
                          <.icon name="bell-off" class="size-4" />
                          {if Social.muted?(@viewer, @pemilik),
                            do: "Batalkan bisukan",
                            else: "Bisukan akun"}
                        </button>
                        <button
                          type="button"
                          phx-click="buka_dialog"
                          phx-value-dialog="laporkan"
                          class="rk-nav-link w-full text-left text-sm text-[var(--rk-danger)]"
                        >
                          <.icon name="flag" class="size-4" /> Laporkan akun
                        </button>
                        <button
                          :if={@relasi != :diblokir}
                          type="button"
                          phx-click="blokir"
                          data-confirm="Blokir akun ini? Anda tidak akan melihat karyanya lagi."
                          class="rk-nav-link w-full text-left text-sm text-[var(--rk-danger)]"
                        >
                          <.icon name="ban" class="size-4" /> Blokir akun
                        </button>
                      </div>
                    </details>
                  </div>
                <% end %>
              </div>
            </div>

            <div class="mt-4">
              <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">
                {@pemilik.display_name}
              </h1>
              <p class="text-sm text-ink-muted">@{@pemilik.username}</p>

              <p
                :if={@pemilik.profile && @pemilik.profile.headline}
                class="mt-2 text-[0.9375rem] text-ink-soft"
              >
                {@pemilik.profile.headline}
              </p>

              <div class="mt-3 flex flex-wrap items-center gap-x-4 gap-y-2 text-xs text-ink-muted">
                <span
                  :if={@pemilik.profile && @pemilik.profile.location}
                  class="flex items-center gap-1.5"
                >
                  <.icon name="map-pin" class="size-3.5" /> {@pemilik.profile.location}
                </span>
                <a
                  :if={@pemilik.profile && @pemilik.profile.website}
                  href={@pemilik.profile.website}
                  target="_blank"
                  rel="noopener noreferrer nofollow"
                  class="flex items-center gap-1.5 hover:text-accent"
                >
                  <.icon name="link" class="size-3.5" /> {tautan_pendek(@pemilik.profile.website)}
                </a>
                <span
                  :if={@pemilik.profile && @pemilik.profile.availability}
                  class="rk-badge rk-badge-sage"
                >
                  {label_ketersediaan(@pemilik.profile.availability)}
                </span>
                <span class="flex items-center gap-1.5">
                  <.icon name="calendar" class="size-3.5" />
                  Bergabung {bulan_tahun(@pemilik.inserted_at)}
                </span>
              </div>
            </div>

            <dl class="mt-5 flex flex-wrap gap-x-6 gap-y-2 border-t border-line pt-4 text-sm">
              <div class="flex items-baseline gap-1.5">
                <dt class="sr-only">Postingan</dt>
                <dd class="font-semibold text-ink">{@statistik.postingan}</dd>
                <span class="text-ink-muted">karya</span>
              </div>
              <div class="flex items-baseline gap-1.5">
                <dt class="sr-only">Proyek</dt>
                <dd class="font-semibold text-ink">{@statistik.proyek}</dd>
                <span class="text-ink-muted">proyek</span>
              </div>
              <.link
                navigate={~p"/u/#{@pemilik.username}/followers"}
                class="flex items-baseline gap-1.5 hover:text-accent"
              >
                <dt class="sr-only">Pengikut</dt>
                <dd class="font-semibold text-ink">{@statistik.pengikut}</dd>
                <span class="text-ink-muted">pengikut</span>
              </.link>
              <.link
                navigate={~p"/u/#{@pemilik.username}/following"}
                class="flex items-baseline gap-1.5 hover:text-accent"
              >
                <dt class="sr-only">Mengikuti</dt>
                <dd class="font-semibold text-ink">{@statistik.mengikuti}</dd>
                <span class="text-ink-muted">mengikuti</span>
              </.link>
            </dl>
          </div>
        </section>

        <.tabs items={
          Enum.map(@tab_daftar, fn {kunci, label} ->
            {label, alamat_tab(@pemilik.username, kunci), @tab == kunci}
          end)
        } />

        <%!-- Karya --%>
        <section :if={@tab == "karya"} class="space-y-4" aria-label="Karya pengguna">
          <div :if={@tersembunyi}>
            <.empty_state
              icon="lock"
              title="Profil ini privat"
              description="Ikuti akun ini untuk melihat karya yang dibagikan."
            />
          </div>

          <div :if={not @tersembunyi and @posts == []}>
            <.empty_state
              icon="feather"
              title="Belum ada karya"
              description="Karya yang diterbitkan akan muncul di sini."
            />
          </div>

          <div :if={not @tersembunyi} class="space-y-4">
            <.kartu_postingan
              :for={post <- @disematkan ++ @posts}
              post={post}
              viewer={@viewer}
              liked={MapSet.member?(@penanda.liked_ids, post.id)}
              bookmarked={MapSet.member?(@penanda.bookmarked_ids, post.id)}
              reposted={MapSet.member?(@penanda.reposted_ids, post.id)}
            />
          </div>
        </section>

        <%!-- Proyek --%>
        <section :if={@tab == "proyek"} aria-label="Proyek pengguna">
          <div :if={@tersembunyi}>
            <.empty_state
              icon="lock"
              title="Profil ini privat"
              description="Ikuti akun ini untuk melihat proyeknya."
            />
          </div>

          <div :if={not @tersembunyi and @proyek == []}>
            <.empty_state
              icon="folder-open"
              title="Belum ada proyek"
              description="Proyek yang dipublikasikan akan muncul di sini."
            />
          </div>

          <div
            :if={not @tersembunyi and @proyek != []}
            class="grid gap-4 sm:grid-cols-2 lg:grid-cols-3"
          >
            <.kartu_proyek :for={proyek <- @proyek} project={proyek} />
          </div>
        </section>

        <%!-- Tentang --%>
        <section :if={@tab == "tentang"} class="space-y-4" aria-label="Tentang pengguna">
          <div class="rk-card p-4 sm:p-5">
            <h2 class="text-base font-semibold text-ink">Bio</h2>
            <p
              :if={@pemilik.profile && @pemilik.profile.bio}
              class="mt-2 whitespace-pre-line text-sm leading-relaxed text-ink-soft"
            >
              {@pemilik.profile.bio}
            </p>
            <p
              :if={is_nil(@pemilik.profile) or is_nil(@pemilik.profile.bio)}
              class="mt-2 text-sm text-ink-muted"
            >
              Belum ada bio.
            </p>
          </div>

          <div class="rk-card p-4 sm:p-5">
            <h2 class="text-base font-semibold text-ink">Keahlian</h2>
            <div :if={@pemilik.skills == []} class="mt-2 text-sm text-ink-muted">
              Belum mencantumkan keahlian.
            </div>
            <ul :if={@pemilik.skills != []} class="mt-3 flex flex-wrap gap-2" role="list">
              <li :for={keahlian <- @pemilik.skills} class="rk-chip">{keahlian.name}</li>
            </ul>
          </div>

          <div class="rk-card p-4 sm:p-5">
            <h2 class="text-base font-semibold text-ink">Tautan</h2>
            <div :if={@pemilik.links == []} class="mt-2 text-sm text-ink-muted">
              Belum mencantumkan tautan.
            </div>
            <ul :if={@pemilik.links != []} class="mt-3 space-y-2" role="list">
              <li :for={tautan <- @pemilik.links}>
                <a
                  href={tautan.url}
                  target="_blank"
                  rel="noopener noreferrer nofollow"
                  class="flex items-center gap-2 text-sm text-accent hover:underline"
                >
                  <.icon name="link" class="size-3.5" />
                  {tautan.label || tautan_pendek(tautan.url)}
                </a>
              </li>
            </ul>
          </div>
        </section>
      </div>

      <.modal
        :if={@dialog == "laporkan"}
        id="dialog-laporkan"
        title="Laporkan akun"
        description={"Laporkan @#{@pemilik.username} kepada tim moderasi."}
        show
        on_cancel={JS.push("tutup_dialog")}
      >
        <form phx-submit="laporkan" class="space-y-3">
          <div>
            <label for="alasan-laporan" class="rk-label">Alasan</label>
            <select id="alasan-laporan" name="alasan" class="rk-select" required>
              <option value="spam">Spam atau promosi berulang</option>
              <option value="harassment">Pelecehan atau ujaran kebencian</option>
              <option value="impersonation">Menyamar sebagai orang lain</option>
              <option value="inappropriate">Konten tidak pantas</option>
              <option value="other">Alasan lain</option>
            </select>
          </div>
          <div class="flex justify-end gap-2">
            <button type="button" phx-click="tutup_dialog" class="rk-btn rk-btn-ghost rk-btn-sm">
              Batal
            </button>
            <button type="submit" class="rk-btn rk-btn-danger rk-btn-sm">Kirim laporan</button>
          </div>
        </form>
      </.modal>
    </Layouts.app>
    """
  end

  defp alamat_tab(username, "karya"), do: "/u/" <> username
  defp alamat_tab(username, tab), do: "/u/" <> username <> "?tab=" <> tab

  defp label_ketersediaan("open_to_work"), do: "Terbuka untuk peluang"
  defp label_ketersediaan("open_to_collab"), do: "Terbuka untuk kolaborasi"
  defp label_ketersediaan("not_available"), do: "Tidak menerima kolaborasi"
  defp label_ketersediaan(_), do: "Ketersediaan tidak diisi"

  defp tautan_pendek(nil), do: ""

  defp tautan_pendek(url) do
    url
    |> String.replace(~r{^https?://(www\.)?}, "")
    |> String.trim_trailing("/")
  end

  defp bulan_tahun(nil), do: ""

  defp bulan_tahun(%DateTime{} = waktu) do
    nama =
      ~w(Januari Februari Maret April Mei Juni Juli Agustus September Oktober November Desember)

    "#{Enum.at(nama, waktu.month - 1)} #{waktu.year}"
  end
end
