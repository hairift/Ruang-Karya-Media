defmodule RuangKarya.Collaborations.Opportunity do
  @moduledoc """
  Peluang kolaborasi yang dibuka pemilik proyek.

  Peluang selalu terikat pada satu proyek agar konteks pekerjaan jelas bagi
  pelamar.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @status ~w(open closed)

  schema "collaboration_opportunities" do
    field :title, :string
    field :description, :string
    field :role_title, :string
    field :skills_needed, :string
    field :commitment, :string
    field :deadline, :date
    field :status, :string, default: "open"

    belongs_to :project, RuangKarya.Projects.Project
    belongs_to :user, RuangKarya.Accounts.User

    has_many :requests, RuangKarya.Collaborations.Request, foreign_key: :opportunity_id

    timestamps(type: :utc_datetime)
  end

  def status, do: @status

  def changeset(opportunity, attrs) do
    opportunity
    |> cast(attrs, [
      :title,
      :description,
      :role_title,
      :skills_needed,
      :commitment,
      :deadline,
      :status
    ])
    |> update_change(:title, &String.trim/1)
    |> validate_required([:title], message: "wajib diisi")
    |> validate_length(:title, min: 3, max: 140, message: "antara 3 sampai 140 karakter")
    |> validate_length(:description, max: 4000, message: "maksimal 4000 karakter")
    |> validate_length(:skills_needed, max: 300, message: "maksimal 300 karakter")
    |> validate_inclusion(:status, @status)
  end

  @doc "Memisahkan daftar keahlian yang diminta menjadi list bersih."
  def daftar_keahlian(%__MODULE__{skills_needed: nil}), do: []

  def daftar_keahlian(%__MODULE__{skills_needed: skills}) do
    skills
    |> String.split(",")
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
  end
end
