defmodule RuangKaryaWeb.ProfileLive.Following do
  @moduledoc """
  Daftar akun yang diikuti seorang kreator.

  Setiap baris menyediakan tombol ikuti atau berhenti mengikuti yang divalidasi
  di server, sehingga daftar ini sekaligus menjadi jalan pintas untuk mengikuti
  akun yang diikuti orang lain.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.{Accounts, Profiles, Social}

  @impl true
  def mount(%{"username" => username}, _session, socket) do
    case Accounts.get_user_with_profile_by_username(username) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "Profil tidak ditemukan.")
         |> push_navigate(to: ~p"/explore")}

      pemilik ->
        {:ok,
         socket
         |> assign(:pemilik, pemilik)
         |> assign(:viewer, socket.assigns.current_scope.user)
         |> assign(:statistik, Profiles.statistik(pemilik.id))
         |> muat_diikuti()}
    end
  end

  defp muat_diikuti(socket) do
    daftar =
      socket.assigns.pemilik.id
      |> Social.list_following(page_size: 50)
      |> Enum.map(& &1.following)

    assign(socket,
      daftar: daftar,
      relasi:
        Enum.map(daftar, fn pengguna -> {pengguna.id, relasi(socket.assigns.viewer, pengguna)} end)
        |> Map.new()
    )
  end

  defp relasi(nil, _), do: :belum
  defp relasi(%{id: id}, %{id: id}), do: :diri_sendiri
  defp relasi(viewer, lain), do: if(Social.following?(viewer, lain), do: :mengikuti, else: :belum)

  @impl true
  def handle_event("ikuti", %{"id" => id}, socket) do
    viewer = socket.assigns.viewer

    with %{} = viewer <- viewer,
         %{} = sasaran <- Accounts.get_user(id) do
      if Social.following?(viewer, sasaran) do
        Social.unfollow(viewer, sasaran)
      else
        Social.follow(viewer, sasaran)
      end

      {:noreply, muat_diikuti(socket)}
    else
      _ -> {:noreply, put_flash(socket, :error, "Anda harus masuk untuk mengikuti kreator.")}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={nil}
      judul_halaman={"Diikuti #{@pemilik.display_name}"}
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <.link
          navigate={~p"/u/#{@pemilik.username}"}
          class="inline-flex items-center gap-1.5 text-sm text-ink-muted hover:text-ink"
        >
          <.icon name="arrow-left" class="size-4" /> Kembali ke profil
        </.link>

        <div class="flex items-center gap-3">
          <.avatar user={@pemilik} size="sm" />
          <div>
            <h1 class="text-base font-semibold text-ink">Diikuti {@pemilik.display_name}</h1>
            <p class="text-xs text-ink-muted">Mengikuti {@statistik.mengikuti} akun</p>
          </div>
        </div>

        <.tabs items={[
          {"Pengikut", "/u/" <> @pemilik.username <> "/followers", false},
          {"Mengikuti", "/u/" <> @pemilik.username <> "/following", true}
        ]} />

        <div :if={@daftar == []}>
          <.empty_state
            icon="users"
            title="Belum mengikuti siapa pun"
            description="Akun yang diikuti akan muncul di sini."
          />
        </div>

        <ul
          :if={@daftar != []}
          class="divide-y divide-line overflow-hidden rounded-[var(--radius-card)] border border-line bg-surface"
          role="list"
        >
          <li :for={pengguna <- @daftar} class="flex items-center gap-3 p-3.5">
            <.avatar user={pengguna} size="sm" />
            <div class="min-w-0 flex-1">
              <.link
                navigate={~p"/u/#{pengguna.username}"}
                class="block truncate text-sm font-semibold text-ink hover:text-accent"
              >
                {pengguna.display_name}
              </.link>
              <p class="truncate text-xs text-ink-muted">@{pengguna.username}</p>
            </div>

            <button
              :if={Map.get(@relasi, pengguna.id) == :belum}
              type="button"
              phx-click="ikuti"
              phx-value-id={pengguna.id}
              class="rk-btn rk-btn-primary rk-btn-sm"
            >
              Ikuti
            </button>
            <button
              :if={Map.get(@relasi, pengguna.id) == :mengikuti}
              type="button"
              phx-click="ikuti"
              phx-value-id={pengguna.id}
              class="rk-btn rk-btn-secondary rk-btn-sm"
            >
              Mengikuti
            </button>
          </li>
        </ul>
      </div>
    </Layouts.app>
    """
  end
end
