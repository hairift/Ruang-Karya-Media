defmodule RuangKarya.Posts.Like do
  @moduledoc """
  Like pada postingan.

  Kunci unik gabungan `(user_id, post_id)` menjamin satu pengguna hanya dapat
  menyukai satu postingan satu kali.
  """

  use Ecto.Schema
  import Ecto.Changeset

  schema "likes" do
    belongs_to :user, RuangKarya.Accounts.User
    belongs_to :post, RuangKarya.Posts.Post

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(like, attrs) do
    like
    |> cast(attrs, [:user_id, :post_id])
    |> validate_required([:user_id, :post_id])
    |> unique_constraint([:user_id, :post_id])
  end
end
