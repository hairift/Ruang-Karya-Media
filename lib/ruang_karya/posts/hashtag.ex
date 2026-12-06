defmodule RuangKarya.Posts.Hashtag do
  @moduledoc "Tagar yang diekstrak dari isi postingan."

  use Ecto.Schema
  import Ecto.Changeset

  schema "hashtags" do
    field :name, :string
    field :slug, :string
    field :posts_count, :integer, default: 0

    many_to_many :posts, RuangKarya.Posts.Post,
      join_through: "post_hashtags",
      on_replace: :delete

    timestamps(type: :utc_datetime)
  end

  def changeset(hashtag, attrs) do
    hashtag
    |> cast(attrs, [:name, :slug])
    |> validate_required([:name, :slug])
    |> validate_length(:name, max: 60)
    |> validate_format(:slug, ~r/^[a-z0-9_]+$/, message: "format tagar tidak valid")
    |> unique_constraint(:slug, message: "tagar sudah ada")
  end
end
