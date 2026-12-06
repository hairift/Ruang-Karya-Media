defmodule RuangKarya.Social do
  @moduledoc """
  Context untuk relasi sosial: mengikuti, memblokir, dan membisukan.

  Blokir diperlakukan dua arah saat menyaring konten, sedangkan mute hanya
  menyembunyikan aktivitas tanpa memutus relasi.
  """

  import Ecto.Query, warn: false

  alias RuangKarya.Repo
  alias RuangKarya.Accounts.User
  alias RuangKarya.Social.{Follow, Block, Mute}
  alias RuangKarya.Notifications

  ## Mengikuti

  @doc """
  Membuat relasi mengikuti.

  Menolak bila pengguna mencoba mengikuti dirinya sendiri atau bila salah satu
  pihak memblokir pihak lain.
  """
  def follow(%User{} = pengguna, %User{} = sasaran) do
    cond do
      pengguna.id == sasaran.id ->
        {:error, :diri_sendiri}

      blocked?(pengguna, sasaran) ->
        {:error, :diblokir}

      true ->
        hasil =
          %Follow{}
          |> Follow.changeset(%{follower_id: pengguna.id, following_id: sasaran.id})
          |> Repo.insert(on_conflict: :nothing)

        with {:ok, %Follow{id: id}} when not is_nil(id) <- hasil do
          Notifications.notify(sasaran.id, %{
            type: "new_follower",
            actor_id: pengguna.id,
            subject_type: "user",
            subject_id: pengguna.id,
            data: %{"username" => pengguna.username}
          })
        end

        hasil
    end
  end

  @doc "Menghapus relasi mengikuti."
  def unfollow(%User{} = pengguna, %User{} = sasaran) do
    case Repo.get_by(Follow, follower_id: pengguna.id, following_id: sasaran.id) do
      nil -> {:ok, nil}
      follow -> Repo.delete(follow)
    end
  end

  @doc "Memeriksa apakah `pengguna` mengikuti `sasaran`."
  def following?(%User{id: id}, %User{id: id}), do: false

  def following?(%User{id: id}, %User{id: sasaran_id}) do
    following?(id, sasaran_id)
  end

  def following?(%User{id: id}, sasaran_id) when is_integer(sasaran_id) do
    following?(id, sasaran_id)
  end

  def following?(pengguna_id, sasaran_id)
      when is_integer(pengguna_id) and is_integer(sasaran_id) do
    pengguna_id != sasaran_id and
      Repo.exists?(
        from f in Follow, where: f.follower_id == ^pengguna_id and f.following_id == ^sasaran_id
      )
  end

  def following?(nil, _sasaran), do: false

  @doc "Daftar id pengguna yang diikuti, dipakai untuk menyusun feed."
  def following_ids(%User{id: id}), do: following_ids(id)

  def following_ids(nil), do: []

  def following_ids(user_id) when is_integer(user_id) do
    Repo.all(from f in Follow, where: f.follower_id == ^user_id, select: f.following_id)
  end

  @doc "Daftar pengikut sebuah akun."
  def list_followers(user_id, opts \\ []) do
    {page, page_size} = halaman(opts)

    Repo.all(
      from f in Follow,
        join: u in User,
        on: u.id == f.follower_id,
        where: f.following_id == ^user_id,
        order_by: [desc: f.inserted_at],
        limit: ^page_size,
        offset: ^((page - 1) * page_size),
        preload: [follower: :profile]
    )
  end

  @doc "Daftar akun yang diikuti."
  def list_following(user_id, opts \\ []) do
    {page, page_size} = halaman(opts)

    Repo.all(
      from f in Follow,
        where: f.follower_id == ^user_id,
        order_by: [desc: f.inserted_at],
        limit: ^page_size,
        offset: ^((page - 1) * page_size),
        preload: [following: :profile]
    )
  end

  @doc "Jumlah pengikut."
  def count_followers(user_id) do
    Repo.aggregate(from(f in Follow, where: f.following_id == ^user_id), :count)
  end

  @doc "Jumlah akun yang diikuti."
  def count_following(user_id) do
    Repo.aggregate(from(f in Follow, where: f.follower_id == ^user_id), :count)
  end

  @doc """
  Daftar pengikut bersama antara dua akun.

  Dipakai pada halaman profil untuk menunjukkan koneksi yang dimiliki bersama.
  """
  def mutual_followers(user_id, other_id, limit \\ 5) do
    pengikut_other =
      from f in Follow, where: f.following_id == ^other_id, select: f.follower_id

    from(u in User,
      where: u.id in subquery(pengikut_other),
      join: f2 in Follow,
      on: f2.follower_id == u.id and f2.following_id == ^user_id,
      limit: ^limit,
      preload: [:profile]
    )
    |> Repo.all()
  end

  ## Blokir

  @doc """
  Memblokir pengguna lain.

  Blokir otomatis memutus relasi mengikuti dua arah agar tidak ada konten yang
  tetap mengalir setelah pemblokiran.
  """
  def block(%User{id: id}, %User{id: id}), do: {:error, :diri_sendiri}

  def block(%User{} = pengguna, %User{} = sasaran) do
    Repo.transact(fn ->
      with {:ok, block} <-
             %Block{}
             |> Block.changeset(%{user_id: pengguna.id, blocked_id: sasaran.id})
             |> Repo.insert(on_conflict: :nothing) do
        from(f in Follow,
          where:
            (f.follower_id == ^pengguna.id and f.following_id == ^sasaran.id) or
              (f.follower_id == ^sasaran.id and f.following_id == ^pengguna.id)
        )
        |> Repo.delete_all()

        {:ok, block}
      end
    end)
  end

  @doc "Menghapus blokir."
  def unblock(%User{} = pengguna, %User{} = sasaran) do
    case Repo.get_by(Block, user_id: pengguna.id, blocked_id: sasaran.id) do
      nil -> {:ok, nil}
      block -> Repo.delete(block)
    end
  end

  @doc "Memeriksa apakah salah satu pihak memblokir pihak lain."
  def blocked?(%User{id: id}, %User{id: id}), do: false

  def blocked?(%User{} = a, %User{} = b) do
    Repo.exists?(
      from bl in Block,
        where:
          (bl.user_id == ^a.id and bl.blocked_id == ^b.id) or
            (bl.user_id == ^b.id and bl.blocked_id == ^a.id)
    )
  end

  def blocked?(nil, _), do: false
  def blocked?(_, nil), do: false

  @doc """
  Daftar id pengguna yang terlibat blokir dengan pengguna tertentu.

  Hasilnya mencakup dua arah sehingga dapat dipakai langsung sebagai filter
  `NOT IN` pada query feed.
  """
  def blocked_ids(%User{} = pengguna) do
    Repo.all(
      from bl in Block,
        where: bl.user_id == ^pengguna.id or bl.blocked_id == ^pengguna.id,
        select:
          fragment(
            "CASE WHEN ? = ? THEN ? ELSE ? END",
            bl.user_id,
            ^pengguna.id,
            bl.blocked_id,
            bl.user_id
          )
    )
  end

  def blocked_ids(nil), do: []

  @doc "Daftar pengguna yang diblokir, untuk halaman pengaturan."
  def list_blocked(%User{} = pengguna) do
    Repo.all(
      from bl in Block,
        where: bl.user_id == ^pengguna.id,
        order_by: [desc: bl.inserted_at],
        preload: [blocked: :profile]
    )
  end

  ## Mute

  @doc "Membisukan aktivitas pengguna lain."
  def mute(%User{id: id}, %User{id: id}), do: {:error, :diri_sendiri}

  def mute(%User{} = pengguna, %User{} = sasaran) do
    %Mute{}
    |> Mute.changeset(%{user_id: pengguna.id, muted_id: sasaran.id})
    |> Repo.insert(on_conflict: :nothing)
  end

  @doc "Membatalkan mute."
  def unmute(%User{} = pengguna, %User{} = sasaran) do
    case Repo.get_by(Mute, user_id: pengguna.id, muted_id: sasaran.id) do
      nil -> {:ok, nil}
      mute -> Repo.delete(mute)
    end
  end

  @doc "Memeriksa apakah pengguna membisukan sasaran."
  def muted?(%User{} = pengguna, %User{} = sasaran) do
    Repo.exists?(from m in Mute, where: m.user_id == ^pengguna.id and m.muted_id == ^sasaran.id)
  end

  def muted?(nil, _), do: false

  @doc "Daftar id pengguna yang dibisukan."
  def muted_ids(%User{} = pengguna) do
    Repo.all(from m in Mute, where: m.user_id == ^pengguna.id, select: m.muted_id)
  end

  def muted_ids(nil), do: []

  @doc "Daftar pengguna yang dibisukan, untuk halaman pengaturan."
  def list_muted(%User{} = pengguna) do
    Repo.all(
      from m in Mute,
        where: m.user_id == ^pengguna.id,
        order_by: [desc: m.inserted_at],
        preload: [muted: :profile]
    )
  end

  @doc """
  Menentukan status relasi antara pengunjung dan pemilik profil.

  Nilai yang mungkin: `:diri_sendiri`, `:diblokir`, `:mengikuti`, `:belum`.
  """
  def relationship(nil, _pemilik), do: :belum
  def relationship(%User{id: id}, %User{id: id}), do: :diri_sendiri

  def relationship(%User{} = a, %User{} = b),
    do:
      if(blocked?(a, b), do: :diblokir, else: if(following?(a, b), do: :mengikuti, else: :belum))

  defp halaman(opts) do
    page = max(Keyword.get(opts, :page, 1), 1)
    page_size = Keyword.get(opts, :page_size, 20)
    {page, page_size}
  end
end
