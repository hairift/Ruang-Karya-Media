defmodule RuangKaryaWeb.CollaborationLive.Show do
  @moduledoc """
  Detail peluang kolaborasi beserta formulir lamaran.

  Pemilik proyek melihat seluruh lamaran yang masuk dan dapat menerima atau
  menolaknya. Pelamar melihat status lamarannya sendiri dan dapat membatalkan
  selama belum diputuskan.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.Collaborations
  alias RuangKarya.Collaborations.{Opportunity, Request}

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    case Collaborations.get_opportunity(id) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "Peluang kolaborasi tidak ditemukan.")
         |> push_navigate(to: ~p"/collaborations")}

      peluang ->
        viewer = socket.assigns.current_scope.user

        {:ok,
         socket
         |> assign(:peluang, peluang)
         |> assign(:viewer, viewer)
         |> assign(:kelola, Collaborations.can_manage?(peluang, viewer))
         |> assign(:lamaran_form, to_form(%{"message" => ""}, as: "request"))
         |> muat_lamaran()}
    end
  end

  defp muat_lamaran(socket) do
    viewer = socket.assigns.viewer

    lamaran_saya =
      if viewer do
        socket.assigns.peluang
        |> Collaborations.list_requests()
        |> Enum.find(&(&1.user_id == viewer.id))
      end

    assign(socket,
      lamaran_saya: lamaran_saya,
      lamaran:
        if(socket.assigns.kelola,
          do: Collaborations.list_requests(socket.assigns.peluang),
          else: []
        )
    )
  end

  @impl true
  def handle_event("ajukan", %{"request" => params}, socket) do
    case socket.assigns.viewer do
      nil ->
        {:noreply, put_flash(socket, :error, "Masuk terlebih dahulu untuk melamar.")}

      viewer ->
        case Collaborations.apply(viewer, socket.assigns.peluang, params) do
          {:ok, _} ->
            {:noreply,
             socket
             |> muat_lamaran()
             |> assign(:lamaran_form, to_form(%{"message" => ""}, as: "request"))
             |> put_flash(:info, "Lamaran terkirim. Pemilik proyek akan meninjau lamaran Anda.")}

          {:error, :sudah_melamar} ->
            {:noreply, put_flash(socket, :error, "Anda sudah melamar peluang ini.")}

          {:error, :peluang_ditutup} ->
            {:noreply, put_flash(socket, :error, "Peluang ini sudah ditutup.")}

          {:error, %Ecto.Changeset{} = changeset} ->
            {:noreply, assign(socket, :lamaran_form, to_form(changeset, as: "request"))}

          {:error, _} ->
            {:noreply, put_flash(socket, :error, "Lamaran tidak dapat dikirim.")}
        end
    end
  end

  def handle_event("batalkan", %{"id" => id}, socket) do
    case socket.assigns.viewer do
      nil ->
        {:noreply, socket}

      viewer ->
        lamaran =
          Enum.find(
            socket.assigns.lamaran_saya && [socket.assigns.lamaran_saya],
            &(&1.id == to_integer(id))
          )

        case lamaran && Collaborations.cancel_request(viewer, lamaran) do
          {:ok, _} ->
            {:noreply, socket |> muat_lamaran() |> put_flash(:info, "Lamaran dibatalkan.")}

          _ ->
            {:noreply, put_flash(socket, :error, "Lamaran tidak dapat dibatalkan.")}
        end
    end
  end

  def handle_event("terima", %{"id" => id}, socket) do
    proses_lamaran(socket, id, :terima)
  end

  def handle_event("tolak", %{"id" => id}, socket) do
    proses_lamaran(socket, id, :tolak)
  end

  def handle_event("tutup_peluang", _params, socket) do
    if socket.assigns.kelola do
      Collaborations.close_opportunity(socket.assigns.peluang)

      {:noreply,
       socket
       |> assign(:peluang, Collaborations.get_opportunity!(socket.assigns.peluang.id))
       |> put_flash(:info, "Peluang ditutup.")}
    else
      {:noreply, put_flash(socket, :error, "Anda tidak berhak menutup peluang ini.")}
    end
  end

  defp proses_lamaran(socket, id, aksi) do
    viewer = socket.assigns.viewer

    cond do
      is_nil(viewer) ->
        {:noreply, put_flash(socket, :error, "Anda harus masuk.")}

      not socket.assigns.kelola ->
        {:noreply,
         put_flash(socket, :error, "Hanya pemilik proyek yang dapat memutuskan lamaran.")}

      true ->
        lamaran = Enum.find(socket.assigns.lamaran, &(&1.id == to_integer(id)))

        hasil =
          case {aksi, lamaran} do
            {:terima, %Request{}} -> Collaborations.accept_request(lamaran, viewer)
            {:tolak, %Request{}} -> Collaborations.reject_request(lamaran, viewer)
            _ -> {:error, :not_found}
          end

        case hasil do
          {:ok, _} ->
            pesan =
              if aksi == :terima,
                do: "Lamaran diterima. Pelamar kini anggota proyek.",
                else: "Lamaran ditolak."

            {:noreply, socket |> muat_lamaran() |> put_flash(:info, pesan)}

          _ ->
            {:noreply, put_flash(socket, :error, "Lamaran tidak dapat diproses.")}
        end
    end
  end

  defp to_integer(nilai) when is_integer(nilai), do: nilai
  defp to_integer(nilai) when is_binary(nilai), do: String.to_integer(nilai)

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={:kolaborasi}
      judul_halaman={@peluang.title}
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <.link
          navigate={~p"/collaborations"}
          class="inline-flex items-center gap-1.5 text-sm text-ink-muted hover:text-ink"
        >
          <.icon name="arrow-left" class="size-4" /> Semua peluang
        </.link>

        <section class="rk-card p-4 sm:p-6">
          <div class="flex flex-wrap items-center gap-2">
            <span class={[
              "rk-badge",
              if(@peluang.status == "open", do: "rk-badge-sage", else: "rk-badge-neutral")
            ]}>
              {if @peluang.status == "open", do: "Terbuka", else: "Ditutup"}
            </span>
            <span :if={@peluang.role_title} class="rk-chip text-xs">{@peluang.role_title}</span>
            <span :if={@peluang.commitment} class="rk-chip text-xs">{@peluang.commitment}</span>
            <span :if={@peluang.deadline} class="text-xs text-ink-muted">
              Batas {RuangKaryaWeb.Components.UI.tanggal(@peluang.deadline)}
            </span>
          </div>

          <h1 class="mt-3 font-display text-2xl font-semibold leading-tight tracking-tight text-ink sm:text-3xl">
            {@peluang.title}
          </h1>

          <p class="mt-2 text-sm text-ink-muted">
            Proyek
            <.link
              navigate={~p"/projects/#{@peluang.project.slug}"}
              class="font-medium text-accent hover:underline"
            >
              {@peluang.project.title}
            </.link>
            · dibuka oleh
            <.link
              navigate={~p"/u/#{@peluang.user.username}"}
              class="font-medium text-accent hover:underline"
            >
              {@peluang.user.display_name}
            </.link>
          </p>

          <p
            :if={@peluang.description}
            class="mt-4 whitespace-pre-line text-sm leading-relaxed text-ink-soft"
          >
            {@peluang.description}
          </p>

          <div :if={@peluang.skills_needed} class="mt-4">
            <h2 class="text-xs font-semibold uppercase tracking-wider text-ink-muted">
              Keahlian dibutuhkan
            </h2>
            <ul class="mt-2 flex flex-wrap gap-1.5" role="list">
              <li :for={keahlian <- Opportunity.daftar_keahlian(@peluang)} class="rk-chip text-xs">
                {keahlian}
              </li>
            </ul>
          </div>

          <div :if={@kelola} class="mt-5 flex flex-wrap gap-2 border-t border-line pt-4">
            <.link
              navigate={~p"/collaborations/#{@peluang.id}/edit"}
              class="rk-btn rk-btn-secondary rk-btn-sm"
            >
              <.icon name="pencil" class="size-4" /> Sunting peluang
            </.link>
            <button
              :if={@peluang.status == "open"}
              type="button"
              phx-click="tutup_peluang"
              data-confirm="Tutup peluang ini? Lamaran baru tidak akan diterima."
              class="rk-btn rk-btn-ghost rk-btn-sm"
            >
              Tutup peluang
            </button>
          </div>
        </section>

        <%!-- Formulir lamaran --%>
        <section
          :if={@peluang.status == "open" and not @kelola}
          class="rk-card p-4 sm:p-5"
          aria-labelledby="judul-lamar"
        >
          <h2 id="judul-lamar" class="text-base font-semibold text-ink">Ajukan lamaran</h2>

          <div
            :if={@lamaran_saya}
            class="mt-3 rounded-[var(--radius-field)] border border-line bg-surface-2 p-3.5"
          >
            <div class="flex flex-wrap items-center gap-2">
              <span class={["rk-badge", Request.kelas_status(@lamaran_saya.status)]}>
                {Request.label_status(@lamaran_saya.status)}
              </span>
              <.waktu at={@lamaran_saya.inserted_at} />
            </div>
            <p :if={@lamaran_saya.message} class="mt-2 text-sm leading-relaxed text-ink-soft">
              {@lamaran_saya.message}
            </p>
            <button
              :if={@lamaran_saya.status == "pending"}
              type="button"
              phx-click="batalkan"
              phx-value-id={@lamaran_saya.id}
              data-confirm="Batalkan lamaran ini?"
              class="rk-btn rk-btn-ghost rk-btn-sm mt-3"
            >
              Batalkan lamaran
            </button>
          </div>

          <div :if={!@lamaran_saya and !@viewer} class="mt-3">
            <.link navigate={~p"/users/log-in"} class="rk-btn rk-btn-primary rk-btn-sm">
              Masuk untuk melamar
            </.link>
          </div>

          <.form
            :if={!@lamaran_saya and @viewer}
            for={@lamaran_form}
            id="lamaran_form"
            phx-submit="ajukan"
            class="mt-3 space-y-3"
          >
            <.input
              field={@lamaran_form[:message]}
              type="textarea"
              label="Pesan untuk pemilik proyek"
              rows="4"
              maxlength="1000"
              placeholder="Ceritakan pengalaman yang relevan dan bagaimana Anda dapat membantu."
              required
            />
            <.button type="submit" variant="primary" size="sm" phx-disable-with="Mengirim...">
              Kirim lamaran
            </.button>
          </.form>
        </section>

        <%!-- Daftar lamaran untuk pengelola --%>
        <section :if={@kelola} class="rk-card p-4 sm:p-5" aria-labelledby="judul-lamaran-masuk">
          <div class="flex items-center justify-between gap-3">
            <h2 id="judul-lamaran-masuk" class="text-base font-semibold text-ink">
              Lamaran masuk
              <span class="ml-1 text-sm font-normal text-ink-muted">({length(@lamaran)})</span>
            </h2>
          </div>

          <p :if={@lamaran == []} class="mt-3 text-sm text-ink-muted">
            Belum ada lamaran. Bagikan tautan peluang ini agar lebih banyak orang melihatnya.
          </p>

          <ul :if={@lamaran != []} class="mt-3 divide-y divide-line" role="list">
            <li :for={lamaran <- @lamaran} class="py-3.5">
              <div class="flex items-start gap-3">
                <.avatar user={lamaran.user} size="sm" />
                <div class="min-w-0 flex-1">
                  <div class="flex flex-wrap items-center gap-2">
                    <.link
                      navigate={~p"/u/#{lamaran.user.username}"}
                      class="text-sm font-semibold text-ink hover:text-accent"
                    >
                      {lamaran.user.display_name}
                    </.link>
                    <span class={["rk-badge", Request.kelas_status(lamaran.status)]}>
                      {Request.label_status(lamaran.status)}
                    </span>
                    <.waktu at={lamaran.inserted_at} />
                  </div>

                  <p :if={lamaran.message} class="mt-1.5 text-sm leading-relaxed text-ink-soft">
                    {lamaran.message}
                  </p>

                  <div :if={lamaran.status == "pending"} class="mt-2 flex gap-2">
                    <button
                      type="button"
                      phx-click="terima"
                      phx-value-id={lamaran.id}
                      class="rk-btn rk-btn-primary rk-btn-sm"
                    >
                      Terima
                    </button>
                    <button
                      type="button"
                      phx-click="tolak"
                      phx-value-id={lamaran.id}
                      data-confirm="Tolak lamaran ini?"
                      class="rk-btn rk-btn-ghost rk-btn-sm"
                    >
                      Tolak
                    </button>
                  </div>
                </div>
              </div>
            </li>
          </ul>
        </section>
      </div>
    </Layouts.app>
    """
  end
end
