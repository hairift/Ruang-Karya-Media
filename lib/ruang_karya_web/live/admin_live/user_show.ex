defmodule RuangKaryaWeb.AdminLive.UserShow do
  @moduledoc """
  Halaman kelola satu akun.

  Moderator dapat menjatuhkan tindakan pembatasan, sedangkan perubahan peran
  hanya tersedia bagi administrator. Seluruh perubahan dicatat pada jejak audit.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.{Accounts, Moderation, Posts, Projects}
  alias RuangKarya.Moderation.ModerationAction

  @impl true
  def mount(%{"username" => username}, _session, socket) do
    case Accounts.get_user_with_profile_by_username(username) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "Akun tidak ditemukan.")
         |> push_navigate(to: ~p"/admin/users")}

      pengguna ->
        {:ok, muat(socket, pengguna)}
    end
  end

  defp muat(socket, pengguna) do
    assign(socket,
      page_title: "Kelola #{pengguna.username}",
      pengguna: pengguna,
      tindakan: Moderation.list_actions_for_user(pengguna.id),
      jumlah_postingan: Posts.count_user_posts(pengguna.id),
      jumlah_proyek: Projects.count_user_projects(pengguna.id),
      form: to_form(%{"action" => "warn", "reason" => "", "expires_at" => ""}, as: :tindakan)
    )
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={nil}
      judul_halaman={@page_title}
      lebar="lebar"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <div class="flex flex-wrap items-start justify-between gap-3">
          <div class="min-w-0">
            <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">
              {@pengguna.display_name}
            </h1>
            <p class="mt-1 text-sm text-ink-muted">
              @{@pengguna.username} · {@pengguna.email}
            </p>
          </div>
          <div class="flex flex-wrap gap-2">
            <.link navigate={~p"/u/#{@pengguna.username}"} class="rk-btn rk-btn-ghost rk-btn-sm">
              <.icon name="external-link" class="size-4" /> Profil publik
            </.link>
            <.link navigate={~p"/admin/users"} class="rk-btn rk-btn-ghost rk-btn-sm">
              <.icon name="arrow-left" class="size-4" /> Daftar akun
            </.link>
          </div>
        </div>

        <RuangKaryaWeb.AdminLive.Nav.nav aktif={:pengguna} />

        <div class="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
          <.statistik label="Peran" nilai={label_peran(@pengguna.role)} ikon="shield" />
          <.statistik label="Status akun" nilai={label_status(@pengguna.status)} ikon="user-check" />
          <.statistik label="Postingan" nilai={@jumlah_postingan} ikon="feather" />
          <.statistik label="Proyek" nilai={@jumlah_proyek} ikon="folder-kanban" />
        </div>

        <div class="grid gap-5 lg:grid-cols-[minmax(0,1fr)_22rem]">
          <div class="space-y-5">
            <section class="rk-card p-4 sm:p-5" aria-labelledby="judul-riwayat">
              <h2 id="judul-riwayat" class="text-base font-semibold text-ink">
                Riwayat tindakan moderasi
              </h2>

              <p :if={@tindakan == []} class="mt-3 text-sm text-ink-muted">
                Belum ada tindakan moderasi pada akun ini.
              </p>

              <ul :if={@tindakan != []} class="mt-3 divide-y divide-line" role="list">
                <li :for={aksi <- @tindakan} class="py-3">
                  <div class="flex flex-wrap items-center gap-2">
                    <span class={["rk-badge", kelas_aksi(aksi.action)]}>
                      {ModerationAction.label_aksi(aksi.action)}
                    </span>
                    <span class="text-xs text-ink-muted"><.waktu at={aksi.inserted_at} /></span>
                  </div>
                  <p class="mt-1 text-sm text-ink-soft">
                    Oleh {nama_moderator(aksi.moderator)}
                  </p>
                  <p :if={aksi.reason} class="mt-1 text-sm text-ink-muted">{aksi.reason}</p>
                  <p :if={aksi.expires_at} class="mt-1 text-xs text-ink-muted">
                    Berlaku sampai <.waktu at={aksi.expires_at} />
                  </p>
                </li>
              </ul>
            </section>

            <section
              :if={@current_scope.user.role == "admin"}
              class="rk-card p-4 sm:p-5"
              aria-labelledby="judul-peran"
            >
              <h2 id="judul-peran" class="text-base font-semibold text-ink">Peran akun</h2>
              <p class="mt-1 text-sm text-ink-muted">
                Perubahan peran berlaku segera dan tercatat pada jejak audit.
              </p>

              <form phx-submit="ubah_peran" class="mt-3 flex flex-wrap items-end gap-3">
                <div>
                  <label for="peran-baru" class="rk-label">Peran</label>
                  <select id="peran-baru" name="peran" class="rk-select mt-1">
                    <option
                      :for={{nilai, label} <- opsi_peran()}
                      value={nilai}
                      selected={@pengguna.role == nilai}
                    >
                      {label}
                    </option>
                  </select>
                </div>
                <button type="submit" class="rk-btn rk-btn-secondary rk-btn-sm">Simpan peran</button>
              </form>
            </section>
          </div>

          <aside class="space-y-5">
            <section class="rk-card p-4 sm:p-5" aria-labelledby="judul-tindakan-baru">
              <h2 id="judul-tindakan-baru" class="text-base font-semibold text-ink">
                Jatuhkan tindakan
              </h2>
              <p class="mt-1 text-sm text-ink-muted">
                Tindakan dikirim sebagai notifikasi kepada pemilik akun.
              </p>

              <.form for={@form} phx-submit="ambil_tindakan" class="mt-4 space-y-4">
                <.input
                  field={@form[:action]}
                  type="select"
                  label="Jenis tindakan"
                  options={opsi_aksi()}
                />
                <.input
                  field={@form[:reason]}
                  type="textarea"
                  label="Alasan"
                  rows="3"
                  hint="Alasan dibaca langsung oleh pemilik akun."
                />
                <.input
                  field={@form[:expires_at]}
                  type="datetime-local"
                  label="Berakhir pada"
                  hint="Wajib untuk penangguhan dan pembatasan."
                />

                <.button type="submit" variant="primary">Terapkan tindakan</.button>
              </.form>
            </section>

            <section class="rk-card p-4" aria-labelledby="judul-catatan">
              <h2 id="judul-catatan" class="text-sm font-semibold text-ink">Catatan</h2>
              <p class="mt-2 text-xs text-ink-muted">
                Menghapus akun tidak tersedia dari panel ini. Gunakan pengaturan akun
                milik pengguna atau prosedur pemeliharaan basis data agar relasi ikut
                dibersihkan dengan aman.
              </p>
            </section>
          </aside>
        </div>
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def handle_event("ambil_tindakan", %{"tindakan" => params}, socket) do
    moderator = socket.assigns.current_scope.user

    case Moderation.take_action(moderator, socket.assigns.pengguna, params) do
      {:ok, _aksi} ->
        pengguna = Accounts.get_user!(socket.assigns.pengguna.id)

        {:noreply,
         socket
         |> muat(pengguna)
         |> put_flash(:info, "Tindakan moderasi tersimpan.")}

      {:error, :butuh_tanggal_berakhir} ->
        {:noreply,
         put_flash(socket, :error, "Penangguhan dan pembatasan membutuhkan tanggal berakhir.")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Tindakan gagal disimpan.")}
    end
  end

  def handle_event("ubah_peran", %{"peran" => peran}, socket) do
    moderator = socket.assigns.current_scope.user

    if moderator.role == "admin" do
      case Accounts.set_user_role(socket.assigns.pengguna, peran) do
        {:ok, pengguna} ->
          Moderation.log(moderator, "user.role_changed", "user", pengguna.id, %{"peran" => peran})

          {:noreply,
           socket
           |> muat(pengguna)
           |> put_flash(:info, "Peran akun diperbarui.")}

        {:error, _} ->
          {:noreply, put_flash(socket, :error, "Peran gagal diubah.")}
      end
    else
      {:noreply, put_flash(socket, :error, "Hanya administrator yang dapat mengubah peran.")}
    end
  end

  defp nama_moderator(nil), do: "Moderator"
  defp nama_moderator(%{display_name: nama}), do: nama

  defp opsi_peran do
    [{"member", "Anggota"}, {"moderator", "Moderator"}, {"admin", "Administrator"}]
  end

  defp opsi_aksi do
    [
      {"warn", "Peringatan"},
      {"restrict", "Batasi fitur"},
      {"suspend", "Tangguhkan sementara"},
      {"ban", "Blokir permanen"},
      {"reinstate", "Pulihkan akun"}
    ]
  end

  defp label_peran("admin"), do: "Administrator"
  defp label_peran("moderator"), do: "Moderator"
  defp label_peran(_), do: "Anggota"

  defp label_status("active"), do: "Aktif"
  defp label_status("suspended"), do: "Ditangguhkan"
  defp label_status("restricted"), do: "Dibatasi"
  defp label_status("banned"), do: "Diblokir"
  defp label_status("deactivated"), do: "Dinonaktifkan"
  defp label_status(_), do: "Tidak diketahui"

  defp kelas_aksi("ban"), do: "rk-badge-danger"
  defp kelas_aksi("suspend"), do: "rk-badge-warning"
  defp kelas_aksi("restrict"), do: "rk-badge-warning"
  defp kelas_aksi("reinstate"), do: "rk-badge-sage"
  defp kelas_aksi(_), do: "rk-badge-neutral"
end
