defmodule RuangKaryaWeb.ProfileLive.Followers do
  @moduledoc """
  Daftar pengikut seorang kreator.

  Menampilkan pengikut yang juga diikuti pengunjung lebih dahulu agar relasi
  yang sudah ada mudah dikenali. Setiap baris menyediakan tombol ikuti atau
  berhenti mengikuti yang divalidasi di server.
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
         |> muat_pengikut()}
    end
  end

  defp muat_pengikut(socket) do
    daftar =
      socket.assigns.pemilik.id
      |> Social.list_followers(page_size: 50)
      |> Enum.map(& &1.follower)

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

      {:noreply, muat_pengikut(socket)}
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
      judul_halaman={"Pengikut #{@pemilik.display_name}"}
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
            <h1 class="text-base font-semibold text-ink">Pengikut {@pemilik.display_name}</h1>
            <p class="text-xs text-ink-muted">{@statistik.pengikut} orang mengikuti</p>
          </div>
        </div>

        <.tabs items={[
          {"Pengikut", "/u/" <> @pemilik.username <> "/followers", true},
          {"Mengikuti", "/u/" <> @pemilik.username <> "/following", false}
        ]} />

        <div :if={@daftar == []}>
          <.empty_state
            icon="users"
            title="Belum ada pengikut"
            description="Pengikut akan muncul di sini ketika orang mulai mengikuti akun ini."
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
