defmodule RuangKaryaWeb.AdminLive.Users do
  @moduledoc """
  Daftar pengguna untuk kebutuhan moderasi.

  Pencarian mencakup nama tampilan, nama pengguna, dan surel. Filter peran serta
  status membantu moderator menemukan akun yang dibatasi.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.Accounts

  @ukuran_halaman 25

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, page_title: "Kelola pengguna")}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    kueri = String.trim(params["q"] || "")
    peran = kosong_jadi_nil(params["peran"])
    status = kosong_jadi_nil(params["status"])
    halaman = halaman_valid(params["halaman"])

    filter = [query: kueri, role: peran, status: status]
    total = Accounts.count_users(filter)

    {:noreply,
     assign(socket,
       kueri: kueri,
       peran: peran,
       status: status,
       halaman: halaman,
       pengguna: Accounts.list_users(filter ++ [page: halaman, page_size: @ukuran_halaman]),
       total: total,
       total_halaman: max(ceil(total / @ukuran_halaman), 1)
     )}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={nil}
      judul_halaman="Kelola pengguna"
      lebar="lebar"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <div>
          <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">Kelola pengguna</h1>

          <p class="mt-1 text-sm text-ink-muted">{@total} akun sesuai filter saat ini.</p>
        </div>
        <RuangKaryaWeb.AdminLive.Nav.nav aktif={:pengguna} />
        <form
          id="form-saring-pengguna"
          phx-change="saring"
          phx-submit="saring"
          class="rk-card flex flex-wrap items-end gap-3 p-4"
        >
          <div class="min-w-[14rem] flex-1">
            <label for="cari-pengguna" class="rk-label">Cari</label>
            <input
              type="search"
              id="cari-pengguna"
              name="q"
              value={@kueri}
              class="rk-input mt-1"
              placeholder="Nama, nama pengguna, atau surel"
            />
          </div>

          <div>
            <label for="saring-peran" class="rk-label">Peran</label>
            <select id="saring-peran" name="peran" class="rk-select mt-1">
              <option value="" selected={is_nil(@peran)}>Semua peran</option>

              <option :for={{nilai, label} <- opsi_peran()} value={nilai} selected={@peran == nilai}>
                {label}
              </option>
            </select>
          </div>

          <div>
            <label for="saring-status-akun" class="rk-label">Status</label>
            <select id="saring-status-akun" name="status" class="rk-select mt-1">
              <option value="" selected={is_nil(@status)}>Semua status</option>

              <option :for={{nilai, label} <- opsi_status()} value={nilai} selected={@status == nilai}>
                {label}
              </option>
            </select>
          </div>
          <button type="submit" class="rk-btn rk-btn-secondary rk-btn-sm">Terapkan</button>
        </form>

        <.empty_state
          :if={@pengguna == []}
          icon="users"
          title="Tidak ada akun yang cocok"
          description="Ubah kata kunci atau filter untuk melihat akun lain."
        />
        <div :if={@pengguna != []} class="rk-card overflow-hidden">
          <div class="overflow-x-auto rk-scroll-thin">
            <table class="w-full text-left text-sm">
              <caption class="rk-sr-only">Daftar akun pengguna beserta peran dan statusnya</caption>

              <thead class="border-b border-line bg-surface-muted text-xs uppercase tracking-wide text-ink-muted">
                <tr>
                  <th scope="col" class="px-4 py-2.5 font-medium">Akun</th>

                  <th scope="col" class="px-4 py-2.5 font-medium">Peran</th>

                  <th scope="col" class="px-4 py-2.5 font-medium">Status</th>

                  <th scope="col" class="px-4 py-2.5 font-medium">Terakhir aktif</th>

                  <th scope="col" class="px-4 py-2.5 font-medium">
                    <span class="rk-sr-only">Tindakan</span>
                  </th>
                </tr>
              </thead>

              <tbody class="divide-y divide-line">
                <tr :for={pengguna <- @pengguna}>
                  <td class="px-4 py-3">
                    <p class="font-medium text-ink">{pengguna.display_name}</p>

                    <p class="text-xs text-ink-muted">@{pengguna.username} · {pengguna.email}</p>
                  </td>

                  <td class="px-4 py-3">
                    <span class={["rk-badge", kelas_peran(pengguna.role)]}>{label_peran(pengguna.role)}</span>
                  </td>

                  <td class="px-4 py-3">
                    <span class={["rk-badge", kelas_status(pengguna.status)]}>
                      {label_status(pengguna.status)}
                    </span>
                  </td>

                  <td class="whitespace-nowrap px-4 py-3 text-xs text-ink-muted">
                    <span :if={pengguna.last_seen_at}><.waktu at={pengguna.last_seen_at} /></span>
                    <span :if={is_nil(pengguna.last_seen_at)}>Belum pernah</span>
                  </td>

                  <td class="px-4 py-3 text-right">
                    <.link
                      navigate={~p"/admin/users/#{pengguna.username}"}
                      class="text-sm font-medium text-accent hover:underline"
                    >
                      Kelola<span class="rk-sr-only"> akun {pengguna.username}</span>
                    </.link>
                  </td>
                </tr>
              </tbody>
            </table>
          </div>
        </div>

        <.pagination
          page={@halaman}
          total_pages={@total_halaman}
          path="/admin/users"
          params={%{"q" => @kueri, "peran" => @peran, "status" => @status}}
        />
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def handle_event("saring", params, socket) do
    kueri =
      %{"q" => params["q"], "peran" => params["peran"], "status" => params["status"]}
      |> Enum.reject(fn {_k, v} -> v in [nil, ""] end)
      |> URI.encode_query()

    {:noreply, push_patch(socket, to: alamat(kueri))}
  end

  defp alamat(""), do: "/admin/users"
  defp alamat(kueri), do: "/admin/users?" <> kueri

  defp kosong_jadi_nil(nilai) when nilai in [nil, ""], do: nil
  defp kosong_jadi_nil(nilai), do: nilai

  defp halaman_valid(nilai) do
    case Integer.parse(to_string(nilai || "1")) do
      {angka, _} when angka > 0 -> angka
      _ -> 1
    end
  end

  defp opsi_peran,
    do: [{"member", "Anggota"}, {"moderator", "Moderator"}, {"admin", "Administrator"}]

  defp opsi_status do
    [
      {"active", "Aktif"},
      {"suspended", "Ditangguhkan"},
      {"restricted", "Dibatasi"},
      {"banned", "Diblokir permanen"},
      {"deactivated", "Dinonaktifkan"}
    ]
  end

  defp label_peran("admin"), do: "Administrator"
  defp label_peran("moderator"), do: "Moderator"
  defp label_peran(_), do: "Anggota"

  defp kelas_peran("admin"), do: "rk-badge-accent"
  defp kelas_peran("moderator"), do: "rk-badge-clay"
  defp kelas_peran(_), do: "rk-badge-neutral"

  defp label_status("active"), do: "Aktif"
  defp label_status("suspended"), do: "Ditangguhkan"
  defp label_status("restricted"), do: "Dibatasi"
  defp label_status("banned"), do: "Diblokir"
  defp label_status("deactivated"), do: "Dinonaktifkan"
  defp label_status(_), do: "Tidak diketahui"

  defp kelas_status("active"), do: "rk-badge-sage"
  defp kelas_status("suspended"), do: "rk-badge-warning"
  defp kelas_status("restricted"), do: "rk-badge-warning"
  defp kelas_status("banned"), do: "rk-badge-danger"
  defp kelas_status(_), do: "rk-badge-neutral"
end
