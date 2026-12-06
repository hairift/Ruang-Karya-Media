defmodule RuangKarya.Notifications.NotificationPreference do
  @moduledoc """
  Preferensi notifikasi per jenis.

  Baris dibuat otomatis saat pengguna mendaftar sehingga antarmuka selalu
  memiliki nilai awal yang jelas.
  """

  use Ecto.Schema
  import Ecto.Changeset

  schema "notification_preferences" do
    field :type, :string
    field :in_app, :boolean, default: true
    field :email, :boolean, default: false

    belongs_to :user, RuangKarya.Accounts.User

    timestamps(type: :utc_datetime)
  end

  def changeset(preference, attrs) do
    preference
    |> cast(attrs, [:type, :in_app, :email])
    |> validate_required([:type])
    |> unique_constraint([:user_id, :type])
  end
end
