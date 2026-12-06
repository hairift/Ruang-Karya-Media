defmodule RuangKarya.Posts.Bookmark do
  @moduledoc "Postingan yang disimpan pengguna untuk dibaca kembali."

  use Ecto.Schema
  import Ecto.Changeset

  schema "bookmarks" do
    belongs_to :user, RuangKarya.Accounts.User
    belongs_to :post, RuangKarya.Posts.Post

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(bookmark, attrs) do
    bookmark
    |> cast(attrs, [:user_id, :post_id])
    |> validate_required([:user_id, :post_id])
    |> unique_constraint([:user_id, :post_id])
  end
end
