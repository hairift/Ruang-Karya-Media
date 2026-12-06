defmodule RuangKarya.Profiles do
  @moduledoc """
  Context untuk profil publik, keahlian, tautan, dan pengaturan pengguna.
  """

  import Ecto.Query, warn: false

  alias RuangKarya.Repo
  alias RuangKarya.Accounts.User
  alias RuangKarya.Profiles.{Profile, UserLink, UserSkill, UserSetting}

  @maks_keahlian 15
  @maks_tautan 6

  ## Profil

  @doc """
  Memastikan pengguna memiliki baris profil.

  Aman dipanggil berulang kali; bila profil sudah ada, baris yang ada
  dikembalikan tanpa perubahan.
  """
  def ensure_profile(%User{} = user) do
    case Repo.get_by(Profile, user_id: user.id) do
      nil ->
        %Profile{user_id: user.id}
        |> Profile.changeset(%{})
        |> Repo.insert()

      profile ->
        {:ok, profile}
    end
  end

  @doc """
  Mengambil profil berdasarkan id pengguna atau struct pengguna.

  Menerima struct `%User{}` agar pemanggil tidak perlu menuliskan `.id` berulang
  kali, sekaligus mencegah kekeliruan tipe pada query.
  """
  def get_profile(%User{id: id}), do: get_profile(id)

  def get_profile(user_id) do
    Repo.get_by(Profile, user_id: user_id)
  end

  @doc "Mengambil profil atau membuatkannya bila belum ada."
  def get_or_create_profile(%User{} = user) do
    case get_profile(user.id) do
      nil ->
        {:ok, profile} = ensure_profile(user)
        profile

      profile ->
        profile
    end
  end

  @doc "Mengambil profil lengkap dengan keahlian dan tautan."
  def get_profile_with_details(user_id) do
    Repo.one(
      from p in Profile,
        where: p.user_id == ^user_id,
        preload: [:user]
    )
  end

  @doc "Changeset perubahan profil."
  def change_profile(%Profile{} = profile, attrs \\ %{}) do
    Profile.changeset(profile, attrs)
  end

  @doc "Menyimpan perubahan profil."
  def update_profile(%Profile{} = profile, attrs) do
    profile
    |> Profile.changeset(attrs)
    |> Repo.update()
  end

  @doc "Memperbarui lokasi berkas avatar."
  def update_avatar(%Profile{} = profile, path) do
    profile |> Ecto.Changeset.change(avatar_path: path) |> Repo.update()
  end

  @doc "Memperbarui lokasi berkas gambar sampul."
  def update_cover(%Profile{} = profile, path) do
    profile |> Ecto.Changeset.change(cover_path: path) |> Repo.update()
  end

  ## Keahlian

  @doc "Daftar keahlian pengguna, terurut berdasarkan posisi."
  def list_skills(user_id) do
    Repo.all(
      from s in UserSkill,
        where: s.user_id == ^user_id,
        order_by: [asc: s.position, asc: s.id]
    )
  end

  @doc """
  Menambahkan keahlian baru.

  Jumlah keahlian dibatasi agar profil tetap ringkas dan mudah dipindai.
  """
  def add_skill(%User{} = user, name) do
    jumlah = Repo.aggregate(from(s in UserSkill, where: s.user_id == ^user.id), :count)

    if jumlah >= @maks_keahlian do
      {:error, :batas_tercapai}
    else
      %UserSkill{user_id: user.id, position: jumlah}
      |> UserSkill.changeset(%{name: name})
      |> Repo.insert()
    end
  end

  @doc "Menghapus keahlian milik pengguna."
  def delete_skill(%User{} = user, id) do
    case Repo.get_by(UserSkill, id: id, user_id: user.id) do
      nil -> {:error, :not_found}
      skill -> Repo.delete(skill)
    end
  end

  ## Tautan

  @doc "Daftar tautan eksternal pengguna."
  def list_links(user_id) do
    Repo.all(
      from l in UserLink,
        where: l.user_id == ^user_id,
        order_by: [asc: l.position, asc: l.id]
    )
  end

  @doc "Menambahkan tautan eksternal baru."
  def add_link(%User{} = user, attrs) do
    jumlah = Repo.aggregate(from(l in UserLink, where: l.user_id == ^user.id), :count)

    if jumlah >= @maks_tautan do
      {:error, :batas_tercapai}
    else
      %UserLink{user_id: user.id, position: jumlah}
      |> UserLink.changeset(attrs)
      |> Repo.insert()
    end
  end

  @doc "Menghapus tautan milik pengguna."
  def delete_link(%User{} = user, id) do
    case Repo.get_by(UserLink, id: id, user_id: user.id) do
      nil -> {:error, :not_found}
      link -> Repo.delete(link)
    end
  end

  ## Pengaturan

  @doc "Memastikan pengguna memiliki baris pengaturan."
  def ensure_settings(%User{} = user) do
    case Repo.get_by(UserSetting, user_id: user.id) do
      nil ->
        %UserSetting{user_id: user.id}
        |> UserSetting.changeset(UserSetting.bawaan())
        |> Repo.insert()

      setting ->
        {:ok, setting}
    end
  end

  @doc "Mengambil pengaturan pengguna, membuat bawaan bila belum ada."
  def get_settings(%User{id: id}), do: get_settings(id)

  def get_settings(user_id) do
    case Repo.get_by(UserSetting, user_id: user_id) do
      nil ->
        {:ok, setting} = ensure_settings(%User{id: user_id})
        setting

      setting ->
        setting
    end
  end

  @doc "Changeset perubahan pengaturan."
  def change_settings(%UserSetting{} = setting, attrs \\ %{}) do
    UserSetting.changeset(setting, attrs)
  end

  @doc "Menyimpan perubahan pengaturan."
  def update_settings(%UserSetting{} = setting, attrs) do
    setting
    |> UserSetting.changeset(attrs)
    |> Repo.update()
  end

  ## Statistik profil

  @doc """
  Menghitung statistik profil dalam satu query.

  Subquery dipakai agar tidak terjadi N+1 ketika halaman profil dirender.
  """
  def statistik(user_id) do
    Repo.one(
      from u in User,
        as: :user,
        where: u.id == ^user_id,
        select: %{
          pengikut:
            subquery(
              from(f in RuangKarya.Social.Follow,
                where: f.following_id == parent_as(:user).id,
                select: count(f.id)
              )
            ),
          mengikuti:
            subquery(
              from(f in RuangKarya.Social.Follow,
                where: f.follower_id == parent_as(:user).id,
                select: count(f.id)
              )
            ),
          postingan:
            subquery(
              from(p in RuangKarya.Posts.Post,
                where:
                  p.user_id == parent_as(:user).id and p.status == "published" and
                    p.visibility == "public",
                select: count(p.id)
              )
            ),
          proyek:
            subquery(
              from(pr in RuangKarya.Projects.Project,
                where: pr.user_id == parent_as(:user).id and pr.is_public == true,
                select: count(pr.id)
              )
            )
        }
    )
    |> case do
      nil -> %{pengikut: 0, mengikuti: 0, postingan: 0, proyek: 0}
      stats -> stats
    end
  end
end
