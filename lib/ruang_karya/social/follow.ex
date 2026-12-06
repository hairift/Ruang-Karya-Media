defmodule RuangKarya.Social.Follow do
  @moduledoc "Relasi mengikuti antar pengguna."

  use Ecto.Schema
  import Ecto.Changeset

  schema "follows" do
    belongs_to :follower, RuangKarya.Accounts.User
    belongs_to :following, RuangKarya.Accounts.User

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(follow, attrs) do
    follow
    |> cast(attrs, [:follower_id, :following_id])
    |> validate_required([:follower_id, :following_id])
    |> foreign_key_constraint(:follower_id)
    |> foreign_key_constraint(:following_id)
    |> unique_constraint([:follower_id, :following_id], message: "sudah mengikuti pengguna ini")
    |> cegah_mengikuti_diri_sendiri()
  end

  defp cegah_mengikuti_diri_sendiri(changeset) do
    if get_field(changeset, :follower_id) == get_field(changeset, :following_id) do
      add_error(changeset, :following_id, "tidak dapat mengikuti diri sendiri")
    else
      changeset
    end
  end
end
