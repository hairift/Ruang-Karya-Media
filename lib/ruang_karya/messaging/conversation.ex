defmodule RuangKarya.Messaging.Conversation do
  @moduledoc """
  Percakapan antara dua pengguna atau lebih.

  Percakapan satu lawan satu disimpan dengan `is_group: false` dan tanpa judul,
  sedangkan percakapan grup memakai judul yang dapat diubah anggotanya.
  """

  use Ecto.Schema
  import Ecto.Changeset

  schema "conversations" do
    field :is_group, :boolean, default: false
    field :title, :string
    field :last_message_at, :utc_datetime

    belongs_to :created_by, RuangKarya.Accounts.User

    has_many :members, RuangKarya.Messaging.ConversationMember, foreign_key: :conversation_id
    has_many :messages, RuangKarya.Messaging.Message, foreign_key: :conversation_id

    timestamps(type: :utc_datetime)
  end

  def changeset(conversation, attrs) do
    conversation
    |> cast(attrs, [:is_group, :title])
    |> update_change(:title, &String.trim/1)
    |> validate_length(:title, max: 120, message: "maksimal 120 karakter")
    |> validate_required_if_group()
  end

  defp validate_required_if_group(changeset) do
    if get_field(changeset, :is_group) do
      validate_required(changeset, [:title], message: "wajib diisi untuk percakapan grup")
    else
      changeset
    end
  end
end
