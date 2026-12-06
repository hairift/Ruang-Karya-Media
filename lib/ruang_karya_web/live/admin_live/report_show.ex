defmodule RuangKaryaWeb.AdminLive.ReportShow do
  @moduledoc """
  Halaman tinjauan satu laporan.

  Moderator dapat melihat konteks sasaran, menandai laporan sedang ditinjau, lalu
  menyelesaikannya dengan catatan resolusi. Setiap keputusan tercatat pada jejak
  audit melalui `RuangKarya.Moderation.resolve_report/3`.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.{Accounts, Moderation, Posts}
  alias RuangKarya.Moderation.Report

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    case Integer.parse(id) do
      {angka, ""} ->
        laporan = Moderation.get_report!(angka)
        socket = assign(socket, laporan: laporan, page_title: "Laporan ##{laporan.id}")
        {:ok, muat_form(socket)}

      _ ->
        {:ok,
         socket
         |> put_flash(:error, "Laporan tidak ditemukan.")
         |> push_navigate(to: ~p"/admin/reports")}
    end
  rescue
    Ecto.NoResultsError ->
      {:ok,
       socket
       |> put_flash(:error, "Laporan tidak ditemukan.")
       |> push_navigate(to: ~p"/admin/reports")}
  end

  defp muat_form(socket) do
    assign(socket,
      form: to_form(%{"status" => "resolved", "resolution_note" => ""}, as: :resolusi),
      sasaran: muat_sasaran(socket.assigns.laporan)
    )
  end

  defp muat_sasaran(%Report{subject_type: "post", subject_id: id}) do
    case Posts.get_post(id) do
      nil ->
        %{jenis: "post", label: "Postingan", teks: "Postingan sudah tidak tersedia.", tautan: nil}

      post ->
        %{
          jenis: "post",
          label: "Postingan",
          teks: post.body,
          tautan: "/posts/#{post.id}",
          penulis: post.user && post.user.display_name
        }
    end
  end

  defp muat_sasaran(%Report{subject_type: "user", subject_id: id}) do
    case Accounts.get_user(id) do
      nil ->
        %{jenis: "user", label: "Pengguna", teks: "Akun sudah tidak tersedia.", tautan: nil}

      user ->
        %{
          jenis: "user",
          label: "Pengguna",
          teks: "#{user.display_name} (@#{user.username})",
          tautan: "/admin/users/#{user.username}",
          penulis: nil
        }
    end
  end

  defp muat_sasaran(%Report{subject_type: jenis, subject_id: id}) do
    %{jenis: jenis, label: jenis, teks: "Sasaran ##{id}", tautan: nil, penulis: nil}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={nil}
      judul_halaman={@page_title}
      lebar="sempit"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <div class="flex flex-wrap items-center justify-between gap-3">
          <div>
            <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">
              Laporan #{@laporan.id}
            </h1>
            <p class="mt-1 text-sm text-ink-muted">
              Dikirim <.waktu at={@laporan.inserted_at} /> oleh {@laporan.reporter.display_name}.
            </p>
          </div>
          <.link navigate={~p"/admin/reports"} class="rk-btn rk-btn-ghost rk-btn-sm">
            <.icon name="arrow-left" class="size-4" /> Kembali
          </.link>
        </div>

        <RuangKaryaWeb.AdminLive.Nav.nav aktif={:laporan} />

        <div class="grid gap-4 sm:grid-cols-2">
          <div class="rk-card p-4">
            <p class="rk-label">Status</p>
            <p class="mt-1.5">
              <span class={["rk-badge", Report.kelas_status(@laporan.status)]}>
                {Report.label_status(@laporan.status)}
              </span>
            </p>
          </div>
          <div class="rk-card p-4">
            <p class="rk-label">Alasan</p>
            <p class="mt-1.5 text-sm text-ink">{Report.label_alasan(@laporan.reason)}</p>
          </div>
        </div>

        <section class="rk-card p-4 sm:p-5" aria-labelledby="judul-sasaran">
          <h2 id="judul-sasaran" class="text-base font-semibold text-ink">
            Sasaran laporan
          </h2>
          <p class="mt-1 text-xs uppercase tracking-wide text-ink-muted">{@sasaran.label}</p>
          <p class="mt-2 whitespace-pre-line break-words text-sm text-ink-soft">{@sasaran.teks}</p>
          <p :if={@sasaran[:penulis]} class="mt-2 text-xs text-ink-muted">
            Ditulis oleh {@sasaran[:penulis]}
          </p>
          <.link
            :if={@sasaran[:tautan]}
            navigate={@sasaran[:tautan]}
            class="mt-3 inline-flex text-sm font-medium text-accent hover:underline"
          >
            Buka sasaran laporan
          </.link>
        </section>

        <section :if={@laporan.details} class="rk-card p-4 sm:p-5" aria-labelledby="judul-keterangan">
          <h2 id="judul-keterangan" class="text-base font-semibold text-ink">Keterangan pelapor</h2>
          <p class="mt-2 whitespace-pre-line break-words text-sm text-ink-soft">{@laporan.details}</p>
        </section>

        <section
          :if={@laporan.status in ["open", "reviewing"]}
          class="rk-card p-4 sm:p-5"
          aria-labelledby="judul-putusan"
        >
          <h2 id="judul-putusan" class="text-base font-semibold text-ink">Putusan</h2>
          <p class="mt-1 text-sm text-ink-muted">
            Catatan resolusi disimpan bersama laporan agar keputusan dapat ditelusuri.
          </p>

          <.form for={@form} phx-submit="selesaikan" class="mt-4 space-y-4">
            <.input
              field={@form[:status]}
              type="select"
              label="Status akhir"
              options={[{"Selesai dan ditindak", "resolved"}, {"Diabaikan", "dismissed"}]}
            />
            <.input
              field={@form[:resolution_note]}
              type="textarea"
              label="Catatan resolusi"
              rows="4"
              hint="Jelaskan keputusan yang diambil, misalnya konten dihapus atau laporan tidak terbukti."
            />

            <div class="flex flex-wrap gap-2">
              <.button type="submit" variant="primary">Simpan putusan</.button>
              <button
                :if={@laporan.status == "open"}
                type="button"
                phx-click="tandai_ditinjau"
                class="rk-btn rk-btn-secondary"
              >
                Tandai sedang ditinjau
              </button>
            </div>
          </.form>
        </section>

        <section
          :if={@laporan.status in ["resolved", "dismissed"]}
          class="rk-card p-4 sm:p-5"
          aria-labelledby="judul-hasil"
        >
          <h2 id="judul-hasil" class="text-base font-semibold text-ink">Hasil penanganan</h2>
          <dl class="mt-3 space-y-2 text-sm">
            <div class="flex gap-2">
              <dt class="w-28 shrink-0 text-ink-muted">Status</dt>
              <dd class="text-ink">{Report.label_status(@laporan.status)}</dd>
            </div>
            <div class="flex gap-2">
              <dt class="w-28 shrink-0 text-ink-muted">Ditangani oleh</dt>
              <dd class="text-ink">{nama_peninjau(@laporan.resolved_by)}</dd>
            </div>
            <div class="flex gap-2">
              <dt class="w-28 shrink-0 text-ink-muted">Waktu</dt>
              <dd class="text-ink">
                <span :if={@laporan.resolved_at}><.waktu at={@laporan.resolved_at} /></span>
                <span :if={is_nil(@laporan.resolved_at)}>Belum tercatat</span>
              </dd>
            </div>
            <div :if={@laporan.resolution_note} class="flex gap-2">
              <dt class="w-28 shrink-0 text-ink-muted">Catatan</dt>
              <dd class="whitespace-pre-line break-words text-ink">{@laporan.resolution_note}</dd>
            </div>
          </dl>
        </section>

        <div :if={@sasaran.jenis == "user"} class="rk-card flex flex-wrap items-center gap-3 p-4">
          <p class="flex-1 text-sm text-ink-muted">
            Tindakan terhadap akun diatur dari halaman pengguna agar riwayatnya menyatu.
          </p>
          <.link navigate={@sasaran.tautan} class="rk-btn rk-btn-secondary rk-btn-sm">
            Kelola akun
          </.link>
        </div>
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def handle_event("tandai_ditinjau", _params, socket) do
    {:ok, laporan} = Moderation.mark_reviewing(socket.assigns.laporan)

    {:noreply,
     socket
     |> assign(laporan: Moderation.get_report!(laporan.id))
     |> put_flash(:info, "Laporan ditandai sedang ditinjau.")}
  end

  def handle_event("selesaikan", %{"resolusi" => params}, socket) do
    moderator = socket.assigns.current_scope.user

    case Moderation.resolve_report(socket.assigns.laporan, moderator, params) do
      {:ok, laporan} ->
        {:noreply,
         socket
         |> assign(laporan: Moderation.get_report!(laporan.id))
         |> put_flash(:info, "Putusan laporan tersimpan.")}

      {:error, _changeset} ->
        {:noreply, put_flash(socket, :error, "Putusan gagal disimpan. Periksa kembali isian.")}
    end
  end

  # `resolved_by` dapat berupa asosiasi yang belum dimuat setelah pembaruan,
  # sehingga klausa penjaga mencegah kesalahan saat data belum lengkap.
  defp nama_peninjau(nil), do: "Belum ada"
  defp nama_peninjau(%RuangKarya.Accounts.User{display_name: nama}), do: nama
  defp nama_peninjau(_), do: "Belum ada"
end
