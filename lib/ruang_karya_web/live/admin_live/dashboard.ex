defmodule RuangKaryaWeb.AdminLive.Dashboard do
  @moduledoc """
  Ringkasan keadaan platform untuk moderator dan administrator.

  Menampilkan angka penting, laporan terbaru, dan jejak tindakan terakhir agar
  antrean moderasi dapat dinilai dalam sekali lihat.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.{Accounts, Moderation, Posts, Projects}

  @impl true
  def mount(_params, _session, socket) do
    socket = assign(socket, :page_title, "Panel moderasi")

    {:ok,
     assign(socket,
       jumlah_pengguna: Accounts.count_users(),
       jumlah_pengguna_aktif: Accounts.count_users(status: "active"),
       jumlah_postingan: Posts.count_published(),
       jumlah_proyek: Projects.count_projects(),
       laporan_terbuka: Moderation.count_open_reports(),
       laporan_terbaru: Moderation.list_reports(page_size: 6),
       tindakan_terakhir: Moderation.list_recent_actions(6)
     )}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={nil}
      judul_halaman="Panel moderasi"
      lebar="lebar"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <div>
          <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">Panel moderasi</h1>
          
          <p class="mt-1 text-sm text-ink-muted">
            Ringkasan keadaan platform dan antrean laporan yang menunggu tinjauan.
          </p>
        </div>
         <RuangKaryaWeb.AdminLive.Nav.nav aktif={:ringkasan} />
        <div class="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
          <.statistik label="Pengguna" nilai={@jumlah_pengguna} ikon="users" />
          <.statistik label="Pengguna aktif" nilai={@jumlah_pengguna_aktif} ikon="user-check" />
          <.statistik label="Karya terbit" nilai={@jumlah_postingan} ikon="feather" />
          <.statistik label="Laporan terbuka" nilai={@laporan_terbuka} ikon="flag" />
        </div>
        
        <div class="grid gap-5 lg:grid-cols-2">
          <section class="rk-card p-4 sm:p-5" aria-labelledby="judul-laporan">
            <div class="flex items-center justify-between gap-3">
              <h2 id="judul-laporan" class="text-base font-semibold text-ink">Laporan terbaru</h2>
              
              <.link
                navigate={~p"/admin/reports"}
                class="text-sm font-medium text-accent hover:underline"
              >
                Semua laporan
              </.link>
            </div>
            
            <p :if={@laporan_terbaru == []} class="mt-3 text-sm text-ink-muted">
              Tidak ada laporan masuk.
            </p>
            
            <ul :if={@laporan_terbaru != []} class="mt-3 divide-y divide-line" role="list">
              <li :for={laporan <- @laporan_terbaru} class="flex items-center gap-2 py-2.5">
                <span class={["rk-badge", kelas_status(laporan.status)]}>{label_status(laporan.status)}</span>
                <span class="min-w-0 flex-1 truncate text-sm text-ink-soft">
                  {laporan.subject_type} #{laporan.subject_id}
                </span>
                
                <.link
                  navigate={~p"/admin/reports/#{laporan.id}"}
                  class="shrink-0 text-xs font-medium text-accent hover:underline"
                >
                  Tinjau
                </.link>
              </li>
            </ul>
          </section>
          
          <section class="rk-card p-4 sm:p-5" aria-labelledby="judul-tindakan">
            <div class="flex items-center justify-between gap-3">
              <h2 id="judul-tindakan" class="text-base font-semibold text-ink">Tindakan terakhir</h2>
              
              <.link
                navigate={~p"/admin/audit"}
                class="text-sm font-medium text-accent hover:underline"
              >
                Jejak audit
              </.link>
            </div>
            
            <p :if={@tindakan_terakhir == []} class="mt-3 text-sm text-ink-muted">
              Belum ada tindakan moderasi yang tercatat.
            </p>
            
            <ul :if={@tindakan_terakhir != []} class="mt-3 divide-y divide-line" role="list">
              <li :for={tindakan <- @tindakan_terakhir} class="py-2.5">
                <p class="text-sm text-ink-soft">
                  <span class="font-medium text-ink">{tindakan.moderator.display_name}</span> {" · "}{RuangKarya.Moderation.ModerationAction.label_aksi(
                    tindakan.action
                  )}
                </p>
                
                <p class="mt-0.5 text-xs text-ink-muted">
                  <.waktu at={tindakan.inserted_at} />
                  <span :if={tindakan.reason}> · {tindakan.reason}</span>
                </p>
              </li>
            </ul>
          </section>
        </div>
        
        <div class="rk-card flex flex-wrap items-center gap-3 p-4">
          <p class="text-sm text-ink-muted">
            Panel ini hanya dapat diakses moderator dan administrator. Setiap tindakan
            tercatat pada jejak audit.
          </p>
        </div>
      </div>
    </Layouts.app>
    """
  end

  defp label_status("open"), do: "Baru"
  defp label_status("reviewing"), do: "Ditinjau"
  defp label_status("resolved"), do: "Selesai"
  defp label_status("dismissed"), do: "Diabaikan"
  defp label_status(_), do: "Tidak diketahui"

  defp kelas_status("open"), do: "rk-badge-warning"
  defp kelas_status("reviewing"), do: "rk-badge-accent"
  defp kelas_status("resolved"), do: "rk-badge-sage"
  defp kelas_status(_), do: "rk-badge-neutral"
end
