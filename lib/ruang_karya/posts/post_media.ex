defmodule RuangKarya.Posts.PostMedia do
  @moduledoc """
  Lampiran gambar pada postingan.

  Berkas gambar disimpan di penyimpanan berkas, bukan di database. Tabel ini
  hanya menyimpan metadata dan referensi lokasi berkas.
  """

  use Ecto.Schema
  import Ecto.Changeset

  schema "post_media" do
    field :path, :string
    field :thumb_path, :string
    field :caption, :string
    field :alt_text, :string
    field :content_type, :string
    field :byte_size, :integer
    field :width, :integer
    field :height, :integer
    field :position, :integer, default: 0

    belongs_to :post, RuangKarya.Posts.Post

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(media, attrs) do
    media
    |> cast(attrs, [
      :path,
      :thumb_path,
      :caption,
      :alt_text,
      :content_type,
      :byte_size,
      :width,
      :height,
      :position
    ])
    |> validate_required([:path], message: "berkas tidak valid")
    |> validate_length(:caption, max: 300, message: "maksimal 300 karakter")
    |> validate_length(:alt_text, max: 300, message: "maksimal 300 karakter")
  end
end
