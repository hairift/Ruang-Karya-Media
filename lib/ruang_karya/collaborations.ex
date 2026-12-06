defmodule RuangKarya.Collaborations do
  @moduledoc """
  Context untuk peluang kolaborasi dan lamaran yang masuk.

  Peluang selalu dimiliki oleh pemilik proyek. Lamaran yang diterima otomatis
  menambahkan pelamar sebagai anggota proyek.
  """

  import Ecto.Query, warn: false

  alias RuangKarya.Repo
  alias RuangKarya.Accounts.User
  alias RuangKarya.Projects
  alias RuangKarya.Collaborations.{Opportunity, Request}

  @page_size 12

  defp preload_opportunity do
    [[user: :profile], [project: [[user: :profile], [media: :project]]]]
  end

  @doc """
  Mendaftar peluang kolaborasi.

  Opsi yang didukung: `:query`, `:skill`, `:status`, `:page`, `:page_size`.
  """
  def list_opportunities(opts \\ []) do
    page = max(Keyword.get(opts, :page, 1), 1)
    page_size = Keyword.get(opts, :page_size, @page_size)

    from(o in Opportunity,
      join: p in assoc(o, :project),
      where: p.is_public == true
    )
    |> filter_query(Keyword.get(opts, :query, ""))
    |> filter_skill(Keyword.get(opts, :skill))
    |> filter_status(Keyword.get(opts, :status, "open"))
    |> order_by([o], desc: o.inserted_at)
    |> limit(^page_size)
    |> offset(^((page - 1) * page_size))
    |> preload(^preload_opportunity())
    |> Repo.all()
  end

  @doc "Menghitung jumlah peluang dengan filter yang sama seperti `list_opportunities/1`."
  def count_opportunities(opts \\ []) do
    from(o in Opportunity, join: p in assoc(o, :project), where: p.is_public == true)
    |> filter_query(Keyword.get(opts, :query, ""))
    |> filter_skill(Keyword.get(opts, :skill))
    |> filter_status(Keyword.get(opts, :status, "open"))
    |> Repo.aggregate(:count)
  end

  defp filter_query(query, ""), do: query

  defp filter_query(query, term) do
    pola = "%" <> String.downcase(String.trim(term)) <> "%"

    from o in query,
      where:
        like(fragment("LOWER(?)", o.title), ^pola) or
          like(fragment("LOWER(?)", o.description), ^pola) or
          like(fragment("LOWER(?)", o.role_title), ^pola)
  end

  defp filter_skill(query, nil), do: query
  defp filter_skill(query, ""), do: query

  defp filter_skill(query, skill) do
    pola = "%" <> String.downcase(String.trim(skill)) <> "%"
    from o in query, where: like(fragment("LOWER(?)", o.skills_needed), ^pola)
  end

  defp filter_status(query, nil), do: query
  defp filter_status(query, ""), do: query
  defp filter_status(query, status), do: from(o in query, where: o.status == ^status)

  @doc "Mengambil peluang berdasarkan id."
  def get_opportunity!(id) do
    Repo.get!(Opportunity, id) |> Repo.preload(preload_opportunity())
  end

  @doc "Mengambil peluang berdasarkan id tanpa melempar error."
  def get_opportunity(id) do
    case Repo.get(Opportunity, id) do
      nil -> nil
      opportunity -> Repo.preload(opportunity, preload_opportunity())
    end
  end

  @doc "Peluang kolaborasi pada sebuah proyek."
  def list_project_opportunities(project_id) do
    Repo.all(
      from(o in Opportunity,
        where: o.project_id == ^project_id,
        order_by: [desc: o.inserted_at],
        preload: ^preload_opportunity()
      )
    )
  end

  @doc "Changeset pembuatan atau perubahan peluang."
  def change_opportunity(%Opportunity{} = opportunity, attrs \\ %{}) do
    Opportunity.changeset(opportunity, attrs)
  end

  @doc "Membuat peluang kolaborasi baru pada proyek yang dikelola pengguna."
  def create_opportunity(%User{} = user, %Projects.Project{} = project, attrs) do
    %Opportunity{project_id: project.id, user_id: user.id}
    |> Opportunity.changeset(attrs)
    |> Repo.insert()
  end

  @doc "Memperbarui peluang kolaborasi."
  def update_opportunity(%Opportunity{} = opportunity, attrs) do
    opportunity |> Opportunity.changeset(attrs) |> Repo.update()
  end

  @doc "Menutup peluang kolaborasi."
  def close_opportunity(%Opportunity{} = opportunity) do
    opportunity |> Ecto.Changeset.change(status: "closed") |> Repo.update()
  end

  @doc "Menghapus peluang kolaborasi."
  def delete_opportunity(%Opportunity{} = opportunity), do: Repo.delete(opportunity)

  @doc "Memeriksa apakah pengguna boleh mengelola peluang."
  def can_manage?(%Opportunity{} = opportunity, %User{id: user_id}) do
    opportunity.user_id == user_id or
      Projects.can_manage?(
        %Projects.Project{id: opportunity.project_id, user_id: opportunity.user_id},
        %User{id: user_id}
      )
  end

  def can_manage?(_opportunity, _user), do: false

  ## Lamaran

  @doc """
  Mengirim lamaran kolaborasi.

  Satu pengguna hanya boleh memiliki satu lamaran aktif per peluang.
  """
  def apply(%User{} = user, %Opportunity{} = opportunity, attrs) do
    cond do
      opportunity.status != "open" ->
        {:error, :ditutup}

      opportunity.user_id == user.id ->
        {:error, :peluang_sendiri}

      sudah_melamar?(opportunity.id, user.id) ->
        {:error, :sudah_melamar}

      true ->
        %Request{opportunity_id: opportunity.id, user_id: user.id}
        |> Request.changeset(attrs)
        |> Repo.insert()
    end
  end

  defp sudah_melamar?(opportunity_id, user_id) do
    Repo.exists?(
      from r in Request, where: r.opportunity_id == ^opportunity_id and r.user_id == ^user_id
    )
  end

  @doc "Membatalkan lamaran yang masih menunggu."
  def cancel_request(%User{} = user, %Request{} = request) do
    if request.user_id == user.id and request.status == "pending" do
      request
      |> Ecto.Changeset.change(status: "cancelled", decided_at: DateTime.utc_now(:second))
      |> Repo.update()
    else
      {:error, :tidak_diizinkan}
    end
  end

  @doc "Daftar lamaran pada sebuah peluang."
  def list_requests(%Opportunity{} = opportunity) do
    Repo.all(
      from(r in Request,
        where: r.opportunity_id == ^opportunity.id,
        order_by: [desc: r.inserted_at],
        preload: [[user: :profile]]
      )
    )
  end

  @doc "Daftar lamaran yang dikirim pengguna."
  def list_my_requests(%User{} = user) do
    Repo.all(
      from(r in Request,
        where: r.user_id == ^user.id,
        order_by: [desc: r.inserted_at],
        preload: [opportunity: [[user: :profile], [project: :media]]]
      )
    )
  end

  @doc "Mengambil lamaran berdasarkan id."
  def get_request!(id) do
    Repo.get!(Request, id) |> Repo.preload([:opportunity, [user: :profile]])
  end

  @doc """
  Menerima lamaran kolaborasi.

  Pelamar ditambahkan sebagai kontributor proyek. Bila pelamar sudah menjadi
  anggota, penambahan dilewati tanpa menggagalkan proses.
  """
  def accept_request(%Request{} = request, %User{} = pemutus) do
    opportunity = get_opportunity!(request.opportunity_id)
    project = Projects.get_project!(opportunity.project_id)

    if can_manage?(opportunity, pemutus) do
      setujui_permintaan(request, pemutus, opportunity, project)
    else
      {:error, :tidak_diizinkan}
    end
  end

  defp setujui_permintaan(request, pemutus, opportunity, project) do
    Repo.transact(fn ->
      with {:ok, request} <-
             request
             |> Ecto.Changeset.change(
               status: "accepted",
               decided_at: DateTime.utc_now(:second),
               decided_by_id: pemutus.id
             )
             |> Repo.update(),
           {:ok, _anggota} <-
             Projects.add_member(project, %User{id: request.user_id}, "contributor") do
        RuangKarya.Notifications.notify(request.user_id, %{
          type: "collaboration_accepted",
          actor_id: pemutus.id,
          subject_type: "opportunity",
          subject_id: opportunity.id,
          data: %{"judul" => opportunity.title, "proyek" => project.title, "slug" => project.slug}
        })

        {:ok, request}
      end
    end)
  end

  @doc "Menolak lamaran kolaborasi. Hanya pengelola peluang yang berhak memutuskan."
  def reject_request(%Request{} = request, %User{} = pemutus) do
    opportunity = get_opportunity!(request.opportunity_id)

    if can_manage?(opportunity, pemutus) do
      request
      |> Ecto.Changeset.change(
        status: "rejected",
        decided_at: DateTime.utc_now(:second),
        decided_by_id: pemutus.id
      )
      |> Repo.update()
    else
      {:error, :tidak_diizinkan}
    end
  end

  @doc "Memeriksa apakah pengguna sudah melamar sebuah peluang."
  def applied?(%Opportunity{} = opportunity, %User{} = user) do
    Repo.exists?(
      from r in Request,
        where:
          r.opportunity_id == ^opportunity.id and r.user_id == ^user.id and
            r.status in ["pending", "accepted"]
    )
  end

  def applied?(_opportunity, _user), do: false

  @doc "Jumlah lamaran yang masih menunggu pada sebuah peluang."
  def count_pending(%Opportunity{} = opportunity) do
    Repo.aggregate(
      from(r in Request, where: r.opportunity_id == ^opportunity.id and r.status == "pending"),
      :count
    )
  end

  @doc "Jumlah peluang terbuka yang dipublikasikan."
  def count_open do
    from(o in Opportunity,
      join: p in assoc(o, :project),
      where: o.status == "open" and p.is_public == true
    )
    |> Repo.aggregate(:count)
  end
end
