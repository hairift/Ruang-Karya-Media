defmodule RuangKaryaWeb.NotificationLive.Index do
  @moduledoc """
  Daftar notifikasi pengguna.

  Notifikasi baru masuk melalui PubSub sehingga daftar bertambah tanpa memuat
  ulang halaman. Setiap notifikasi menyimpan jenis, pelaku, dan sasaran, dan
  tautan tujuan diturunkan dari keduanya agar pengguna langsung sampai ke
  konteks yang dimaksud.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.Notifications
  alias RuangKarya.Notifications.Notification

  @ukuran 25

  @impl true
  def mount(_params, _session, socket) do
    socket = assign(socket, :page_title, "Notifikasi")

    user = socket.assigns.current_scope.user

    {:ok,
     socket
     |> assign(:notifikasi, Notifications.list(user, page_size: @ukuran))
     |> assign(:halaman, 1)
     |> assign(:ada_lagi, length(Notifications.list(user, page_size: @ukuran)) == @ukuran)}
  end

  @impl true
  def handle_info({:notifikasi_baru, %Notification{} = notifikasi}, socket) do
    {:noreply,
     socket
     |> update(:notifikasi, fn daftar ->
       [notifikasi | Enum.reject(daftar, &(&1.id == notifikasi.id))]
     end)
     |> assign(:jumlah_notifikasi, Notifications.unread_count(socket.assigns.current_scope.user))}
  end

  def handle_info(_pesan, socket), do: {:noreply, socket}

  @impl true
  def handle_event("tandai_dibaca", %{"id" => id}, socket) do
    user = socket.assigns.current_scope.user

    with notifikasi when not is_nil(notifikasi) <-
           Enum.find(socket.assigns.notifikasi, &(&1.id == to_integer(id))),
         {:ok, diperbarui} <- Notifications.mark_read(user, notifikasi) do
      {:noreply,
       socket
       |> update(:notifikasi, fn daftar ->
         Enum.map(daftar, fn item -> if item.id == diperbarui.id, do: diperbarui, else: item end)
       end)
       |> assign(:jumlah_notifikasi, Notifications.unread_count(user))}
    else
      _ -> {:noreply, socket}
    end
  end

  def handle_event("tandai_semua", _params, socket) do
    user = socket.assigns.current_scope.user
    Notifications.mark_all_read(user)

    {:noreply,
     socket
     |> assign(:notifikasi, Notifications.list(user, page_size: @ukuran))
     |> assign(:jumlah_notifikasi, 0)
     |> put_flash(:info, "Semua notifikasi ditandai sudah dibaca.")}
  end

  def handle_event("hapus", %{"id" => id}, socket) do
    user = socket.assigns.current_scope.user

    with notifikasi when not is_nil(notifikasi) <-
           Enum.find(socket.assigns.notifikasi, &(&1.id == to_integer(id))),
         {:ok, _} <- Notifications.delete(user, notifikasi) do
      {:noreply,
       socket
       |> update(:notifikasi, fn daftar -> Enum.reject(daftar, &(&1.id == notifikasi.id)) end)
       |> assign(:jumlah_notifikasi, Notifications.unread_count(user))}
    else
      _ -> {:noreply, put_flash(socket, :error, "Notifikasi tidak dapat dihapus.")}
    end
  end

  def handle_event("muat_lagi", _params, socket) do
    user = socket.assigns.current_scope.user
    halaman = socket.assigns.halaman + 1
    baru = Notifications.list(user, page: halaman, page_size: @ukuran)

    {:noreply,
     socket
     |> assign(:halaman, halaman)
     |> assign(:ada_lagi, length(baru) == @ukuran)
     |> update(:notifikasi, &(&1 ++ baru))}
  end

  defp to_integer(nilai) when is_integer(nilai), do: nilai
  defp to_integer(nilai) when is_binary(nilai), do: String.to_integer(nilai)

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={:notifikasi}
      judul_halaman="Notifikasi"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <div class="flex flex-wrap items-center justify-between gap-3">
          <div>
            <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">Notifikasi</h1>
            
            <p class="mt-1 text-sm text-ink-muted">
              {@jumlah_notifikasi} belum dibaca
            </p>
          </div>
          
          <div class="flex gap-2">
            <button
              :if={@jumlah_notifikasi > 0}
              type="button"
              phx-click="tandai_semua"
              class="rk-btn rk-btn-secondary rk-btn-sm"
            >
              Tandai semua dibaca
            </button>
            
            <.link navigate={~p"/settings?tab=notifikasi"} class="rk-btn rk-btn-ghost rk-btn-sm">
              Preferensi
            </.link>
          </div>
        </div>
        
        <div :if={@notifikasi == []}>
          <.empty_state
            icon="bell"
            title="Belum ada notifikasi"
            description="Ketika ada yang menyukai karya, mengomentari, atau mengikuti Anda, kabarnya muncul di sini."
          >
            <:action>
              <.link navigate={~p"/explore"} class="rk-btn rk-btn-secondary rk-btn-sm">
                Jelajahi karya
              </.link>
            </:action>
          </.empty_state>
        </div>
        
        <ul
          :if={@notifikasi != []}
          class="divide-y divide-line overflow-hidden rounded-[var(--radius-card)] border border-line bg-surface"
          role="list"
        >
          <li
            :for={notifikasi <- @notifikasi}
            class={["flex items-start gap-3 p-3.5", is_nil(notifikasi.read_at) && "bg-accent-soft/40"]}
          >
            <span class={[
              "mt-0.5 flex size-8 shrink-0 items-center justify-center rounded-full",
              if(is_nil(notifikasi.read_at),
                do: "bg-accent text-[var(--rk-accent-ink)]",
                else: "bg-surface-2 text-ink-muted"
              )
            ]}>
              <.icon name={Notification.ikon(notifikasi)} class="size-4" />
            </span>
            
            <div class="min-w-0 flex-1">
              <p class="text-sm leading-relaxed text-ink-soft">
                <.link
                  :if={notifikasi.actor}
                  navigate={~p"/u/#{notifikasi.actor.username}"}
                  class="font-semibold text-ink hover:text-accent"
                >
                  {notifikasi.actor.display_name}
                </.link>
                 <span class="ml-1">{Notification.judul(notifikasi)}</span>
              </p>
               <.waktu at={notifikasi.inserted_at} class="mt-0.5 block text-xs text-ink-muted" />
              <div class="mt-1.5 flex flex-wrap items-center gap-3 text-xs">
                <.link
                  navigate={tujuan(notifikasi)}
                  phx-click="tandai_dibaca"
                  phx-value-id={notifikasi.id}
                  class="font-medium text-accent hover:underline"
                >
                  Buka
                </.link>
                
                <button
                  :if={is_nil(notifikasi.read_at)}
                  type="button"
                  phx-click="tandai_dibaca"
                  phx-value-id={notifikasi.id}
                  class="text-ink-muted hover:text-ink"
                >
                  Tandai dibaca
                </button>
                
                <button
                  type="button"
                  phx-click="hapus"
                  phx-value-id={notifikasi.id}
                  class="text-ink-muted hover:text-[var(--rk-danger)]"
                >
                  Hapus
                </button>
              </div>
            </div>
            
            <span
              :if={is_nil(notifikasi.read_at)}
              class="mt-1.5 size-2 shrink-0 rounded-full bg-accent"
              aria-label="Belum dibaca"
            ></span>
          </li>
        </ul>
        
        <div :if={@ada_lagi} class="text-center">
          <button
            type="button"
            phx-click="muat_lagi"
            class="rk-btn rk-btn-secondary"
            phx-disable-with="Memuat..."
          >
            Muat lebih banyak
          </button>
        </div>
      </div>
    </Layouts.app>
    """
  end

  # Tautan tujuan diturunkan dari jenis dan sasaran notifikasi.
  defp tujuan(%Notification{type: "new_message", subject_id: id}) when is_integer(id),
    do: "/messages/#{id}"

  defp tujuan(%Notification{type: jenis, subject_type: "post", subject_id: id})
       when jenis in ["post_liked", "new_comment", "comment_reply", "mention"] and is_integer(id),
       do: "/posts/#{id}"

  defp tujuan(%Notification{type: jenis, subject_id: id})
       when jenis in ["collaboration_invitation", "collaboration_accepted"] and is_integer(id),
       do: "/collaborations/#{id}"

  defp tujuan(%Notification{type: "new_follower", actor: %{username: username}}),
    do: "/u/#{username}"

  defp tujuan(%Notification{subject_type: "project", subject_id: id}) when is_integer(id),
    do: "/projects/#{id}"

  defp tujuan(_), do: "/notifications"
end
