defmodule RuangKarya.Profiles.UserSetting do
  @moduledoc """
  Preferensi tampilan dan privasi pengguna.

  Tema disimpan di server agar pilihan pengguna konsisten di semua perangkat,
  sementara atribut pada elemen `html` tetap dipakai untuk mencegah kedipan
  tema saat halaman dimuat.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @themes ~w(system light dark)
  @message_scopes ~w(everyone followers nobody)

  schema "user_settings" do
    field :theme, :string, default: "system"
    field :reduced_motion, :boolean, default: false
    field :show_activity, :boolean, default: true
    field :allow_messages_from, :string, default: "everyone"
    field :email_notifications, :boolean, default: true

    belongs_to :user, RuangKarya.Accounts.User

    timestamps(type: :utc_datetime)
  end

  def opsi_tema, do: @themes
  def opsi_pesan, do: @message_scopes

  def changeset(setting, attrs) do
    setting
    |> cast(attrs, [
      :theme,
      :reduced_motion,
      :show_activity,
      :allow_messages_from,
      :email_notifications
    ])
    |> validate_inclusion(:theme, @themes)
    |> validate_inclusion(:allow_messages_from, @message_scopes)
  end

  @doc "Nilai bawaan untuk pengguna baru."
  def bawaan do
    %{
      theme: "system",
      reduced_motion: false,
      show_activity: true,
      allow_messages_from: "everyone",
      email_notifications: true
    }
  end
end
