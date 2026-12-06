defmodule RuangKarya.Social.Mute do
  @moduledoc """
  Penyembunyian aktivitas pengguna tanpa memutus relasi mengikuti.

  Berbeda dengan blokir, mute tidak diketahui oleh pengguna yang dimute.
  """

  use Ecto.Schema
  import Ecto.Changeset

  schema "mutes" do
    belongs_to :user, RuangKarya.Accounts.User
    belongs_to :muted, RuangKarya.Accounts.User

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(mute, attrs) do
    mute
    |> cast(attrs, [:user_id, :muted_id])
    |> validate_required([:user_id, :muted_id])
    |> foreign_key_constraint(:muted_id)
    |> unique_constraint([:user_id, :muted_id], message: "pengguna ini sudah dibisukan")
    |> cegah_membisukan_diri_sendiri()
  end

  defp cegah_membisukan_diri_sendiri(changeset) do
    if get_field(changeset, :user_id) == get_field(changeset, :muted_id) do
      add_error(changeset, :muted_id, "tidak dapat membisukan diri sendiri")
    else
      changeset
    end
  end
end
