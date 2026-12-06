defmodule RuangKarya.Projects.ProjectMilestone do
  @moduledoc "Tahapan atau target yang ingin dicapai pada sebuah proyek."

  use Ecto.Schema
  import Ecto.Changeset

  schema "project_milestones" do
    field :title, :string
    field :description, :string
    field :due_on, :date
    field :completed_at, :utc_datetime
    field :position, :integer, default: 0

    belongs_to :project, RuangKarya.Projects.Project

    timestamps(type: :utc_datetime)
  end

  def changeset(milestone, attrs) do
    milestone
    |> cast(attrs, [:title, :description, :due_on, :position])
    |> update_change(:title, &String.trim/1)
    |> validate_required([:title], message: "wajib diisi")
    |> validate_length(:title, max: 140, message: "maksimal 140 karakter")
    |> validate_length(:description, max: 1000, message: "maksimal 1000 karakter")
  end

  @doc "Menandai tahapan sebagai selesai atau membatalkan penyelesaiannya."
  def selesai_changeset(milestone, selesai?) do
    change(milestone, completed_at: if(selesai?, do: DateTime.utc_now(:second), else: nil))
  end
end
