defmodule RuangKarya.Projects do
  @moduledoc """
  Context untuk portofolio proyek: data proyek, galeri, anggota, tahapan, dan
  catatan perkembangan.
  """

  import Ecto.Query, warn: false

  alias RuangKarya.Repo
  alias RuangKarya.Accounts.User

  alias RuangKarya.Projects.{
    Project,
    ProjectMedia,
    ProjectMember,
    ProjectMilestone,
    ProjectUpdate
  }

  alias RuangKarya.Slug

  @page_size 12

  defp preload_lengkap do
    [
      [user: :profile],
      [media: :project],
      [members: :user],
      [milestones: :project],
      [updates: [user: :profile]]
    ]
  end

  ## Daftar dan pencarian

  @doc """
  Mendaftar proyek publik dengan filter opsional.

  Opsi yang didukung: `:query`, `:category`, `:status`, `:featured`, `:page`,
  `:page_size`.
  """
  def list_projects(opts \\ []) do
    page = max(Keyword.get(opts, :page, 1), 1)
    page_size = Keyword.get(opts, :page_size, @page_size)

    from(p in Project, where: p.is_public == true)
    |> filter_query(Keyword.get(opts, :query, ""))
    |> filter_eq(:category, Keyword.get(opts, :category))
    |> filter_eq(:status, Keyword.get(opts, :status))
    |> filter_featured(Keyword.get(opts, :featured))
    |> order_by([p], desc: p.featured, desc: p.inserted_at)
    |> limit(^page_size)
    |> offset(^((page - 1) * page_size))
    |> preload(^preload_lengkap())
    |> Repo.all()
  end

  @doc "Menghitung jumlah proyek dengan filter yang sama seperti `list_projects/1`."
  def count_projects(opts \\ []) do
    from(p in Project, where: p.is_public == true)
    |> filter_query(Keyword.get(opts, :query, ""))
    |> filter_eq(:category, Keyword.get(opts, :category))
    |> filter_eq(:status, Keyword.get(opts, :status))
    |> filter_featured(Keyword.get(opts, :featured))
    |> Repo.aggregate(:count)
  end

  defp filter_query(query, ""), do: query

  defp filter_query(query, term) do
    pola = "%" <> String.downcase(String.trim(term)) <> "%"

    from p in query,
      where:
        like(fragment("LOWER(?)", p.title), ^pola) or
          like(fragment("LOWER(?)", p.summary), ^pola) or
          like(fragment("LOWER(?)", p.technologies), ^pola)
  end

  defp filter_eq(query, _field, nil), do: query
  defp filter_eq(query, _field, ""), do: query
  defp filter_eq(query, field, value), do: from(p in query, where: field(p, ^field) == ^value)

  defp filter_featured(query, true), do: from(p in query, where: p.featured == true)
  defp filter_featured(query, _), do: query

  @doc "Proyek milik seorang pengguna."
  def list_user_projects(user_id, viewer \\ nil, opts \\ []) do
    page = max(Keyword.get(opts, :page, 1), 1)
    page_size = Keyword.get(opts, :page_size, @page_size)

    query =
      from(p in Project, where: p.user_id == ^user_id, order_by: [desc: p.inserted_at])

    query =
      if viewer && viewer.id == user_id do
        query
      else
        from(p in query, where: p.is_public == true)
      end

    query
    |> limit(^page_size)
    |> offset(^((page - 1) * page_size))
    |> preload(^preload_lengkap())
    |> Repo.all()
  end

  @doc "Proyek unggulan untuk halaman jelajah."
  def list_featured(limit \\ 6) do
    from(p in Project,
      where: p.is_public == true and p.featured == true,
      order_by: [desc: p.inserted_at],
      limit: ^limit,
      preload: [[user: :profile], [media: :project]]
    )
    |> Repo.all()
  end

  @doc "Proyek yang sedang mencari kolaborator."
  def list_looking_for_collaborators(limit \\ 6) do
    from(p in Project,
      where: p.is_public == true and p.status == "looking_for_collaborators",
      order_by: [desc: p.inserted_at],
      limit: ^limit,
      preload: [[user: :profile], [media: :project]]
    )
    |> Repo.all()
  end

  @doc "Mengambil proyek berdasarkan slug."
  def get_project_by_slug(slug) do
    Repo.one(from p in Project, where: p.slug == ^slug, preload: ^preload_lengkap())
  end

  @doc "Mengambil proyek berdasarkan id."
  def get_project!(id) do
    Repo.get!(Project, id) |> Repo.preload(preload_lengkap())
  end

  @doc "Mengambil proyek berdasarkan id tanpa melempar error."
  def get_project(id) do
    case Repo.get(Project, id) do
      nil -> nil
      project -> Repo.preload(project, preload_lengkap())
    end
  end

  @doc "Memeriksa apakah pengunjung boleh melihat proyek."
  def can_view?(%Project{is_public: true}, _viewer), do: true
  def can_view?(%Project{} = project, %User{id: id}), do: project.user_id == id
  def can_view?(%Project{}, _), do: false

  ## Perubahan proyek

  @doc "Changeset pembuatan atau perubahan proyek."
  def change_project(%Project{} = project, attrs \\ %{}) do
    Project.changeset(project, attrs)
  end

  @doc """
  Membuat proyek baru.

  Pemilik otomatis tercatat sebagai anggota dengan peran `owner`, dan slug
  unik dibuat dari judul.
  """
  def create_project(%User{} = user, attrs) do
    Repo.transact(fn ->
      slug =
        Slug.unik(Map.get(attrs, "title") || Map.get(attrs, :title) || "proyek", &slug_dipakai?/1)

      with {:ok, project} <-
             %Project{user_id: user.id, slug: slug}
             |> Project.changeset(attrs)
             |> Repo.insert(),
           {:ok, _anggota} <-
             %ProjectMember{project_id: project.id, user_id: user.id, role: "owner"}
             |> ProjectMember.changeset(%{role: "owner"})
             |> Repo.insert() do
        {:ok, Repo.preload(project, preload_lengkap())}
      end
    end)
  end

  defp slug_dipakai?(slug), do: Repo.exists?(from p in Project, where: p.slug == ^slug)

  @doc "Memperbarui proyek."
  def update_project(%Project{} = project, attrs) do
    project
    |> Project.changeset(attrs)
    |> Repo.update()
  end

  @doc "Menghapus proyek beserta berkas gambarnya."
  def delete_project(%Project{} = project) do
    media = Repo.all(from m in ProjectMedia, where: m.project_id == ^project.id)

    with {:ok, project} <- Repo.delete(project) do
      media
      |> Enum.flat_map(&[&1.path, &1.thumb_path])
      |> Enum.reject(&is_nil/1)
      |> Enum.each(&RuangKarya.Storage.hapus/1)

      {:ok, project}
    end
  end

  @doc "Mengatur status unggulan proyek."
  def set_featured(%Project{} = project, featured?) do
    project |> Ecto.Changeset.change(featured: featured?) |> Repo.update()
  end

  @doc "Memperbarui gambar sampul proyek."
  def update_cover(%Project{} = project, path, thumb_path) do
    project
    |> Ecto.Changeset.change(cover_path: path, thumb_path: thumb_path)
    |> Repo.update()
  end

  ## Galeri

  @doc "Menambahkan gambar ke galeri proyek."
  def add_media(%Project{} = project, daftar_media) do
    posisi_awal =
      Repo.aggregate(from(m in ProjectMedia, where: m.project_id == ^project.id), :count)

    daftar_media
    |> Enum.with_index(posisi_awal)
    |> Enum.reduce_while({:ok, []}, fn {media, index}, {:ok, akumulasi} ->
      attrs = Map.put(media, :position, index)

      case %ProjectMedia{project_id: project.id}
           |> ProjectMedia.changeset(attrs)
           |> Repo.insert() do
        {:ok, row} -> {:cont, {:ok, [row | akumulasi]}}
        {:error, changeset} -> {:halt, {:error, changeset}}
      end
    end)
    |> case do
      {:ok, rows} -> {:ok, Enum.reverse(rows)}
      error -> error
    end
  end

  @doc "Menghapus gambar dari galeri proyek."
  def delete_media(%Project{} = project, media_id) do
    case Repo.get_by(ProjectMedia, id: media_id, project_id: project.id) do
      nil ->
        {:error, :not_found}

      media ->
        with {:ok, media} <- Repo.delete(media) do
          if media.path, do: RuangKarya.Storage.hapus(media.path)
          if media.thumb_path, do: RuangKarya.Storage.hapus(media.thumb_path)
          {:ok, media}
        end
    end
  end

  ## Anggota

  @doc "Memeriksa apakah pengguna merupakan anggota proyek."
  def member?(%Project{id: project_id}, %User{id: user_id}) do
    Repo.exists?(
      from m in ProjectMember, where: m.project_id == ^project_id and m.user_id == ^user_id
    )
  end

  def member?(_project, _user), do: false

  @doc "Memeriksa apakah pengguna boleh mengelola proyek."
  def can_manage?(%Project{user_id: user_id}, %User{id: user_id}), do: true

  def can_manage?(%Project{id: project_id}, %User{id: user_id}) do
    Repo.exists?(
      from m in ProjectMember,
        where:
          m.project_id == ^project_id and m.user_id == ^user_id and
            m.role in ["owner", "maintainer"]
    )
  end

  def can_manage?(_project, _user), do: false

  @doc "Menambahkan anggota tim."
  def add_member(%Project{} = project, %User{} = user, role \\ "contributor") do
    %ProjectMember{project_id: project.id, user_id: user.id}
    |> ProjectMember.changeset(%{role: role})
    |> Repo.insert(on_conflict: :nothing)
  end

  @doc "Mengeluarkan anggota tim. Pemilik proyek tidak dapat dikeluarkan."
  def remove_member(%Project{} = project, user_id) do
    case Repo.get_by(ProjectMember, project_id: project.id, user_id: user_id) do
      nil ->
        {:error, :not_found}

      %ProjectMember{role: "owner"} ->
        {:error, :pemilik}

      member ->
        Repo.delete(member)
    end
  end

  @doc "Mengubah peran anggota tim."
  def update_member_role(%Project{} = project, user_id, role) do
    case Repo.get_by(ProjectMember, project_id: project.id, user_id: user_id) do
      nil -> {:error, :not_found}
      %ProjectMember{role: "owner"} -> {:error, :pemilik}
      member -> member |> ProjectMember.changeset(%{role: role}) |> Repo.update()
    end
  end

  ## Tahapan

  @doc "Menambahkan tahapan proyek."
  def add_milestone(%Project{} = project, attrs) do
    posisi =
      Repo.aggregate(from(m in ProjectMilestone, where: m.project_id == ^project.id), :count)

    %ProjectMilestone{project_id: project.id, position: posisi}
    |> ProjectMilestone.changeset(attrs)
    |> Repo.insert()
  end

  @doc "Menandai tahapan selesai atau membatalkannya."
  def toggle_milestone(%Project{} = project, milestone_id) do
    case Repo.get_by(ProjectMilestone, id: milestone_id, project_id: project.id) do
      nil ->
        {:error, :not_found}

      milestone ->
        milestone
        |> ProjectMilestone.selesai_changeset(is_nil(milestone.completed_at))
        |> Repo.update()
    end
  end

  @doc "Menghapus tahapan proyek."
  def delete_milestone(%Project{} = project, milestone_id) do
    case Repo.get_by(ProjectMilestone, id: milestone_id, project_id: project.id) do
      nil -> {:error, :not_found}
      milestone -> Repo.delete(milestone)
    end
  end

  ## Catatan perkembangan

  @doc "Menambahkan catatan perkembangan proyek."
  def add_update(%Project{} = project, %User{} = user, attrs) do
    %ProjectUpdate{project_id: project.id, user_id: user.id}
    |> ProjectUpdate.changeset(attrs)
    |> Repo.insert()
  end

  @doc "Menghapus catatan perkembangan."
  def delete_update(%Project{} = project, update_id, %User{} = user) do
    case Repo.get_by(ProjectUpdate, id: update_id, project_id: project.id) do
      nil ->
        {:error, :not_found}

      update ->
        if update.user_id == user.id or can_manage?(project, user) do
          Repo.delete(update)
        else
          {:error, :tidak_diizinkan}
        end
    end
  end

  @doc "Jumlah proyek publik milik pengguna."
  def count_user_projects(user_id) do
    Repo.aggregate(
      from(p in Project, where: p.user_id == ^user_id and p.is_public == true),
      :count
    )
  end
end
