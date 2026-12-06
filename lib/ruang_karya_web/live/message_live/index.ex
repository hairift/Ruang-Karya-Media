defmodule RuangKaryaWeb.MessageLive.Index do
  @moduledoc """
  Daftar percakapan pengguna.

  Menampilkan pesan terakhir dan jumlah pesan belum dibaca per percakapan.
  Percakapan langsung dibuat saat pertama kali dibuka; percakapan grup dibuat
  dengan memilih beberapa anggota sekaligus.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.{Accounts, Messaging}

  @impl true
  def mount(_params, _session, socket) do
    socket = assign(socket, :page_title, "Pesan")

    user = socket.assigns.current_scope.user

    {:ok,
     socket
     |> assign(:percakapan, Messaging.list_conversations(user))
     |> assign(:dialog, nil)
     |> assign(:kueri, "")
     |> assign(:kandidat, Accounts.list_users(status: "active", page_size: 8))
     |> assign(:grup_form, to_form(%{"judul" => ""}, as: "group"))
     |> assign(:pilihan, [])}
  end

  @impl true
  def handle_event("buka_dialog", %{"dialog" => dialog}, socket) do
    {:noreply, assign(socket, dialog: dialog)}
  end

  def handle_event("tutup_dialog", _params, socket) do
    {:noreply, assign(socket, dialog: nil)}
  end

  def handle_event("cari_pengguna", %{"q" => q}, socket) do
    kandidat =
      if String.trim(q) == "" do
        Accounts.list_users(status: "active", page_size: 8)
      else
        Accounts.list_users(query: q, status: "active", page_size: 8)
      end

    {:noreply, assign(socket, kueri: q, kandidat: kandidat)}
  end

  def handle_event("mulai_langsung", %{"id" => id}, socket) do
    user = socket.assigns.current_scope.user

    with %{} = lawan <- Accounts.get_user(id),
         {:ok, percakapan} <- Messaging.find_or_create_direct(user, lawan) do
      {:noreply, push_navigate(socket, to: ~p"/messages/#{percakapan.id}")}
    else
      _ -> {:noreply, put_flash(socket, :error, "Percakapan tidak dapat dibuka.")}
    end
  end

  def handle_event("pilih_anggota", %{"id" => id}, socket) do
    id = to_integer(id)

    pilihan =
      if id in socket.assigns.pilihan do
        List.delete(socket.assigns.pilihan, id)
      else
        [id | socket.assigns.pilihan]
      end

    {:noreply, assign(socket, :pilihan, pilihan)}
  end

  def handle_event("buat_grup", %{"group" => %{"judul" => judul}}, socket) do
    user = socket.assigns.current_scope.user

    cond do
      String.trim(judul) == "" ->
        {:noreply, put_flash(socket, :error, "Judul grup wajib diisi.")}

      socket.assigns.pilihan == [] ->
        {:noreply, put_flash(socket, :error, "Pilih minimal satu anggota grup.")}

      true ->
        case Messaging.create_group(user, judul, socket.assigns.pilihan) do
          {:ok, percakapan} ->
            {:noreply, push_navigate(socket, to: ~p"/messages/#{percakapan.id}")}

          {:error, _} ->
            {:noreply, put_flash(socket, :error, "Grup tidak dapat dibuat.")}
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
      halaman_aktif={:pesan}
      judul_halaman="Pesan"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <div class="flex flex-wrap items-center justify-between gap-3">
          <div>
            <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">Pesan</h1>
            
            <p class="mt-1 text-sm text-ink-muted">
              Percakapan langsung dan grup bersama kreator lain.
            </p>
          </div>
          
          <div class="flex gap-2">
            <button
              type="button"
              phx-click="buka_dialog"
              phx-value-dialog="langsung"
              class="rk-btn rk-btn-primary rk-btn-sm"
            >
              <.icon name="message-square-plus" class="size-4" /> Percakapan baru
            </button>
            
            <button
              type="button"
              phx-click="buka_dialog"
              phx-value-dialog="grup"
              class="rk-btn rk-btn-secondary rk-btn-sm"
            >
              <.icon name="users" class="size-4" /> Grup
            </button>
          </div>
        </div>
        
        <div :if={@percakapan == []}>
          <.empty_state
            icon="mail"
            title="Belum ada percakapan"
            description="Mulai percakapan dengan kreator yang karyanya Anda ikuti, atau buat grup kecil untuk proyek bersama."
          >
            <:action>
              <button
                type="button"
                phx-click="buka_dialog"
                phx-value-dialog="langsung"
                class="rk-btn rk-btn-primary rk-btn-sm"
              >
                Mulai percakapan
              </button>
            </:action>
          </.empty_state>
        </div>
        
        <ul
          :if={@percakapan != []}
          class="divide-y divide-line overflow-hidden rounded-[var(--radius-card)] border border-line bg-surface"
          role="list"
        >
          <li :for={item <- @percakapan}>
            <.link
              navigate={~p"/messages/#{item.conversation.id}"}
              class="flex items-center gap-3 p-3.5 hover:bg-surface-2"
            >
              <%= if item.conversation.is_group do %>
                <span class="flex size-11 shrink-0 items-center justify-center rounded-full bg-accent-soft text-accent">
                  <.icon name="users" class="size-5" />
                </span>
              <% else %>
                <.avatar :if={item.lawan} user={item.lawan.user} size="md" />
              <% end %>
              
              <div class="min-w-0 flex-1">
                <div class="flex items-baseline justify-between gap-2">
                  <p class="truncate text-sm font-semibold text-ink">
                    {judul_percakapan(item, @current_scope.user)}
                  </p>
                  
                  <.waktu
                    :if={item.pesan_terakhir}
                    at={item.pesan_terakhir.inserted_at}
                    class="shrink-0 text-xs text-ink-muted"
                  />
                </div>
                
                <p class="mt-0.5 truncate text-xs text-ink-muted">
                  {ringkas_pesan(item.pesan_terakhir)}
                </p>
              </div>
              
              <span
                :if={item.belum_dibaca > 0}
                class="flex size-5 shrink-0 items-center justify-center rounded-full bg-[var(--rk-danger)] text-[0.625rem] font-bold text-white"
              >
                {min(item.belum_dibaca, 99)}
              </span>
            </.link>
          </li>
        </ul>
      </div>
       <%!-- Dialog percakapan langsung --%>
      <.modal
        :if={@dialog == "langsung"}
        id="dialog-langsung"
        title="Percakapan baru"
        description="Cari pengguna yang ingin Anda ajak bicara."
        show
        on_cancel={JS.push("tutup_dialog")}
      >
        <form id="form-cari-pengguna" phx-change="cari_pengguna" class="mb-3">
          <label for="cari-pengguna" class="rk-sr-only">Cari pengguna</label>
          <input
            id="cari-pengguna"
            type="search"
            name="q"
            value={@kueri}
            class="rk-input"
            placeholder="Cari nama atau username"
            autocomplete="off"
            phx-debounce="300"
          />
        </form>
        
        <ul class="max-h-72 space-y-1 overflow-y-auto rk-scroll-thin" role="list">
          <li :for={pengguna <- @kandidat}>
            <button
              type="button"
              phx-click="mulai_langsung"
              phx-value-id={pengguna.id}
              class="flex w-full items-center gap-2.5 rounded-[var(--radius-field)] px-2 py-2 text-left hover:bg-surface-2"
            >
              <.avatar user={pengguna} size="sm" />
              <span class="min-w-0 flex-1">
                <span class="block truncate text-sm font-medium text-ink">{pengguna.display_name}</span>
                <span class="block truncate text-xs text-ink-muted">@{pengguna.username}</span>
              </span>
               <.icon name="chevron-right" class="size-4 text-ink-muted" />
            </button>
          </li>
        </ul>
      </.modal>
       <%!-- Dialog grup --%>
      <.modal
        :if={@dialog == "grup"}
        id="dialog-grup"
        title="Buat grup"
        description="Pilih anggota, lalu beri nama grup."
        show
        on_cancel={JS.push("tutup_dialog")}
      >
        <form id="form-buat-grup" phx-submit="buat_grup" class="space-y-3">
          <div>
            <label for="judul-grup" class="rk-label">Nama grup</label>
            <input
              id="judul-grup"
              type="text"
              name="group[judul]"
              class="rk-input"
              maxlength="80"
              placeholder="Tim Papan Kualitas Udara"
              required
            />
          </div>
          
          <fieldset>
            <legend class="rk-label">Anggota ({length(@pilihan)} dipilih)</legend>
            
            <ul class="max-h-56 space-y-1 overflow-y-auto rk-scroll-thin" role="list">
              <li :for={pengguna <- @kandidat}>
                <label class="flex cursor-pointer items-center gap-2.5 rounded-[var(--radius-field)] px-2 py-1.5 hover:bg-surface-2">
                  <input
                    type="checkbox"
                    class="size-4 rounded border-line-strong accent-[var(--rk-accent)]"
                    checked={pengguna.id in @pilihan}
                    phx-click="pilih_anggota"
                    phx-value-id={pengguna.id}
                  /> <.avatar user={pengguna} size="xs" />
                  <span class="min-w-0 flex-1 truncate text-sm text-ink">{pengguna.display_name}</span>
                </label>
              </li>
            </ul>
          </fieldset>
          
          <div class="flex justify-end gap-2">
            <button type="button" phx-click="tutup_dialog" class="rk-btn rk-btn-ghost rk-btn-sm">Batal</button>
            <button type="submit" class="rk-btn rk-btn-primary rk-btn-sm">Buat grup</button>
          </div>
        </form>
      </.modal>
    </Layouts.app>
    """
  end

  defp judul_percakapan(%{conversation: %{is_group: true, title: judul}}, _user),
    do: judul || "Grup tanpa nama"

  defp judul_percakapan(%{lawan: %{user: user}}, _user), do: user.display_name

  defp judul_percakapan(_item, _user), do: "Percakapan"

  defp ringkas_pesan(nil), do: "Belum ada pesan"

  defp ringkas_pesan(%{deleted_at: waktu}) when not is_nil(waktu), do: "Pesan dihapus"

  defp ringkas_pesan(%{body: body}) when is_binary(body) and body != "" do
    RuangKarya.Text.ringkas(body, 70)
  end

  defp ringkas_pesan(%{attachments: [_ | _]}), do: "Lampiran"
  defp ringkas_pesan(_), do: "Pesan"
end
