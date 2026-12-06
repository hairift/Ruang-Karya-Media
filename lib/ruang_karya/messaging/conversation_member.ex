defmodule RuangKarya.Messaging.ConversationMember do
  @moduledoc """
  Keanggotaan pengguna pada percakapan.

  `last_read_at` dipakai untuk menghitung jumlah pesan belum dibaca tanpa
  memerlukan tabel tambahan.
  """

  use Ecto.Schema
  import Ecto.Changeset

  schema "conversation_members" do
    field :last_read_at, :utc_datetime
    field :is_muted, :boolean, default: false

    belongs_to :conversation, RuangKarya.Messaging.Conversation
    belongs_to :user, RuangKarya.Accounts.User

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(member, attrs) do
    member
    |> cast(attrs, [:last_read_at, :is_muted])
    |> unique_constraint([:conversation_id, :user_id])
  end
end
