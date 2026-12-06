defmodule RuangKaryaWeb.AdminLive.Content do
  @moduledoc """
  Antrean konten yang dilaporkan.

  Halaman ini mengelompokkan laporan menurut sasaran sehingga moderator melihat
  satu konten sekali, berapa pun jumlah pelapornya. Menghapus konten otomatis
  menutup seluruh laporan yang masih terbuka pada sasaran tersebut.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.{Moderation, Posts}
  alias RuangKarya.Moderation.Report

  @tab ~w(postingan komentar)

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, page_title: "Moderasi konten")}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    {:noreply, muat(socket, params["tab"])}
  end

  defp muat(socket, tab_param) do
    tab = if tab_param in @tab, do: tab_param, else: "postingan"
    jenis = if tab == "postingan", do: "post", else: "comment"

    laporan =
      Moderation.list_reports(
        subject_type: jenis,
        status_in: ["open", "reviewing"],
        page_size: 100
      )

    assign(socket,
      tab: tab,
      entri: kelompokkan(laporan, jenis),
      jumlah_laporan: length(laporan)
    )
  end

  defp kelompokkan(laporan, jenis) do
    laporan
    |> Enum.group_by(& &1.subject_id)
    |> Enum.map(fn {subject_id, daftar} ->
      %{
        id: subject_id,
        laporan: daftar,
        jumlah: length(daftar),
        terbaru: Enum.max_by(daftar, & &1.inserted_at, DateTime),
        alasan: daftar |> Enum.map(&Report.label_alasan(&1.reason)) |> Enum.uniq(),
        sasaran: muat_sasaran(jenis, subject_id)
      }
    end)
    |> Enum.sort_by(& &1.terbaru.inserted_at, {:desc, DateTime})
  end

  defp muat_sasaran("post", id) do
    case Posts.get_post(id) do
      nil -> nil
      post -> %{teks: post.body, penulis: post.user, tautan: "/posts/#{post.id}"}
    end
  end

  defp muat_sasaran("comment", id) do
    case Posts.get_comment(id) do
      nil ->
        nil

      komentar ->
        %{
          teks: komentar.body,
          penulis: komentar.user,
          tautan: "/posts/#{komentar.post_id}"
        }
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={nil}
      judul_halaman="Moderasi konten"
      lebar="lebar"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <div>
          <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">Moderasi konten</h1>

          <p class="mt-1 text-sm text-ink-muted">
            {@jumlah_laporan} laporan terbuka pada {length(@entri)} sasaran.
          </p>
        </div>
        <RuangKaryaWeb.AdminLive.Nav.nav aktif={:konten} />
        <div class="flex gap-1 border-b border-line" role="tablist" aria-label="Jenis konten">
          <.link
            :for={{kunci, label} <- [{"postingan", "Postingan"}, {"komentar", "Komentar"}]}
            patch={"/admin/content?tab=#{kunci}"}
            role="tab"
            aria-selected={to_string(@tab == kunci)}
            class={[
              "rounded-t-[var(--radius-field)] px-3 py-2 text-sm font-medium",
              if(@tab == kunci,
                do: "border-b-2 border-accent text-accent",
                else: "text-ink-muted hover:text-ink"
              )
            ]}
          >
            {label}
          </.link>
        </div>

        <.empty_state
          :if={@entri == []}
          icon="shield-check"
          title="Antrean bersih"
          description="Tidak ada konten terlapor yang menunggu tinjauan pada kategori ini."
        />
        <ul :if={@entri != []} class="space-y-3" role="list">
          <li :for={entri <- @entri} class="rk-card p-4 sm:p-5">
            <div class="flex flex-wrap items-start justify-between gap-3">
              <div class="min-w-0 flex-1">
                <p class="text-xs uppercase tracking-wide text-ink-muted">
                  {entri.jumlah} laporan · alasan: {Enum.join(entri.alasan, ", ")}
                </p>

                <p :if={entri.sasaran} class="mt-2 whitespace-pre-line break-words text-sm text-ink">
                  {entri.sasaran.teks}
                </p>

                <p :if={is_nil(entri.sasaran)} class="mt-2 text-sm italic text-ink-muted">
                  Konten sudah tidak tersedia.
                </p>

                <p :if={entri.sasaran && entri.sasaran.penulis} class="mt-2 text-xs text-ink-muted">
                  Oleh {entri.sasaran.penulis.display_name}
                  <span :if={entri.sasaran.tautan}>
                    ·
                    <.link navigate={entri.sasaran.tautan} class="text-accent hover:underline">lihat di aplikasi</.link>
                  </span>
                </p>
              </div>

              <div class="flex shrink-0 flex-wrap gap-2">
                <.link
                  navigate={~p"/admin/reports/#{hd(entri.laporan).id}"}
                  class="rk-btn rk-btn-ghost rk-btn-sm"
                >
                  Tinjau laporan
                </.link>

                <button
                  :if={entri.sasaran}
                  type="button"
                  phx-click="hapus"
                  phx-value-id={entri.id}
                  data-confirm="Hapus konten ini beserta seluruh laporannya? Tindakan ini tidak dapat dibatalkan."
                  class="rk-btn rk-btn-danger rk-btn-sm"
                >
                  Hapus konten
                </button>
              </div>
            </div>
          </li>
        </ul>
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def handle_event("hapus", %{"id" => id}, socket) do
    moderator = socket.assigns.current_scope.user

    with {subject_id, ""} <- Integer.parse(id),
         :ok <- hapus_konten(socket.assigns.tab, subject_id, moderator) do
      tutup_laporan(socket.assigns.tab, subject_id, moderator)

      {:noreply,
       socket
       |> put_flash(:info, "Konten dihapus dan laporan terkait ditutup.")
       |> muat(socket.assigns.tab)}
    else
      _ ->
        {:noreply, put_flash(socket, :error, "Konten gagal dihapus.")}
    end
  end

  defp hapus_konten("postingan", id, moderator) do
    case Posts.get_post(id) do
      nil ->
        {:error, :tidak_ada}

      post ->
        case Posts.delete_post(post) do
          {:ok, _} ->
            Moderation.log(moderator, "content.post_deleted", "post", id, %{})
            :ok

          error ->
            error
        end
    end
  end

  defp hapus_konten("komentar", id, moderator) do
    case Posts.get_comment(id) do
      nil ->
        {:error, :tidak_ada}

      komentar ->
        case Posts.delete_comment(moderator, komentar) do
          {:ok, _} ->
            Moderation.log(moderator, "content.comment_deleted", "comment", id, %{})
            :ok

          error ->
            error
        end
    end
  end

  defp tutup_laporan(tab, subject_id, moderator) do
    jenis = if tab == "postingan", do: "post", else: "comment"

    Moderation.list_reports(
      subject_type: jenis,
      status_in: ["open", "reviewing"],
      page_size: 200
    )
    |> Enum.filter(&(&1.subject_id == subject_id))
    |> Enum.each(fn laporan ->
      Moderation.resolve_report(laporan, moderator, %{
        "status" => "resolved",
        "resolution_note" => "Konten dihapus melalui panel moderasi."
      })
    end)
  end
end
