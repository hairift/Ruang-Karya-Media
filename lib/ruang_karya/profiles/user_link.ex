defmodule RuangKarya.Profiles.UserLink do
  @moduledoc "Tautan media sosial atau situs pribadi pada profil pengguna."

  use Ecto.Schema
  import Ecto.Changeset

  schema "user_links" do
    field :label, :string
    field :url, :string
    field :position, :integer, default: 0

    belongs_to :user, RuangKarya.Accounts.User

    timestamps(type: :utc_datetime)
  end

  def changeset(link, attrs) do
    link
    |> cast(attrs, [:label, :url, :position])
    |> validate_required([:label, :url], message: "wajib diisi")
    |> validate_length(:label, max: 40, message: "maksimal 40 karakter")
    |> validate_length(:url, max: 300, message: "maksimal 300 karakter")
    |> validate_format(:url, ~r/^https?:\/\/[^\s]+\.[^\s]+$/,
      message: "harus berupa URL lengkap dengan http:// atau https://"
    )
  end
end
