defmodule RuangKaryaWeb.CollaborationLive.Form do
  @moduledoc """
  Formulir pembukaan dan penyuntingan peluang kolaborasi.

  Peluang selalu terikat pada satu proyek. Pada pembuatan baru, proyek dipilih
  dari proyek yang dikelola pengguna; pada penyuntingan, proyek tidak dapat
  dipindahkan agar lamaran yang sudah masuk tetap konsisten.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.{Collaborations, Projects}
  alias RuangKarya.Collaborations.Opportunity

  @impl true
  def mount(params, _session, socket) do
    viewer = socket.assigns.current_scope.user

    case socket.assigns.live_action do
      :edit ->
        peluang = Collaborations.get_opportunity!(params["id"])

        if Collaborations.can_manage?(peluang, viewer) do
          {:ok,
           socket
           |> assign(:peluang, peluang)
           |> assign(:proyek, peluang.project)
           |> assign(
             :form,
             to_form(Collaborations.change_opportunity(peluang), as: "opportunity")
           )}
        else
          {:ok,
           socket
           |> put_flash(:error, "Anda tidak berhak menyunting peluang ini.")
           |> push_navigate(to: ~p"/collaborations")}
        end

      _ ->
        proyek_id = params["project"]

        proyek =
          with id when not is_nil(id) <- proyek_id,
               %{} = proyek <- Projects.get_project(id),
               true <- Projects.can_manage?(proyek, viewer) do
            proyek
          else
            _ -> nil
          end

        if proyek do
          {:ok,
           socket
           |> assign(:peluang, %Opportunity{project_id: proyek.id, user_id: viewer.id})
           |> assign(:proyek, proyek)
           |> assign(
             :form,
             to_form(Collaborations.change_opportunity(%Opportunity{}), as: "opportunity")
           )}
        else
          {:ok,
           socket
           |> assign(:peluang, nil)
           |> assign(:proyek, nil)
           |> assign(:form, nil)
           |> assign(:proyek_dikelola, proyek_dikelola(viewer))}
        end
    end
  end

  defp proyek_dikelola(nil), do: []

  defp proyek_dikelola(viewer) do
    viewer.id
    |> Projects.list_user_projects(viewer, page_size: 50)
    |> Enum.filter(&Projects.can_manage?(&1, viewer))
  end

  @impl true
  def handle_event("validate", %{"opportunity" => params}, socket) do
    changeset =
      socket.assigns.peluang
      |> Collaborations.change_opportunity(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(changeset, as: "opportunity"))}
  end

  def handle_event("simpan", %{"opportunity" => params}, socket) do
    viewer = socket.assigns.current_scope.user

    hasil =
      case socket.assigns.live_action do
        :edit -> Collaborations.update_opportunity(socket.assigns.peluang, params)
        _ -> Collaborations.create_opportunity(viewer, socket.assigns.proyek, params)
      end

    case hasil do
      {:ok, peluang} ->
        {:noreply,
         socket
         |> put_flash(:info, "Peluang kolaborasi disimpan.")
         |> push_navigate(to: ~p"/collaborations/#{peluang.id}")}

      {:error, changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset, as: "opportunity"))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={:kolaborasi}
      judul_halaman={if @live_action == :edit, do: "Ubah peluang", else: "Peluang baru"}
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <div class="flex items-center justify-between gap-3">
          <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">
            {if @live_action == :edit, do: "Ubah peluang kolaborasi", else: "Buka peluang kolaborasi"}
          </h1>
          <.link navigate={~p"/collaborations"} class="text-sm text-ink-muted hover:text-ink">Batal</.link>
        </div>

        <div :if={is_nil(@proyek)} class="rk-card p-4 sm:p-5">
          <h2 class="text-base font-semibold text-ink">Pilih proyek terlebih dahulu</h2>
          <p class="mt-1 text-sm text-ink-muted">
            Peluang kolaborasi selalu terikat pada satu proyek yang Anda kelola.
          </p>

          <div :if={@proyek_dikelola == []} class="mt-3">
            <.empty_state
              icon="folder-plus"
              title="Belum ada proyek yang Anda kelola"
              description="Buat proyek terlebih dahulu, lalu buka peluang kolaborasi darinya."
            >
              <:action>
                <.link navigate={~p"/projects/new"} class="rk-btn rk-btn-primary rk-btn-sm">
                  Buat proyek
                </.link>
              </:action>
            </.empty_state>
          </div>

          <ul :if={@proyek_dikelola != []} class="mt-4 space-y-2" role="list">
            <li :for={proyek <- @proyek_dikelola}>
              <.link
                navigate={~p"/collaborations/new?project=#{proyek.id}"}
                class="flex items-center gap-3 rounded-[var(--radius-field)] border border-line px-3.5 py-3 hover:border-accent"
              >
                <span class="min-w-0 flex-1">
                  <span class="block truncate text-sm font-medium text-ink">{proyek.title}</span>
                  <span class="block truncate text-xs text-ink-muted">{proyek.summary ||
                    "Tanpa ringkasan"}</span>
                </span>
                <.icon name="chevron-right" class="size-4 shrink-0 text-ink-muted" />
              </.link>
            </li>
          </ul>
        </div>

        <div :if={@proyek} class="rk-card p-4 sm:p-5">
          <p class="text-sm text-ink-muted">
            Untuk proyek
            <.link
              navigate={~p"/projects/#{@proyek.slug}"}
              class="font-medium text-accent hover:underline"
            >
              {@proyek.title}
            </.link>
          </p>

          <.form
            for={@form}
            id="peluang_form"
            phx-change="validate"
            phx-submit="simpan"
            class="mt-4 space-y-4"
          >
            <.input
              field={@form[:title]}
              label="Judul peluang"
              maxlength="140"
              placeholder="Frontend developer untuk dashboard realtime"
              required
            />

            <.input
              field={@form[:role_title]}
              label="Peran"
              maxlength="80"
              placeholder="Frontend Developer"
              hint="Peran yang akan diisi, misalnya desainer antarmuka atau penulis teknis."
            />

            <.input
              field={@form[:description]}
              type="textarea"
              label="Deskripsi pekerjaan"
              rows="6"
              maxlength="4000"
              placeholder="Apa yang akan dikerjakan, bagaimana cara bekerja sama, dan apa yang sudah tersedia."
            />

            <.input
              field={@form[:skills_needed]}
              label="Keahlian dibutuhkan"
              maxlength="300"
              placeholder="Elixir, LiveView, Tailwind"
              hint="Pisahkan dengan koma."
            />

            <div class="grid gap-4 sm:grid-cols-3">
              <.input
                field={@form[:commitment]}
                label="Komitmen waktu"
                maxlength="80"
                placeholder="8 jam per minggu"
              />
              <.input field={@form[:deadline]} type="date" label="Batas lamaran" />
              <.input
                field={@form[:status]}
                type="select"
                label="Status"
                options={[{"Terbuka", "open"}, {"Ditutup", "closed"}]}
              />
            </div>

            <div class="flex justify-end gap-2 border-t border-line pt-4">
              <.button type="submit" variant="primary" phx-disable-with="Menyimpan...">
                {if @live_action == :edit, do: "Simpan perubahan", else: "Buka peluang"}
              </.button>
            </div>
          </.form>
        </div>
      </div>
    </Layouts.app>
    """
  end
end
