defmodule RuangKarya.Messaging.MessageAttachment do
  @moduledoc """
  Lampiran pada pesan: gambar atau dokumen.

  Jalur berkas selalu berupa nama acak; `original_name` hanya dipakai sebagai
  teks yang ditampilkan kepada pengguna.
  """

  use Ecto.Schema
  import Ecto.Changeset

  schema "message_attachments" do
    field :path, :string
    field :thumb_path, :string
    field :content_type, :string
    field :byte_size, :integer
    field :original_name, :string

    belongs_to :message, RuangKarya.Messaging.Message

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(attachment, attrs) do
    attachment
    |> cast(attrs, [:path, :thumb_path, :content_type, :byte_size, :original_name])
    |> validate_required([:path])
  end

  @doc "Mengembalikan `true` bila lampiran adalah gambar."
  def gambar?(%__MODULE__{content_type: tipe}) when is_binary(tipe),
    do: String.starts_with?(tipe, "image/")

  def gambar?(_), do: false

  @doc "Ukuran berkas dalam bentuk yang mudah dibaca."
  def ukuran_terbaca(%__MODULE__{byte_size: nil}), do: ""

  def ukuran_terbaca(%__MODULE__{byte_size: byte}) when byte < 1024, do: "#{byte} B"

  def ukuran_terbaca(%__MODULE__{byte_size: byte}) when byte < 1_048_576,
    do: "#{Float.round(byte / 1024, 1)} KB"

  def ukuran_terbaca(%__MODULE__{byte_size: byte}),
    do: "#{Float.round(byte / 1_048_576, 1)} MB"
end
