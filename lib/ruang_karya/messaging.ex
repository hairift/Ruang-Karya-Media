defmodule RuangKarya.Messaging do
  @moduledoc """
  Context untuk pesan langsung dan percakapan grup.

  Seluruh fungsi yang menerima `conversation_id` wajib memverifikasi
  keanggotaan pengguna sebelum mengembalikan data. Pesan disimpan di database
  terlebih dahulu, baru kemudian disiarkan melalui PubSub.
  """

  import Ecto.Query, warn: false

  alias RuangKarya.Repo
  alias RuangKarya.Accounts.User

  alias RuangKarya.Messaging.{
    Conversation,
    ConversationMember,
    Message,
    MessageAttachment,
    MessageReaction
  }

  @page_size 30

  @doc "Topik PubSub untuk sebuah percakapan."
  def topik(conversation_id), do: "percakapan:#{conversation_id}"

  @doc "Berlangganan event sebuah percakapan."
  def subscribe(conversation_id) do
    Phoenix.PubSub.subscribe(RuangKarya.PubSub, topik(conversation_id))
  end

  ## Percakapan

  @doc """
  Mencari percakapan langsung antara dua pengguna, atau membuatkannya.

  Percakapan lama dipakai kembali sehingga tidak terjadi duplikasi.
  """
  def find_or_create_direct(%User{} = pengguna, %User{} = lawan) do
    if pengguna.id == lawan.id do
      {:error, :diri_sendiri}
    else
      case cari_percakapan_langsung(pengguna.id, lawan.id) do
        nil ->
          Repo.transact(fn ->
            with {:ok, conversation} <-
                   %Conversation{is_group: false, created_by_id: pengguna.id}
                   |> Ecto.Changeset.change(%{})
                   |> Repo.insert(),
                 {:ok, _} <- tambah_anggota(conversation, pengguna.id),
                 {:ok, _} <- tambah_anggota(conversation, lawan.id) do
              {:ok, Repo.preload(conversation, members: [user: :profile])}
            end
          end)

        conversation ->
          {:ok, Repo.preload(conversation, members: [user: :profile])}
      end
    end
  end

  defp cari_percakapan_langsung(id_a, id_b) do
    Repo.one(
      from c in Conversation,
        join: m1 in ConversationMember,
        on: m1.conversation_id == c.id and m1.user_id == ^id_a,
        join: m2 in ConversationMember,
        on: m2.conversation_id == c.id and m2.user_id == ^id_b,
        where: c.is_group == false,
        limit: 1
    )
  end

  @doc """
  Membuat percakapan grup baru.

  Pengguna yang membuat otomatis menjadi anggota.
  """
  def create_group(%User{} = pembuat, judul, anggota_ids) do
    ids = [pembuat.id | Enum.reject(anggota_ids, &(&1 == pembuat.id))] |> Enum.uniq()

    if length(ids) < 2 do
      {:error, :anggota_kurang}
    else
      Repo.transact(fn ->
        with {:ok, conversation} <-
               %Conversation{is_group: true, created_by_id: pembuat.id}
               |> Conversation.changeset(%{is_group: true, title: judul})
               |> Repo.insert() do
          Enum.each(ids, fn id ->
            {:ok, _} = tambah_anggota(conversation, id)
          end)

          {:ok, Repo.preload(conversation, members: [user: :profile])}
        end
      end)
    end
  end

  defp tambah_anggota(conversation, user_id) do
    %ConversationMember{conversation_id: conversation.id, user_id: user_id}
    |> ConversationMember.changeset(%{})
    |> Repo.insert(on_conflict: :nothing)
  end

  @doc """
  Daftar percakapan pengguna beserta pesan terakhir dan jumlah pesan belum
  dibaca.

  Dua query tambahan dipakai untuk mengambil pesan terakhir dan penghitung
  belum dibaca dari seluruh percakapan sekaligus.
  """
  def list_conversations(%User{} = user) do
    percakapan =
      Repo.all(
        from c in Conversation,
          join: m in ConversationMember,
          on: m.conversation_id == c.id and m.user_id == ^user.id,
          order_by: [desc: c.last_message_at, desc: c.updated_at],
          preload: [[members: [user: :profile]]]
      )

    if percakapan == [] do
      []
    else
      ids = Enum.map(percakapan, & &1.id)
      terakhir = pesan_terakhir_per_percakapan(ids)
      belum_dibaca = jumlah_belum_dibaca(user.id, ids)

      Enum.map(percakapan, fn conversation ->
        %{
          conversation: conversation,
          pesan_terakhir: Map.get(terakhir, conversation.id),
          belum_dibaca: Map.get(belum_dibaca, conversation.id, 0),
          lawan: lawan_bicara(conversation, user.id)
        }
      end)
    end
  end

  defp pesan_terakhir_per_percakapan(ids) do
    sub =
      from m in Message,
        where: m.conversation_id in ^ids,
        group_by: m.conversation_id,
        select: %{conversation_id: m.conversation_id, max_id: max(m.id)}

    from(m in Message,
      join: s in subquery(sub),
      on: s.max_id == m.id,
      preload: [[user: :profile], :attachments, :reactions]
    )
    |> Repo.all()
    |> Map.new(&{&1.conversation_id, &1})
  end

  defp jumlah_belum_dibaca(user_id, ids) do
    from(m in Message,
      join: cm in ConversationMember,
      on: cm.conversation_id == m.conversation_id and cm.user_id == ^user_id,
      where:
        m.conversation_id in ^ids and m.user_id != ^user_id and
          (is_nil(cm.last_read_at) or m.inserted_at > cm.last_read_at),
      group_by: m.conversation_id,
      select: {m.conversation_id, count(m.id)}
    )
    |> Repo.all()
    |> Map.new()
  end

  defp lawan_bicara(%Conversation{is_group: true}, _user_id), do: nil

  defp lawan_bicara(%Conversation{members: members}, user_id) do
    Enum.find(members, fn member -> member.user_id != user_id end)
  end

  @doc """
  Mengambil percakapan bila pengguna adalah anggotanya.

  Mengembalikan `nil` bila percakapan tidak ada atau pengguna bukan anggota,
  sehingga tidak membocorkan keberadaan percakapan orang lain.
  """
  def get_conversation(id, %User{} = user) do
    Repo.one(
      from c in Conversation,
        join: m in ConversationMember,
        on: m.conversation_id == c.id and m.user_id == ^user.id,
        where: c.id == ^id,
        preload: [[members: [user: :profile]]]
    )
  end

  @doc "Memeriksa keanggotaan pengguna pada percakapan."
  def member?(conversation_id, %User{id: user_id}) do
    Repo.exists?(
      from m in ConversationMember,
        where: m.conversation_id == ^conversation_id and m.user_id == ^user_id
    )
  end

  def member?(_conversation_id, _user), do: false

  @doc "Jumlah total pesan belum dibaca pengguna."
  def total_unread(%User{id: user_id}) do
    from(m in Message,
      join: cm in ConversationMember,
      on: cm.conversation_id == m.conversation_id and cm.user_id == ^user_id,
      where:
        m.user_id != ^user_id and
          (is_nil(cm.last_read_at) or m.inserted_at > cm.last_read_at),
      select: count(m.id)
    )
    |> Repo.one()
    |> Kernel.||(0)
  end

  def total_unread(_), do: 0

  ## Pesan

  @doc """
  Daftar pesan sebuah percakapan, terbaru di akhir.

  Mendukung paginasi mundur melalui `:before_id`.
  """
  def list_messages(conversation_id, opts \\ []) do
    limit = Keyword.get(opts, :limit, @page_size)
    before_id = Keyword.get(opts, :before_id)

    query =
      from(m in Message,
        where: m.conversation_id == ^conversation_id,
        order_by: [desc: m.id],
        limit: ^limit,
        preload: [[user: :profile], :attachments, :reactions, [reply_to: [user: :profile]]]
      )

    query =
      if before_id, do: from(m in query, where: m.id < ^before_id), else: query

    query |> Repo.all() |> Enum.reverse()
  end

  @doc "Mengambil satu pesan dengan verifikasi keanggotaan."
  def get_message(id, %User{} = user) do
    Repo.one(
      from m in Message,
        join: cm in ConversationMember,
        on: cm.conversation_id == m.conversation_id and cm.user_id == ^user.id,
        where: m.id == ^id,
        preload: [[user: :profile], :attachments, :reactions]
    )
  end

  @doc """
  Mengirim pesan baru.

  Pesan harus memiliki teks atau lampiran. Setelah tersimpan, pesan disiarkan
  ke seluruh anggota percakapan dan notifikasi dibuat untuk penerima.
  """
  def send_message(%User{} = user, %Conversation{} = conversation, attrs, daftar_lampiran \\ []) do
    body = attrs |> Map.get("body", Map.get(attrs, :body)) |> normalisasi_body()

    if Message.berisi?(body, length(daftar_lampiran)) do
      if member?(conversation.id, user) do
        Repo.transact(fn ->
          with {:ok, message} <-
                 %Message{conversation_id: conversation.id, user_id: user.id}
                 |> Message.changeset(%{
                   body: body,
                   reply_to_id: Map.get(attrs, "reply_to_id") || Map.get(attrs, :reply_to_id)
                 })
                 |> Repo.insert(),
               {:ok, _lampiran} <- simpan_lampiran(message, daftar_lampiran) do
            sekarang = DateTime.utc_now(:second)

            conversation
            |> Ecto.Changeset.change(last_message_at: sekarang)
            |> Repo.update()

            # Pengirim dianggap sudah membaca pesannya sendiri.
            from(cm in ConversationMember,
              where: cm.conversation_id == ^conversation.id and cm.user_id == ^user.id
            )
            |> Repo.update_all(set: [last_read_at: sekarang])

            message =
              Repo.preload(
                message,
                [[user: :profile], :attachments, :reactions, [reply_to: [user: :profile]]],
                force: true
              )

            Phoenix.PubSub.broadcast(
              RuangKarya.PubSub,
              topik(conversation.id),
              {:pesan_baru, message}
            )

            beri_tahu_anggota_lain(conversation, user, message)
            {:ok, message}
          end
        end)
      else
        {:error, :tidak_diizinkan}
      end
    else
      {:error, :pesan_kosong}
    end
  end

  defp normalisasi_body(nil), do: nil

  defp normalisasi_body(body) when is_binary(body) do
    case String.trim(body) do
      "" -> nil
      teks -> teks
    end
  end

  defp simpan_lampiran(_message, []), do: {:ok, []}

  defp simpan_lampiran(message, daftar) do
    hasil =
      Enum.map(daftar, fn lampiran ->
        %MessageAttachment{message_id: message.id}
        |> MessageAttachment.changeset(lampiran)
        |> Repo.insert()
      end)

    case Enum.find(hasil, &match?({:error, _}, &1)) do
      nil -> {:ok, Enum.map(hasil, fn {:ok, row} -> row end)}
      error -> error
    end
  end

  defp beri_tahu_anggota_lain(conversation, pengirim, message) do
    anggota =
      Repo.all(
        from m in ConversationMember,
          where: m.conversation_id == ^conversation.id and m.user_id != ^pengirim.id,
          select: m.user_id
      )

    Enum.each(anggota, fn user_id ->
      RuangKarya.Notifications.notify(user_id, %{
        type: "new_message",
        actor_id: pengirim.id,
        subject_type: "conversation",
        subject_id: conversation.id,
        data: %{
          "pesan" => String.slice(message.body || "Lampiran", 0, 120),
          "percakapan_id" => conversation.id
        }
      })
    end)
  end

  @doc "Menghapus pesan milik pengguna (soft delete)."
  def delete_message(%User{} = user, %Message{} = message) do
    if message.user_id == user.id do
      with {:ok, message} <- message |> Message.hapus_changeset() |> Repo.update() do
        Phoenix.PubSub.broadcast(
          RuangKarya.PubSub,
          topik(message.conversation_id),
          {:pesan_dihapus, message.id}
        )

        {:ok, message}
      end
    else
      {:error, :tidak_diizinkan}
    end
  end

  @doc "Menandai percakapan sudah dibaca sampai pesan terakhir."
  def mark_read(%User{} = user, %Conversation{} = conversation) do
    from(cm in ConversationMember,
      where: cm.conversation_id == ^conversation.id and cm.user_id == ^user.id
    )
    |> Repo.update_all(set: [last_read_at: DateTime.utc_now(:second)])
  end

  ## Reaksi

  @doc "Menambahkan reaksi pada pesan."
  def add_reaction(%User{} = user, %Message{} = message, emoji) do
    if member?(message.conversation_id, user) do
      hasil =
        %MessageReaction{message_id: message.id, user_id: user.id}
        |> MessageReaction.changeset(%{emoji: emoji})
        |> Repo.insert(on_conflict: :nothing)

      with {:ok, _} <- hasil do
        siarkan_reaksi(message)
        {:ok, :ditambahkan}
      end
    else
      {:error, :tidak_diizinkan}
    end
  end

  @doc "Menghapus reaksi pengguna dari pesan."
  def remove_reaction(%User{} = user, %Message{} = message, emoji) do
    from(r in MessageReaction,
      where: r.message_id == ^message.id and r.user_id == ^user.id and r.emoji == ^emoji
    )
    |> Repo.delete_all()

    siarkan_reaksi(message)
    {:ok, :dihapus}
  end

  defp siarkan_reaksi(message) do
    reaksi =
      Repo.all(
        from r in MessageReaction,
          where: r.message_id == ^message.id,
          select: %{emoji: r.emoji, user_id: r.user_id}
      )

    Phoenix.PubSub.broadcast(
      RuangKarya.PubSub,
      topik(message.conversation_id),
      {:reaksi_berubah, message.id, reaksi}
    )
  end

  @doc "Menyiarkan indikator sedang mengetik."
  def broadcast_typing(conversation_id, %User{} = user) do
    Phoenix.PubSub.broadcast(
      RuangKarya.PubSub,
      topik(conversation_id),
      {:mengetik, user.id, User.nama_tampil(user)}
    )
  end

  @doc "Menambahkan anggota baru ke percakapan grup."
  def add_group_member(%Conversation{is_group: true} = conversation, %User{} = user) do
    tambah_anggota(conversation, user.id)
  end

  def add_group_member(_conversation, _user), do: {:error, :bukan_grup}

  @doc "Mengeluarkan anggota dari percakapan grup."
  def remove_group_member(%Conversation{is_group: true} = conversation, user_id) do
    case Repo.get_by(ConversationMember, conversation_id: conversation.id, user_id: user_id) do
      nil -> {:error, :not_found}
      member -> Repo.delete(member)
    end
  end

  def remove_group_member(_conversation, _user_id), do: {:error, :bukan_grup}

  @doc "Mengubah judul percakapan grup."
  def rename_group(%Conversation{is_group: true} = conversation, judul) do
    conversation |> Conversation.changeset(%{title: judul}) |> Repo.update()
  end

  def rename_group(_conversation, _judul), do: {:error, :bukan_grup}

  @doc "Daftar id anggota percakapan."
  def member_ids(conversation_id) do
    Repo.all(
      from m in ConversationMember,
        where: m.conversation_id == ^conversation_id,
        select: m.user_id
    )
  end
end
