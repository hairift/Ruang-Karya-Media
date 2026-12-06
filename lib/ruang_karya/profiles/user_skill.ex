defmodule RuangKarya.Profiles.UserSkill do
  @moduledoc "Keahlian yang ditampilkan pada profil pengguna."

  use Ecto.Schema
  import Ecto.Changeset

  schema "user_skills" do
    field :name, :string
    field :position, :integer, default: 0

    belongs_to :user, RuangKarya.Accounts.User

    timestamps(type: :utc_datetime)
  end

  def changeset(skill, attrs) do
    skill
    |> cast(attrs, [:name, :position])
    |> update_change(:name, &String.trim/1)
    |> validate_required([:name], message: "wajib diisi")
    |> validate_length(:name, min: 2, max: 50, message: "antara 2 sampai 50 karakter")
    |> unique_constraint([:user_id, :name], message: "sudah ada di daftar keahlian")
  end
end
