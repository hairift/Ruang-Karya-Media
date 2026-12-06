defmodule RuangKarya.Profiles.Profile do
  @moduledoc """
  Profil publik pengguna.

  Dipisahkan dari tabel `users` agar data identitas publik dapat diubah tanpa
  menyentuh kredensial, dan agar tabel kredensial tetap kecil.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @availability_options ~w(open_to_work open_to_collab not_available)

  schema "profiles" do
    field :headline, :string
    field :bio, :string
    field :location, :string
    field :website, :string
    field :expertise, :string
    field :availability, :string
    field :avatar_path, :string
    field :cover_path, :string
    field :is_private, :boolean, default: false

    belongs_to :user, RuangKarya.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @doc "Daftar pilihan status ketersediaan yang didukung."
  def opsi_ketersediaan, do: @availability_options

  @doc "Changeset untuk memperbarui profil."
  def changeset(profile, attrs) do
    profile
    |> cast(attrs, [
      :headline,
      :bio,
      :location,
      :website,
      :expertise,
      :availability,
      :is_private
    ])
    |> validate_length(:headline, max: 140, message: "maksimal 140 karakter")
    |> validate_length(:bio, max: 1000, message: "maksimal 1000 karakter")
    |> validate_length(:location, max: 100, message: "maksimal 100 karakter")
    |> validate_length(:expertise, max: 120, message: "maksimal 120 karakter")
    |> validate_inclusion(:availability, @availability_options ++ [nil])
    |> validate_website()
  end

  defp validate_website(changeset) do
    case get_change(changeset, :website) do
      nil ->
        changeset

      "" ->
        changeset

      _url ->
        validate_format(changeset, :website, ~r/^https?:\/\/[^\s]+\.[^\s]+$/,
          message: "harus berupa URL lengkap dengan http:// atau https://"
        )
    end
  end
end
