defmodule RuangKarya.Posts.CommentHelpful do
  @moduledoc """
  Penanda bahwa sebuah komentar dinilai membantu pada permintaan umpan balik.
  """

  use Ecto.Schema
  import Ecto.Changeset

  schema "comment_helpfuls" do
    belongs_to :comment, RuangKarya.Posts.Comment
    belongs_to :user, RuangKarya.Accounts.User

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(helpful, attrs) do
    helpful
    |> cast(attrs, [:comment_id, :user_id])
    |> validate_required([:comment_id, :user_id])
    |> unique_constraint([:comment_id, :user_id])
  end
end
