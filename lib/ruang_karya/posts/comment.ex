defmodule RuangKarya.Posts.Comment do
  @moduledoc """
  Komentar dan balasan pada postingan.

  Kedalaman balasan dibatasi tiga tingkat. Batas ini ditegakkan pada context
  agar struktur percakapan tetap terbaca di layar sempit.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @kedalaman_maksimal 2

  schema "comments" do
    field :body, :string
    field :depth, :integer, default: 0
    field :helpful_count, :integer, default: 0

    belongs_to :post, RuangKarya.Posts.Post
    belongs_to :user, RuangKarya.Accounts.User
    belongs_to :parent, __MODULE__

    has_many :replies, __MODULE__, foreign_key: :parent_id

    timestamps(type: :utc_datetime)
  end

  def kedalaman_maksimal, do: @kedalaman_maksimal

  def changeset(comment, attrs) do
    comment
    |> cast(attrs, [:body, :depth])
    |> update_change(:body, &String.trim/1)
    |> validate_required([:body], message: "komentar tidak boleh kosong")
    |> validate_length(:body, min: 1, max: 2000, message: "maksimal 2000 karakter")
    |> validate_number(:depth,
      greater_than_or_equal_to: 0,
      less_than_or_equal_to: @kedalaman_maksimal
    )
  end
end
