defmodule RuangKarya.Projects.ProjectMedia do
  @moduledoc "Gambar pada galeri proyek."

  use Ecto.Schema
  import Ecto.Changeset

  schema "project_media" do
    field :path, :string
    field :thumb_path, :string
    field :caption, :string
    field :alt_text, :string
    field :position, :integer, default: 0

    belongs_to :project, RuangKarya.Projects.Project

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(media, attrs) do
    media
    |> cast(attrs, [:path, :thumb_path, :caption, :alt_text, :position])
    |> validate_required([:path])
    |> validate_length(:caption, max: 300)
    |> validate_length(:alt_text, max: 300)
  end
end
