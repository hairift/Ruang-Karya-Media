defmodule RuangKarya.Messaging.MessageReaction do
  @moduledoc """
  Reaksi emoji pada pesan.

  Satu pengguna hanya dapat memberi satu reaksi yang sama pada satu pesan.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @emoji_didukung ~w(👍 ❤️ 😄 🎉 👏 🤔)

  schema "message_reactions" do
    field :emoji, :string

    belongs_to :message, RuangKarya.Messaging.Message
    belongs_to :user, RuangKarya.Accounts.User

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def emoji_didukung, do: @emoji_didukung

  def changeset(reaction, attrs) do
    reaction
    |> cast(attrs, [:emoji])
    |> validate_required([:emoji])
    |> validate_inclusion(:emoji, @emoji_didukung, message: "reaksi tidak didukung")
    |> unique_constraint([:message_id, :user_id, :emoji])
  end
end
