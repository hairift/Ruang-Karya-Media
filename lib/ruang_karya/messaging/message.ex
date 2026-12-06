defmodule RuangKarya.Messaging.Message do
  @moduledoc """
  Pesan dalam sebuah percakapan.

  Pesan yang dihapus tidak dihilangkan dari database agar urutan percakapan dan
  balasan tetap utuh; isinya dikosongkan dan `deleted_at` diisi.
  """

  use Ecto.Schema
  import Ecto.Changeset

  schema "messages" do
    field :body, :string
    field :deleted_at, :utc_datetime

    belongs_to :conversation, RuangKarya.Messaging.Conversation
    belongs_to :user, RuangKarya.Accounts.User
    belongs_to :reply_to, __MODULE__

    has_many :attachments, RuangKarya.Messaging.MessageAttachment, foreign_key: :message_id
    has_many :reactions, RuangKarya.Messaging.MessageReaction, foreign_key: :message_id

    timestamps(type: :utc_datetime)
  end

  def changeset(message, attrs) do
    message
    |> cast(attrs, [:body, :reply_to_id])
    |> update_change(:body, fn
      nil -> nil
      body -> String.trim(body)
    end)
    |> validate_length(:body, max: 4000, message: "maksimal 4000 karakter")
  end

  @doc """
  Memeriksa apakah pesan memiliki isi yang dapat dikirim.

  Pesan dianggap sah bila memiliki teks atau setidaknya satu lampiran.
  Pemeriksaan dilakukan di context karena lampiran baru tersedia setelah
  diunggah.
  """
  def berisi?(body, jumlah_lampiran) do
    (is_binary(body) and String.trim(body) != "") or jumlah_lampiran > 0
  end

  @doc "Menandai pesan sebagai terhapus tanpa menghilangkan barisnya."
  def hapus_changeset(message) do
    change(message, body: nil, deleted_at: DateTime.utc_now(:second))
  end
end
