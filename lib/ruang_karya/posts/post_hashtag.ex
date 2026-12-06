defmodule RuangKarya.Posts.PostHashtag do
  @moduledoc "Tabel penghubung antara postingan dan tagar."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key false
  schema "post_hashtags" do
    belongs_to :post, RuangKarya.Posts.Post, primary_key: true
    belongs_to :hashtag, RuangKarya.Posts.Hashtag, primary_key: true
  end

  def changeset(relasi, attrs) do
    relasi
    |> cast(attrs, [:post_id, :hashtag_id])
    |> validate_required([:post_id, :hashtag_id])
    |> unique_constraint([:post_id, :hashtag_id])
  end
end
