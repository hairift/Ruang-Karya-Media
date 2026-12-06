defmodule RuangKarya.Projects.ProjectUpdate do
  @moduledoc "Catatan perkembangan proyek yang ditulis anggota tim."

  use Ecto.Schema
  import Ecto.Changeset

  schema "project_updates" do
    field :body, :string

    belongs_to :project, RuangKarya.Projects.Project
    belongs_to :user, RuangKarya.Accounts.User

    timestamps(type: :utc_datetime)
  end

  def changeset(update, attrs) do
    update
    |> cast(attrs, [:body])
    |> update_change(:body, &String.trim/1)
    |> validate_required([:body], message: "wajib diisi")
    |> validate_length(:body, min: 1, max: 3000, message: "maksimal 3000 karakter")
  end
end
