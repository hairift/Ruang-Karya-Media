defmodule RuangKarya.Notifications do
  @moduledoc """
  Context untuk notifikasi dalam aplikasi dan preferensinya.

  Notifikasi disiarkan melalui Phoenix PubSub ke topik per pengguna sehingga
  setiap sesi LiveView hanya menerima event miliknya sendiri.
  """

  import Ecto.Query, warn: false

  alias RuangKarya.Repo
  alias RuangKarya.Accounts.User
  alias RuangKarya.Notifications.{Notification, NotificationPreference}

  @jenis Notification.jenis()
  @page_size 20

  @doc "Topik PubSub untuk notifikasi seorang pengguna."
  def topik(user_id), do: "notifikasi:#{user_id}"

  @doc "Berlangganan notifikasi pengguna pada proses pemanggil."
  def subscribe(%User{id: user_id}) do
    Phoenix.PubSub.subscribe(RuangKarya.PubSub, topik(user_id))
  end

  @doc "Memastikan seluruh baris preferensi notifikasi tersedia."
  def ensure_preferences(%User{} = user) do
    sekarang = DateTime.utc_now(:second)

    baris =
      Enum.map(@jenis, fn jenis ->
        %{
          user_id: user.id,
          type: jenis,
          in_app: true,
          email: false,
          inserted_at: sekarang,
          updated_at: sekarang
        }
      end)

    # MySQL tidak mendukung `conflict_target`; `on_conflict: :nothing` diterjemahkan
    # menjadi `INSERT IGNORE` sehingga baris yang sudah ada dilewati berdasarkan
    # indeks unik gabungan (user_id, type).
    Repo.insert_all(NotificationPreference, baris, on_conflict: :nothing)

    {:ok, :tersedia}
  end

  @doc "Daftar preferensi notifikasi pengguna."
  def list_preferences(%User{} = user) do
    ensure_preferences(user)

    Repo.all(
      from(p in NotificationPreference,
        where: p.user_id == ^user.id,
        order_by: [asc: p.type]
      )
    )
  end

  @doc "Memperbarui satu preferensi notifikasi."
  def update_preference(%User{} = user, type, attrs) do
    case Repo.get_by(NotificationPreference, user_id: user.id, type: type) do
      nil ->
        {:error, :not_found}

      preference ->
        preference |> NotificationPreference.changeset(attrs) |> Repo.update()
    end
  end

  @doc """
  Membuat notifikasi baru.

  Notifikasi dilewati bila:
  - penerima adalah pelaku sendiri,
  - preferensi `in_app` untuk jenis tersebut dimatikan,
  - kombinasi penerima, jenis, pelaku, dan sasaran sudah pernah tercatat.
  """
  def notify(user_id, attrs) do
    attrs = Map.new(attrs, fn {k, v} -> {to_string(k), v} end)
    jenis = attrs["type"]
    actor_id = attrs["actor_id"]

    cond do
      user_id == actor_id ->
        {:ok, :dilewati}

      not diaktifkan?(user_id, jenis) ->
        {:ok, :dilewati}

      true ->
        hasil =
          %Notification{user_id: user_id}
          |> Notification.changeset(%{
            type: jenis,
            subject_type: attrs["subject_type"],
            subject_id: attrs["subject_id"],
            data: attrs["data"]
          })
          |> Ecto.Changeset.put_change(:actor_id, actor_id)
          |> Repo.insert(on_conflict: :nothing)

        case hasil do
          {:ok, %Notification{id: nil}} ->
            {:ok, :duplikat}

          {:ok, notification} ->
            notification = Repo.preload(notification, actor: :profile)

            Phoenix.PubSub.broadcast(
              RuangKarya.PubSub,
              topik(user_id),
              {:notifikasi_baru, notification}
            )

            {:ok, notification}

          {:error, changeset} ->
            {:error, changeset}
        end
    end
  end

  defp diaktifkan?(user_id, jenis) do
    case Repo.get_by(NotificationPreference, user_id: user_id, type: jenis) do
      nil -> true
      %NotificationPreference{in_app: in_app} -> in_app
    end
  end

  @doc "Daftar notifikasi pengguna, terbaru lebih dahulu."
  def list(%User{} = user, opts \\ []) do
    page = max(Keyword.get(opts, :page, 1), 1)
    page_size = Keyword.get(opts, :page_size, @page_size)
    hanya_belum_dibaca = Keyword.get(opts, :unread_only, false)

    from(n in Notification,
      where: n.user_id == ^user.id,
      order_by: [desc: n.inserted_at],
      limit: ^page_size,
      offset: ^((page - 1) * page_size),
      preload: [[actor: :profile]]
    )
    |> then(fn query ->
      if hanya_belum_dibaca, do: from(n in query, where: is_nil(n.read_at)), else: query
    end)
    |> Repo.all()
  end

  @doc "Jumlah notifikasi yang belum dibaca."
  def unread_count(%User{id: user_id}) do
    Repo.aggregate(
      from(n in Notification, where: n.user_id == ^user_id and is_nil(n.read_at)),
      :count
    )
  end

  def unread_count(_), do: 0

  @doc "Menandai satu notifikasi sebagai sudah dibaca."
  def mark_read(%User{} = user, %Notification{} = notification) do
    if notification.user_id == user.id do
      notification
      |> Ecto.Changeset.change(read_at: notification.read_at || DateTime.utc_now(:second))
      |> Repo.update()
    else
      {:error, :tidak_diizinkan}
    end
  end

  @doc "Menandai seluruh notifikasi pengguna sebagai sudah dibaca."
  def mark_all_read(%User{} = user) do
    from(n in Notification, where: n.user_id == ^user.id and is_nil(n.read_at))
    |> Repo.update_all(set: [read_at: DateTime.utc_now(:second)])
  end

  @doc "Menghapus satu notifikasi milik pengguna."
  def delete(%User{} = user, %Notification{} = notification) do
    if notification.user_id == user.id do
      Repo.delete(notification)
    else
      {:error, :tidak_diizinkan}
    end
  end

  @doc "Mengambil notifikasi berdasarkan id."
  def get_notification(%User{} = user, id) do
    Repo.one(
      from(n in Notification,
        where: n.id == ^id and n.user_id == ^user.id,
        preload: [[actor: :profile]]
      )
    )
  end
end
