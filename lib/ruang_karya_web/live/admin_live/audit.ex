defmodule RuangKaryaWeb.AdminLive.Audit do
  @moduledoc """
  Jejak audit tindakan administratif.

  Setiap tindakan moderasi dan perubahan peran dicatat di sini agar keputusan
  dapat ditelusuri kembali. Filter aksi memakai pencocokan awalan, misalnya
  `moderation` untuk seluruh tindakan moderasi.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.Moderation

  @ukuran_halaman 40

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, page_title: "Jejak audit")}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    aksi = kosong_jadi_nil(params["aksi"])
    halaman = halaman_valid(params["halaman"])
    total = Moderation.count_audit_logs()

    {:noreply,
     assign(socket,
       aksi: aksi,
       halaman: halaman,
       entri: Moderation.list_audit_logs(aksi: aksi, page: halaman, page_size: @ukuran_halaman),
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
      judul_halaman="Jejak audit"
      lebar="lebar"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <div>
          <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">Jejak audit</h1>

          <p class="mt-1 text-sm text-ink-muted">
            {@total} entri tercatat. Setiap tindakan administratif menyimpan aktor, sasaran, dan waktunya.
          </p>
        </div>
        <RuangKaryaWeb.AdminLive.Nav.nav aktif={:audit} />
        <form
          id="form-saring-audit"
          phx-change="saring"
          phx-submit="saring"
          class="rk-card flex flex-wrap items-end gap-3 p-4"
        >
          <div class="min-w-[16rem] flex-1">
            <label for="saring-aksi" class="rk-label">Awalan aksi</label>
            <input
              type="search"
              id="saring-aksi"
              name="aksi"
              value={@aksi}
              class="rk-input mt-1"
              placeholder="moderation, report, content, user"
              list="daftar-aksi"
            />
            <datalist id="daftar-aksi">
              <option value="moderation"></option>

              <option value="report"></option>

              <option value="content"></option>

              <option value="user"></option>
            </datalist>
          </div>
          <button type="submit" class="rk-btn rk-btn-secondary rk-btn-sm">Terapkan</button>
        </form>

        <.empty_state
          :if={@entri == []}
          icon="scroll-text"
          title="Belum ada entri"
          description="Jejak audit akan terisi setelah moderator menjalankan tindakan pertamanya."
        />
        <div :if={@entri != []} class="rk-card overflow-hidden">
          <div class="overflow-x-auto rk-scroll-thin">
            <table class="w-full text-left text-sm">
              <caption class="rk-sr-only">Entri jejak audit tindakan administratif</caption>

              <thead class="border-b border-line bg-surface-muted text-xs uppercase tracking-wide text-ink-muted">
                <tr>
                  <th scope="col" class="px-4 py-2.5 font-medium">Waktu</th>

                  <th scope="col" class="px-4 py-2.5 font-medium">Aktor</th>

                  <th scope="col" class="px-4 py-2.5 font-medium">Aksi</th>

                  <th scope="col" class="px-4 py-2.5 font-medium">Sasaran</th>

                  <th scope="col" class="px-4 py-2.5 font-medium">Keterangan</th>
                </tr>
              </thead>

              <tbody class="divide-y divide-line">
                <tr :for={entri <- @entri} class="align-top">
                  <td class="whitespace-nowrap px-4 py-3 text-xs text-ink-muted">
                    <.waktu at={entri.inserted_at} />
                  </td>

                  <td class="px-4 py-3 text-ink-soft">{nama_aktor(entri.actor)}</td>

                  <td class="px-4 py-3">
                    <code class="rounded bg-surface-muted px-1.5 py-0.5 text-xs text-ink-soft">
                      {entri.action}
                    </code>
                  </td>

                  <td class="px-4 py-3 text-xs text-ink-muted">
                    {entri.target_type} #{entri.target_id}
                  </td>

                  <td class="px-4 py-3 text-xs text-ink-muted">{ringkas_metadata(entri.metadata)}</td>
                </tr>
              </tbody>
            </table>
          </div>
        </div>

        <.pagination
          page={@halaman}
          total_pages={@total_halaman}
          path="/admin/audit"
          params={%{"aksi" => @aksi}}
        />
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def handle_event("saring", params, socket) do
    kueri =
      %{"aksi" => params["aksi"]}
      |> Enum.reject(fn {_k, v} -> v in [nil, ""] end)
      |> URI.encode_query()

    {:noreply, push_patch(socket, to: alamat(kueri))}
  end

  defp alamat(""), do: "/admin/audit"
  defp alamat(kueri), do: "/admin/audit?" <> kueri

  defp kosong_jadi_nil(nilai) when nilai in [nil, ""], do: nil
  defp kosong_jadi_nil(nilai), do: nilai

  defp halaman_valid(nilai) do
    case Integer.parse(to_string(nilai || "1")) do
      {angka, _} when angka > 0 -> angka
      _ -> 1
    end
  end

  defp nama_aktor(nil), do: "Sistem"
  defp nama_aktor(%{display_name: nama}), do: nama

  defp ringkas_metadata(nil), do: "—"

  defp ringkas_metadata(metadata) when is_map(metadata) do
    metadata
    |> Enum.reject(fn {_k, v} -> is_nil(v) end)
    |> Enum.map_join(" · ", fn {k, v} -> "#{k}: #{nilai_teks(v)}" end)
    |> case do
      "" -> "—"
      teks -> teks
    end
  end

  defp ringkas_metadata(_), do: "—"

  defp nilai_teks(v) when is_binary(v), do: v
  defp nilai_teks(v), do: inspect(v)
end
