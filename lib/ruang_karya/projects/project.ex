defmodule RuangKarya.Projects.Project do
  @moduledoc """
  Proyek yang ditampilkan pada portofolio kreator.

  Setiap proyek memiliki satu pemilik. Anggota tambahan dicatat pada tabel
  `project_members` dengan peran masing-masing.
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias RuangKarya.Kategori

  @status ~w(planning in_progress completed on_hold looking_for_collaborators)

  schema "projects" do
    field :title, :string
    field :slug, :string
    field :summary, :string
    field :description, :string
    field :category, :string
    field :status, :string, default: "planning"
    field :cover_path, :string
    field :thumb_path, :string
    field :project_url, :string
    field :github_url, :string
    field :demo_url, :string
    field :technologies, :string
    field :tools, :string
    field :started_on, :date
    field :ended_on, :date
    field :is_public, :boolean, default: true
    field :featured, :boolean, default: false

    belongs_to :user, RuangKarya.Accounts.User

    has_many :media, RuangKarya.Projects.ProjectMedia, foreign_key: :project_id
    has_many :members, RuangKarya.Projects.ProjectMember, foreign_key: :project_id
    has_many :milestones, RuangKarya.Projects.ProjectMilestone, foreign_key: :project_id
    has_many :updates, RuangKarya.Projects.ProjectUpdate, foreign_key: :project_id

    timestamps(type: :utc_datetime)
  end

  def status, do: @status

  @doc "Label Bahasa Indonesia untuk status proyek."
  def label_status("planning"), do: "Perencanaan"
  def label_status("in_progress"), do: "Dikerjakan"
  def label_status("completed"), do: "Selesai"
  def label_status("on_hold"), do: "Ditunda"
  def label_status("looking_for_collaborators"), do: "Mencari Kolaborator"
  def label_status(_), do: "Tidak diketahui"

  @doc "Kelas lencana untuk setiap status agar warna konsisten."
  def kelas_status("completed"), do: "rk-badge-sage"
  def kelas_status("in_progress"), do: "rk-badge-accent"
  def kelas_status("looking_for_collaborators"), do: "rk-badge-clay"
  def kelas_status("on_hold"), do: "rk-badge-warning"
  def kelas_status(_), do: "rk-badge-neutral"

  @doc "Pilihan status untuk formulir."
  def opsi_status, do: Enum.map(@status, &{label_status(&1), &1})

  @doc "Changeset untuk membuat atau memperbarui proyek."
  def changeset(project, attrs) do
    project
    |> cast(attrs, [
      :title,
      :summary,
      :description,
      :category,
      :status,
      :project_url,
      :github_url,
      :demo_url,
      :technologies,
      :tools,
      :started_on,
      :ended_on,
      :is_public
    ])
    |> update_change(:title, &String.trim/1)
    |> validate_required([:title], message: "wajib diisi")
    |> validate_length(:title, min: 3, max: 140, message: "antara 3 sampai 140 karakter")
    |> validate_length(:summary, max: 300, message: "maksimal 300 karakter")
    |> validate_length(:description, max: 8000, message: "maksimal 8000 karakter")
    |> validate_inclusion(:status, @status)
    |> validate_category()
    |> validate_urls()
    |> validate_rentang_tanggal()
  end

  defp validate_category(changeset) do
    case get_field(changeset, :category) do
      nil ->
        changeset

      "" ->
        put_change(changeset, :category, nil)

      slug ->
        if Kategori.valid?(slug),
          do: changeset,
          else: add_error(changeset, :category, "tidak dikenal")
    end
  end

  defp validate_urls(changeset) do
    Enum.reduce([:project_url, :github_url, :demo_url], changeset, fn field, acc ->
      case get_change(acc, field) do
        nil ->
          acc

        "" ->
          acc

        _url ->
          validate_format(acc, field, ~r/^https?:\/\/[^\s]+\.[^\s]+$/,
            message: "harus berupa URL lengkap dengan http:// atau https://"
          )
      end
    end)
  end

  defp validate_rentang_tanggal(changeset) do
    mulai = get_field(changeset, :started_on)
    selesai = get_field(changeset, :ended_on)

    if mulai && selesai && Date.compare(selesai, mulai) == :lt do
      add_error(changeset, :ended_on, "tidak boleh sebelum tanggal mulai")
    else
      changeset
    end
  end
end
