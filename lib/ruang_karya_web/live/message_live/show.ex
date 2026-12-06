defmodule RuangKaryaWeb.MessageLive.Show do
  @moduledoc """
  Ruang percakapan.

  Pesan baru, penghapusan, dan perubahan reaksi diterima melalui PubSub pada
  topik percakapan sehingga semua anggota melihat perubahan tanpa memuat ulang.
  Indikator "sedang mengetik" disiarkan dengan jeda agar tidak membanjiri
  jaringan.

  Keanggotaan diperiksa saat mount melalui `Messaging.get_conversation/2`.
  Pengguna yang bukan anggota diarahkan kembali tanpa diberi tahu apakah
  percakapan tersebut benar-benar ada.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.{Media, Messaging}
  alias RuangKarya.Messaging.{Conversation, MessageAttachment}

  @emoji ~w(👍 ❤️ 😄 🎉 👏)

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    user = socket.assigns.current_scope.user

    case Messaging.get_conversation(id, user) do
      nil ->
        {:ok,
         socket
         |> put_flash(:error, "Percakapan tidak ditemukan atau Anda bukan anggotanya.")
         |> push_navigate(to: ~p"/messages")}

      percakapan ->
        if connected?(socket) do
          Messaging.subscribe(percakapan.id)
          RuangKaryaWeb.Presence.lacak(user)
        end

        Messaging.mark_read(user, percakapan)

        {:ok,
         socket
         |> assign(:percakapan, percakapan)
         |> assign(:user, user)
         |> assign(:pesan, Messaging.list_messages(percakapan.id, limit: 40))
         |> assign(:pesan_form, to_form(%{"body" => ""}, as: "message"))
         |> assign(:balasan, nil)
         |> assign(:emoji, @emoji)
         |> assign(:mengetik, [])
         |> allow_upload(:lampiran,
           accept: Media.ekstensi_lampiran(),
           max_entries: 4,
           max_file_size: Media.ukuran_lampiran(),
           auto_upload: true
         )}
    end
  end

  @impl true
  def handle_info({:pesan_baru, pesan}, socket) do
    user = socket.assigns.user

    if pesan.user_id != user.id do
      Messaging.mark_read(user, socket.assigns.percakapan)
    end

    {:noreply,
     socket
     |> update(:pesan, fn daftar ->
       if Enum.any?(daftar, &(&1.id == pesan.id)), do: daftar, else: daftar ++ [pesan]
     end)
     |> assign(:jumlah_pesan, Messaging.total_unread(user))}
  end

  def handle_info({:pesan_dihapus, id}, socket) do
    {:noreply,
     update(socket, :pesan, fn daftar ->
       Enum.map(daftar, fn pesan ->
         if pesan.id == id,
           do: %{pesan | body: nil, deleted_at: DateTime.utc_now(:second)},
           else: pesan
       end)
     end)}
  end

  def handle_info({:reaksi_berubah, id, reaksi}, socket) do
    {:noreply,
     update(socket, :pesan, fn daftar ->
       Enum.map(daftar, fn pesan ->
         if pesan.id == id, do: %{pesan | reactions: reaksi}, else: pesan
       end)
     end)}
  end

  def handle_info({:mengetik, user_id, nama}, socket) do
    if user_id != socket.assigns.user.id do
      Process.send_after(self(), {:berhenti_mengetik, user_id}, 3_000)

      {:noreply,
       update(socket, :mengetik, fn daftar ->
         if user_id in daftar, do: daftar, else: daftar ++ [{user_id, nama}]
       end)}
    else
      {:noreply, socket}
    end
  end

  def handle_info({:berhenti_mengetik, user_id}, socket) do
    {:noreply,
     update(socket, :mengetik, fn daftar ->
       Enum.reject(daftar, fn {id, _} -> id == user_id end)
     end)}
  end

  def handle_info(_pesan, socket), do: {:noreply, socket}

  @impl true
  def handle_event("mengetik", _params, socket) do
    Messaging.broadcast_typing(socket.assigns.percakapan.id, socket.assigns.user)
    {:noreply, socket}
  end

  def handle_event("kirim", %{"message" => params}, socket) do
    attrs =
      if socket.assigns.balasan do
        Map.put(params, "reply_to_id", socket.assigns.balasan)
      else
        params
      end

    lampiran = konsumsi_lampiran(socket)

    case Messaging.send_message(socket.assigns.user, socket.assigns.percakapan, attrs, lampiran) do
      {:ok, _pesan} ->
        {:noreply,
         socket
         |> assign(:pesan_form, to_form(%{"body" => ""}, as: "message"))
         |> assign(:balasan, nil)}

      {:error, :pesan_kosong} ->
        {:noreply,
         put_flash(socket, :error, "Tulis sesuatu atau lampirkan berkas terlebih dahulu.")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Pesan tidak dapat dikirim.")}
    end
  end

  def handle_event("batal_lampiran", %{"ref" => ref}, socket) do
    {:noreply, cancel_upload(socket, :lampiran, ref)}
  end

  def handle_event("balas", %{"id" => id}, socket) do
    {:noreply, assign(socket, :balasan, to_integer(id))}
  end

  def handle_event("batal_balas", _params, socket) do
    {:noreply, assign(socket, :balasan, nil)}
  end

  def handle_event("hapus", %{"id" => id}, socket) do
    with pesan when not is_nil(pesan) <-
           Enum.find(socket.assigns.pesan, &(&1.id == to_integer(id))),
         {:ok, _} <- Messaging.delete_message(socket.assigns.user, pesan) do
      {:noreply, socket}
    else
      _ -> {:noreply, put_flash(socket, :error, "Pesan tidak dapat dihapus.")}
    end
  end

  def handle_event("reaksi", %{"id" => id, "emoji" => emoji}, socket) do
    pesan = Enum.find(socket.assigns.pesan, &(&1.id == to_integer(id)))
    user = socket.assigns.user

    if pesan do
      sudah? = Enum.any?(pesan.reactions, &(&1.emoji == emoji and &1.user_id == user.id))

      if sudah? do
        Messaging.remove_reaction(user, pesan, emoji)
      else
        Messaging.add_reaction(user, pesan, emoji)
      end
    end

    {:noreply, socket}
  end

  def handle_event("ganti_nama_grup", %{"judul" => judul}, socket) do
    case Messaging.rename_group(socket.assigns.percakapan, judul) do
      {:ok, percakapan} ->
        {:noreply,
         socket
         |> assign(:percakapan, %{socket.assigns.percakapan | title: percakapan.title})
         |> put_flash(:info, "Nama grup diperbarui.")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Hanya grup yang dapat diganti namanya.")}
    end
  end

  def handle_event("keluar_grup", _params, socket) do
    case Messaging.remove_group_member(socket.assigns.percakapan, socket.assigns.user.id) do
      {:ok, _} ->
        {:noreply,
         socket
         |> put_flash(:info, "Anda keluar dari grup.")
         |> push_navigate(to: ~p"/messages")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Anda tidak dapat keluar dari percakapan ini.")}
    end
  end

  defp to_integer(nilai) when is_integer(nilai), do: nilai
  defp to_integer(nilai) when is_binary(nilai), do: String.to_integer(nilai)

  ## Tampilan

  @impl true
  def render(assigns) do
    assigns = assign(assigns, :lawan, lawan(assigns.percakapan, assigns.user))

    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={:pesan}
      judul_halaman={"Percakapan " <> judul(@percakapan, @lawan)}
      lebar="lebar"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="flex h-[calc(100dvh-9rem)] flex-col overflow-hidden rounded-[var(--radius-card)] border border-line bg-surface lg:h-[calc(100dvh-6rem)]">
        <%!-- Kepala percakapan --%>
        <header class="flex items-center gap-3 border-b border-line px-4 py-3">
          <.link
            navigate={~p"/messages"}
            class="rk-btn rk-btn-ghost rk-btn-icon"
            aria-label="Kembali ke daftar pesan"
          >
            <.icon name="arrow-left" class="size-4" />
          </.link>

          <%= if @percakapan.is_group do %>
            <span class="flex size-9 items-center justify-center rounded-full bg-accent-soft text-accent">
              <.icon name="users" class="size-4" />
            </span>
          <% else %>
            <.avatar :if={@lawan} user={@lawan.user} size="sm" />
          <% end %>

          <div class="min-w-0 flex-1">
            <h1 class="truncate text-sm font-semibold text-ink">{judul(@percakapan, @lawan)}</h1>

            <p :if={@mengetik != []} class="truncate text-xs text-accent">
              {Enum.map_join(@mengetik, ", ", fn {_id, nama} -> nama end)} sedang mengetik...
            </p>

            <p :if={@mengetik == []} class="truncate text-xs text-ink-muted">
              {subjudul(@percakapan, @lawan)}
            </p>
          </div>

          <div :if={@percakapan.is_group} class="relative">
            <details class="group">
              <summary
                class="rk-btn rk-btn-ghost rk-btn-icon list-none cursor-pointer"
                aria-label="Pengaturan grup"
              >
                <.icon name="more-horizontal" class="size-4" />
              </summary>

              <div class="absolute right-0 z-20 mt-1 w-56 rounded-[var(--radius-field)] border border-line bg-surface p-1 shadow-[var(--rk-shadow-md)]">
                <form phx-submit="ganti_nama_grup" class="flex gap-1 p-1">
                  <label for="judul-grup-baru" class="rk-sr-only">Nama grup baru</label>
                  <input
                    id="judul-grup-baru"
                    type="text"
                    name="judul"
                    class="rk-input py-1 text-xs"
                    value={@percakapan.title}
                    maxlength="80"
                  />
                  <button type="submit" class="rk-btn rk-btn-secondary rk-btn-sm shrink-0">Simpan</button>
                </form>

                <button
                  type="button"
                  phx-click="keluar_grup"
                  data-confirm="Keluar dari grup ini?"
                  class="rk-nav-link w-full text-left text-sm text-[var(--rk-danger)]"
                >
                  <.icon name="log-out" class="size-4" /> Keluar dari grup
                </button>
              </div>
            </details>
          </div>
        </header>
        <%!-- Daftar pesan --%>
        <div
          id="daftar-pesan"
          phx-hook="GulirKeBawah"
          class="flex-1 space-y-2 overflow-y-auto px-4 py-4 rk-scroll-thin"
        >
          <p :if={@pesan == []} class="py-10 text-center text-sm text-ink-muted">
            Belum ada pesan. Mulai percakapan dengan menyapa.
          </p>

          <div
            :for={pesan <- @pesan}
            class={[
              "flex gap-2",
              if(pesan.user_id == @user.id, do: "flex-row-reverse", else: "flex-row")
            ]}
          >
            <.avatar user={pesan.user} size="xs" class="mt-1" />
            <div class={[
              "max-w-[78%] min-w-0",
              if(pesan.user_id == @user.id, do: "items-end text-right", else: "")
            ]}>
              <p class="mb-0.5 text-[0.6875rem] text-ink-muted">
                {pesan.user.display_name} · <.waktu at={pesan.inserted_at} />
              </p>

              <div
                :if={pesan.reply_to}
                class="mb-1 rounded-[var(--radius-field)] border-l-2 border-accent bg-surface-2 px-2.5 py-1.5 text-left text-xs text-ink-muted"
              >
                <span class="font-medium text-ink">{pesan.reply_to.user.display_name}</span>
                <span class="block truncate">{RuangKarya.Text.ringkas(pesan.reply_to.body, 60)}</span>
              </div>

              <div class={[
                "inline-block rounded-[var(--radius-card)] px-3 py-2 text-left text-sm leading-relaxed",
                if(pesan.user_id == @user.id,
                  do: "bg-accent text-[var(--rk-accent-ink)]",
                  else: "bg-surface-2 text-ink"
                )
              ]}>
                <p :if={pesan.deleted_at} class="italic opacity-70">Pesan ini telah dihapus</p>

                <p :if={pesan.body && !pesan.deleted_at} class="whitespace-pre-line">{pesan.body}</p>

                <div :if={pesan.attachments != []} class="mt-2 space-y-1.5">
                  <figure :for={
                    lampiran <-
                      Enum.filter(pesan.attachments, &MessageAttachment.gambar?/1)
                  }>
                    <a
                      href={RuangKarya.Storage.url(lampiran.path)}
                      target="_blank"
                      rel="noopener"
                      class="block"
                    >
                      <img
                        src={RuangKarya.Storage.url(lampiran.thumb_path || lampiran.path)}
                        alt={lampiran.original_name || "Lampiran gambar pada pesan"}
                        class="max-h-56 rounded-[var(--radius-field)] object-cover"
                        loading="lazy"
                      />
                    </a>
                  </figure>

                  <a
                    :for={
                      lampiran <-
                        Enum.reject(pesan.attachments, &MessageAttachment.gambar?/1)
                    }
                    href={RuangKarya.Storage.url(lampiran.path)}
                    download={lampiran.original_name || "berkas"}
                    class="flex items-center gap-2 rounded-[var(--radius-field)] border border-line bg-surface px-2.5 py-1.5 text-xs text-ink"
                  >
                    <.icon name="file-text" class="size-4 shrink-0 text-ink-muted" />
                    <span class="min-w-0 flex-1 truncate">
                      {lampiran.original_name || "Berkas"}
                    </span>

                    <span class="shrink-0 text-ink-muted">
                      {MessageAttachment.ukuran_terbaca(lampiran)}
                    </span>
                    <.icon name="download" class="size-3.5 shrink-0 text-ink-muted" />
                  </a>
                </div>
              </div>
              <%!-- Reaksi --%>
              <div :if={pesan.reactions != []} class="mt-1 flex flex-wrap gap-1">
                <span
                  :for={{emoji, jumlah} <- kelompok_reaksi(pesan.reactions)}
                  class="rounded-full border border-line bg-surface px-1.5 py-0.5 text-[0.6875rem] text-ink-soft"
                >
                  {emoji} {jumlah}
                </span>
              </div>

              <div
                :if={!pesan.deleted_at}
                class="mt-1 flex flex-wrap items-center gap-2 text-[0.6875rem] text-ink-muted"
              >
                <button type="button" phx-click="balas" phx-value-id={pesan.id} class="hover:text-ink">
                  Balas
                </button>

                <button
                  :for={emoji <- @emoji}
                  type="button"
                  phx-click="reaksi"
                  phx-value-id={pesan.id}
                  phx-value-emoji={emoji}
                  data-bunyi="reaksi"
                  class="text-sm transition-transform hover:scale-125"
                  aria-label={"Beri reaksi " <> emoji}
                >
                  {emoji}
                </button>

                <button
                  :if={pesan.user_id == @user.id}
                  type="button"
                  phx-click="hapus"
                  phx-value-id={pesan.id}
                  data-confirm="Hapus pesan ini?"
                  class="hover:text-[var(--rk-danger)]"
                >
                  Hapus
                </button>
              </div>
            </div>
          </div>
        </div>
        <%!-- Kolom tulis --%>
        <footer class="border-t border-line px-3 py-3">
          <div
            :if={@balasan}
            class="mb-2 flex items-center gap-2 rounded-[var(--radius-field)] bg-surface-2 px-3 py-1.5 text-xs text-ink-muted"
          >
            <.icon name="reply" class="size-3.5" /> Membalas pesan
            <button
              type="button"
              phx-click="batal_balas"
              class="ml-auto font-medium text-accent hover:underline"
            >
              batalkan
            </button>
          </div>

          <.form
            for={@pesan_form}
            id="pesan_form"
            phx-change="mengetik"
            phx-submit="kirim"
            class="space-y-2"
          >
            <%!-- Berkas yang menunggu dikirim --%>
            <ul
              :if={@uploads.lampiran.entries != []}
              class="flex flex-wrap gap-2"
              role="list"
              aria-label="Berkas yang akan dilampirkan"
            >
              <li
                :for={entri <- @uploads.lampiran.entries}
                class="flex items-center gap-2 rounded-[var(--radius-field)] border border-line bg-surface px-2 py-1 text-xs"
              >
                <.icon name="paperclip" class="size-3.5 shrink-0 text-ink-muted" />
                <span class="max-w-40 truncate">{entri.client_name}</span>
                <span :if={entri.progress < 100} class="text-ink-muted">{entri.progress}%</span>
                <button
                  type="button"
                  phx-click="batal_lampiran"
                  phx-value-ref={entri.ref}
                  class="text-ink-muted hover:text-[var(--rk-danger)]"
                  aria-label={"Batalkan lampiran " <> entri.client_name}
                >
                  <.icon name="x" class="size-3.5" />
                </button>
              </li>
            </ul>

            <p :for={galat <- upload_errors(@uploads.lampiran)} class="rk-error" role="alert">
              <.icon name="circle-alert" class="mt-0.5 size-3.5 shrink-0" />
              <span>{pesan_lampiran(galat)}</span>
            </p>

            <div class="flex items-end gap-2">
              <label
                for={@uploads.lampiran.ref}
                class="rk-btn rk-btn-ghost rk-btn-icon cursor-pointer"
                title="Lampirkan gambar atau dokumen"
              >
                <.icon name="paperclip" class="size-4" />
                <span class="rk-sr-only">Lampirkan gambar atau dokumen</span>
              </label>
              <.live_file_input upload={@uploads.lampiran} class="sr-only" />
              <div class="flex-1">
                <label for="pesan-body" class="rk-sr-only">Tulis pesan</label> <textarea
                  id="pesan-body"
                  name="message[body]"
                  rows="1"
                  maxlength="4000"
                  class="rk-textarea resize-none py-2"
                  placeholder="Tulis pesan..."
                  phx-debounce="800"
                  autocomplete="off"
                >{@pesan_form[:body].value}</textarea>
              </div>

              <button
                type="submit"
                data-bunyi="kirim"
                class="rk-btn rk-btn-primary rk-btn-icon"
                aria-label="Kirim pesan"
              >
                <.icon name="send" class="size-4" />
              </button>
            </div>
          </.form>
        </footer>
      </div>
    </Layouts.app>
    """
  end

  # Mengubah unggahan yang sudah selesai menjadi data lampiran siap simpan.
  # Entri yang gagal diproses dikembalikan sebagai `:postpone` sehingga tidak
  # menggagalkan pesan yang teksnya sudah valid.
  defp konsumsi_lampiran(socket) do
    # Hanya berkas yang benar-benar selesai diunggah yang dapat diproses.
    # Berkas yang masih berjalan dibatalkan agar pengiriman tidak gagal.
    socket =
      Enum.reduce(socket.assigns.uploads.lampiran.entries, socket, fn entri, akumulasi ->
        if entri.done?, do: akumulasi, else: cancel_upload(akumulasi, :lampiran, entri.ref)
      end)

    consume_uploaded_entries(socket, :lampiran, fn %{path: path}, entry ->
      unggahan = %Plug.Upload{
        path: path,
        filename: entry.client_name,
        content_type: entry.client_type
      }

      case Media.proses_lampiran(unggahan) do
        {:ok, media} ->
          {:ok,
           %{
             path: media.path,
             thumb_path: media.thumb_path,
             content_type: media.content_type,
             byte_size: media.byte_size,
             original_name: media.original_name
           }}

        {:error, _} ->
          {:postpone, :gagal}
      end
    end)
  end

  defp lawan(%Conversation{is_group: true}, _user), do: nil

  defp lawan(%Conversation{members: members}, user) do
    Enum.find(members, fn anggota -> anggota.user_id != user.id end)
  end

  defp judul(%Conversation{is_group: true, title: judul}, _lawan), do: judul || "Grup tanpa nama"
  defp judul(_percakapan, %{user: user}), do: user.display_name
  defp judul(_percakapan, _lawan), do: "Percakapan"

  defp kelompok_reaksi(reaksi) do
    reaksi
    |> Enum.group_by(& &1.emoji)
    |> Enum.map(fn {emoji, daftar} -> {emoji, length(daftar)} end)
    |> Enum.sort_by(fn {_emoji, jumlah} -> -jumlah end)
  end

  defp subjudul(%Conversation{is_group: true, members: members}, _lawan),
    do: "#{length(members)} anggota"

  defp subjudul(_percakapan, %{user: user}), do: "@" <> user.username
  defp subjudul(_percakapan, _lawan), do: "Percakapan"

  defp pesan_lampiran(:too_large), do: "berkas melebihi 10 MB"
  defp pesan_lampiran(:not_accepted), do: "jenis berkas tidak didukung"
  defp pesan_lampiran(:too_many_files), do: "maksimal empat berkas per pesan"
  defp pesan_lampiran(_), do: "berkas tidak dapat dilampirkan"
end
