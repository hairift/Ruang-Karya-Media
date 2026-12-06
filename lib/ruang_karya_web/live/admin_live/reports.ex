defmodule RuangKaryaWeb.AdminLive.Reports do
  @moduledoc """
  Antrean laporan masuk untuk moderator.

  Filter status dan jenis sasaran disimpan pada alamat halaman agar tautan dapat
  dibagikan antar moderator tanpa kehilangan konteks.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.Moderation
  alias RuangKarya.Moderation.Report

  @ukuran_halaman 20

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, jumlah_terbuka: Moderation.count_open_reports())}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    status = normalisasi(params["status"])
    jenis = normalisasi(params["jenis"])
    halaman = halaman_valid(params["halaman"])

    filter = [status: status, subject_type: jenis]

    total = Moderation.count_reports(filter)

    {:noreply,
     assign(socket,
       page_title: "Laporan masuk",
       status: status,
       jenis: jenis,
       halaman: halaman,
       laporan: Moderation.list_reports(filter ++ [page: halaman, page_size: @ukuran_halaman]),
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
      judul_halaman="Laporan masuk"
      lebar="lebar"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <div>
          <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">Laporan masuk</h1>

          <p class="mt-1 text-sm text-ink-muted">
            {@total} laporan tercatat, {@jumlah_terbuka} di antaranya masih menunggu penyelesaian.
          </p>
        </div>
        <RuangKaryaWeb.AdminLive.Nav.nav aktif={:laporan} />
        <div class="rk-card flex flex-wrap items-end gap-3 p-4">
          <form id="form-saring-laporan" phx-change="saring" class="flex flex-wrap items-end gap-3">
            <div>
              <label for="saring-status" class="rk-label">Status</label>
              <select id="saring-status" name="status" class="rk-select mt-1">
                <option value="" selected={@status == nil}>Semua status</option>

                <option
                  :for={{nilai, label} <- opsi_status()}
                  value={nilai}
                  selected={@status == nilai}
                >
                  {label}
                </option>
              </select>
            </div>

            <div>
              <label for="saring-jenis" class="rk-label">Sasaran</label>
              <select id="saring-jenis" name="jenis" class="rk-select mt-1">
                <option value="" selected={@jenis == nil}>Semua sasaran</option>

                <option :for={{nilai, label} <- opsi_jenis()} value={nilai} selected={@jenis == nilai}>
                  {label}
                </option>
              </select>
            </div>
            <button type="submit" class="rk-btn rk-btn-secondary rk-btn-sm">Terapkan</button>
          </form>
        </div>

        <.empty_state
          :if={@laporan == []}
          icon="flag"
          title="Tidak ada laporan pada filter ini"
          description="Antrean bersih. Laporan baru akan muncul di sini begitu pengguna mengirimkannya."
        />
        <div :if={@laporan != []} class="rk-card overflow-hidden">
          <div class="overflow-x-auto rk-scroll-thin">
            <table class="w-full text-left text-sm">
              <caption class="rk-sr-only">Daftar laporan masuk beserta status dan sasarannya</caption>

              <thead class="border-b border-line bg-surface-muted text-xs uppercase tracking-wide text-ink-muted">
                <tr>
                  <th scope="col" class="px-4 py-2.5 font-medium">Sasaran</th>

                  <th scope="col" class="px-4 py-2.5 font-medium">Alasan</th>

                  <th scope="col" class="px-4 py-2.5 font-medium">Pelapor</th>

                  <th scope="col" class="px-4 py-2.5 font-medium">Status</th>

                  <th scope="col" class="px-4 py-2.5 font-medium">Dikirim</th>

                  <th scope="col" class="px-4 py-2.5 font-medium">
                    <span class="rk-sr-only">Tindakan</span>
                  </th>
                </tr>
              </thead>

              <tbody class="divide-y divide-line">
                <tr :for={laporan <- @laporan} class="align-top">
                  <td class="px-4 py-3">
                    <p class="font-medium text-ink">{label_jenis(laporan.subject_type)}</p>

                    <p class="text-xs text-ink-muted">#{laporan.subject_id}</p>
                  </td>

                  <td class="max-w-xs px-4 py-3 text-ink-soft">
                    <p class="truncate">{Report.label_alasan(laporan.reason)}</p>

                    <p :if={laporan.details} class="mt-0.5 truncate text-xs text-ink-muted">
                      {laporan.details}
                    </p>
                  </td>

                  <td class="px-4 py-3 text-ink-soft">{nama_pengguna(laporan.reporter)}</td>

                  <td class="px-4 py-3">
                    <span class={["rk-badge", kelas_status(laporan.status)]}>
                      {Report.label_status(laporan.status)}
                    </span>
                  </td>

                  <td class="whitespace-nowrap px-4 py-3 text-xs text-ink-muted">
                    <.waktu at={laporan.inserted_at} />
                  </td>

                  <td class="px-4 py-3 text-right">
                    <.link
                      navigate={~p"/admin/reports/#{laporan.id}"}
                      class="text-sm font-medium text-accent hover:underline"
                    >
                      Tinjau<span class="rk-sr-only"> laporan #{laporan.id}</span>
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
          path="/admin/reports"
          params={%{"status" => @status, "jenis" => @jenis}}
        />
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def handle_event("saring", params, socket) do
    kueri =
      %{"status" => params["status"], "jenis" => params["jenis"]}
      |> Enum.reject(fn {_k, v} -> v in [nil, ""] end)
      |> URI.encode_query()

    {:noreply, push_patch(socket, to: alamat(kueri))}
  end

  defp alamat(""), do: "/admin/reports"
  defp alamat(kueri), do: "/admin/reports?" <> kueri

  defp normalisasi(nilai) when nilai in [nil, ""], do: nil
  defp normalisasi(nilai), do: nilai

  defp halaman_valid(nilai) do
    case Integer.parse(to_string(nilai || "1")) do
      {angka, _} when angka > 0 -> angka
      _ -> 1
    end
  end

  defp nama_pengguna(nil), do: "Tidak diketahui"
  defp nama_pengguna(%{display_name: nama}) when is_binary(nama), do: nama
  defp nama_pengguna(%{username: nama}), do: nama
  defp nama_pengguna(_), do: "Tidak diketahui"

  defp label_jenis("user"), do: "Pengguna"
  defp label_jenis("post"), do: "Postingan"
  defp label_jenis("comment"), do: "Komentar"
  defp label_jenis("message"), do: "Pesan"
  defp label_jenis("project"), do: "Proyek"
  defp label_jenis(_), do: "Lainnya"

  defp opsi_jenis do
    [{"user", "Pengguna"}, {"post", "Postingan"}, {"comment", "Komentar"}, {"message", "Pesan"}]
  end

  defp opsi_status do
    [
      {"open", "Baru"},
      {"reviewing", "Ditinjau"},
      {"resolved", "Selesai"},
      {"dismissed", "Diabaikan"}
    ]
  end

  defp kelas_status("open"), do: "rk-badge-warning"
  defp kelas_status("reviewing"), do: "rk-badge-accent"
  defp kelas_status("resolved"), do: "rk-badge-sage"
  defp kelas_status(_), do: "rk-badge-neutral"
end
