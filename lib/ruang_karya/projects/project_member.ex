defmodule RuangKarya.Projects.ProjectMember do
  @moduledoc "Anggota tim pada sebuah proyek."

  use Ecto.Schema
  import Ecto.Changeset

  @peran ~w(owner maintainer contributor)

  schema "project_members" do
    field :role, :string, default: "contributor"

    belongs_to :project, RuangKarya.Projects.Project
    belongs_to :user, RuangKarya.Accounts.User

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def peran, do: @peran

  def label_peran("owner"), do: "Pemilik"
  def label_peran("maintainer"), do: "Pengelola"
  def label_peran("contributor"), do: "Kontributor"
  def label_peran(_), do: "Anggota"

  def changeset(member, attrs) do
    member
    |> cast(attrs, [:role])
    |> validate_inclusion(:role, @peran)
    |> unique_constraint([:project_id, :user_id], message: "sudah menjadi anggota proyek")
  end
end
