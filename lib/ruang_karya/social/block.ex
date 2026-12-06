defmodule RuangKarya.Social.Block do
  @moduledoc """
  Pemblokiran pengguna.

  Blokir bersifat sepihak saat dibuat, namun pada lapisan query diberlakukan
  dua arah: konten dari pengguna yang memblokir maupun yang diblokir tidak
  saling tampil.
  """

  use Ecto.Schema
  import Ecto.Changeset

  schema "blocks" do
    belongs_to :user, RuangKarya.Accounts.User
    belongs_to :blocked, RuangKarya.Accounts.User

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(block, attrs) do
    block
    |> cast(attrs, [:user_id, :blocked_id])
    |> validate_required([:user_id, :blocked_id])
    |> foreign_key_constraint(:blocked_id)
    |> unique_constraint([:user_id, :blocked_id], message: "pengguna ini sudah diblokir")
    |> cegah_memblokir_diri_sendiri()
  end

  defp cegah_memblokir_diri_sendiri(changeset) do
    if get_field(changeset, :user_id) == get_field(changeset, :blocked_id) do
      add_error(changeset, :blocked_id, "tidak dapat memblokir diri sendiri")
    else
      changeset
    end
  end
end
