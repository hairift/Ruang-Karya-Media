defmodule RuangKarya.Messaging.MessageAttachment do
  @moduledoc "Lampiran gambar pada pesan."

  use Ecto.Schema
  import Ecto.Changeset

  schema "message_attachments" do
    field :path, :string
    field :thumb_path, :string
    field :content_type, :string
    field :byte_size, :integer

    belongs_to :message, RuangKarya.Messaging.Message

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(attachment, attrs) do
    attachment
    |> cast(attrs, [:path, :thumb_path, :content_type, :byte_size])
    |> validate_required([:path])
  end
end
