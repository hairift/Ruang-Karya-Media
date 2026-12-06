defmodule RuangKarya.Posts.Post do
  @moduledoc """
  Postingan pada ruang karya.

  Satu tabel menampung beberapa jenis konten: teks, gambar, galeri, pembaruan
  proyek, pameran karya, dan permintaan umpan balik. Kolom khusus umpan balik
  hanya diisi ketika `kind` bernilai `"feedback"`.
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias RuangKarya.Kategori

  @jenis ~w(text image gallery project_update showcase feedback)
  @visibilitas ~w(public followers private)
  @status ~w(draft published)
  @jenis_umpan_balik ~w(general ui_ux code design photography suggestions)
  @status_umpan_balik ~w(open resolved)

  schema "posts" do
    field :kind, :string, default: "text"
    field :body, :string
    field :category, :string
    field :visibility, :string, default: "public"
    field :status, :string, default: "published"
    field :feedback_type, :string
    field :feedback_status, :string
    field :pinned, :boolean, default: false
    field :comments_locked, :boolean, default: false
    field :repost_comment, :string
    field :likes_count, :integer, default: 0
    field :comments_count, :integer, default: 0
    field :reposts_count, :integer, default: 0
    field :bookmarks_count, :integer, default: 0
    field :published_at, :utc_datetime

    belongs_to :user, RuangKarya.Accounts.User
    belongs_to :repost_of, __MODULE__

    has_many :media, RuangKarya.Posts.PostMedia, foreign_key: :post_id
    has_many :comments, RuangKarya.Posts.Comment, foreign_key: :post_id

    many_to_many :hashtags, RuangKarya.Posts.Hashtag,
      join_through: "post_hashtags",
      on_replace: :delete

    timestamps(type: :utc_datetime)
  end

  def jenis, do: @jenis
  def visibilitas, do: @visibilitas
  def status, do: @status
  def jenis_umpan_balik, do: @jenis_umpan_balik
  def status_umpan_balik, do: @status_umpan_balik

  @doc "Label Bahasa Indonesia untuk jenis postingan."
  def label_jenis("text"), do: "Teks"
  def label_jenis("image"), do: "Gambar"
  def label_jenis("gallery"), do: "Galeri"
  def label_jenis("project_update"), do: "Pembaruan Proyek"
  def label_jenis("showcase"), do: "Pameran Karya"
  def label_jenis("feedback"), do: "Permintaan Umpan Balik"
  def label_jenis(_), do: "Postingan"

  @doc "Label Bahasa Indonesia untuk jenis umpan balik."
  def label_umpan_balik("general"), do: "Umpan Balik Umum"
  def label_umpan_balik("ui_ux"), do: "Review UI/UX"
  def label_umpan_balik("code"), do: "Review Kode"
  def label_umpan_balik("design"), do: "Kritik Desain"
  def label_umpan_balik("photography"), do: "Review Fotografi"
  def label_umpan_balik("suggestions"), do: "Saran Kreatif"
  def label_umpan_balik(_), do: "Umpan Balik"

  @doc "Pilihan jenis umpan balik untuk formulir."
  def opsi_umpan_balik do
    Enum.map(@jenis_umpan_balik, &{label_umpan_balik(&1), &1})
  end

  @doc "Pilihan visibilitas untuk formulir."
  def opsi_visibilitas do
    [{"Publik", "public"}, {"Hanya pengikut", "followers"}, {"Hanya saya", "private"}]
  end

  @doc "Changeset untuk membuat atau memperbarui postingan."
  def changeset(post, attrs) do
    post
    |> cast(attrs, [
      :body,
      :kind,
      :category,
      :visibility,
      :status,
      :feedback_type,
      :feedback_status,
      :comments_locked,
      :repost_comment
    ])
    |> update_change(:body, fn
      nil -> nil
      body -> String.trim(body)
    end)
    |> validate_inclusion(:kind, @jenis)
    |> validate_inclusion(:visibility, @visibilitas)
    |> validate_inclusion(:status, @status)
    |> validate_category()
    |> validate_body()
    |> validate_feedback()
  end

  defp validate_category(changeset) do
    case get_field(changeset, :category) do
      nil ->
        changeset

      "" ->
        put_change(changeset, :category, nil)

      slug ->
        if Kategori.valid?(slug),
          do: changeset,
          else: add_error(changeset, :category, "tidak dikenal")
    end
  end

  defp validate_body(changeset) do
    kind = get_field(changeset, :kind)
    body = get_field(changeset, :body)

    cond do
      kind == "text" and blank?(body) ->
        add_error(changeset, :body, "wajib diisi untuk postingan teks")

      blank?(body) ->
        changeset

      true ->
        validate_length(changeset, :body, max: 5000, message: "maksimal 5000 karakter")
    end
  end

  defp validate_feedback(changeset) do
    if get_field(changeset, :kind) == "feedback" do
      changeset
      |> validate_required([:feedback_type], message: "pilih jenis umpan balik")
      |> validate_inclusion(:feedback_type, @jenis_umpan_balik)
      |> put_default(:feedback_status, "open")
    else
      changeset
      |> put_change(:feedback_type, nil)
      |> put_change(:feedback_status, nil)
    end
  end

  defp put_default(changeset, field, value) do
    if get_field(changeset, field), do: changeset, else: put_change(changeset, field, value)
  end

  defp blank?(nil), do: true
  defp blank?(value), do: String.trim(value) == ""

  @doc "Changeset untuk menandai atau melepas pin postingan."
  def pin_changeset(post, pinned) do
    change(post, pinned: pinned)
  end

  @doc """
  Changeset khusus repost.

  Repost tidak mewajibkan isi teks, karena pengguna boleh membagikan ulang
  tanpa komentar tambahan.
  """
  def repost_changeset(post, attrs) do
    post
    |> cast(attrs, [:body, :repost_comment])
    |> update_change(:body, fn
      nil -> nil
      body -> String.trim(body)
    end)
    |> validate_length(:body, max: 500, message: "komentar repost maksimal 500 karakter")
  end
end
