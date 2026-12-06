defmodule RuangKarya.Notifications.Notification do
  @moduledoc """
  Notifikasi dalam aplikasi.

  Kombinasi penerima, jenis, pelaku, dan sasaran dijaga unik pada tingkat
  database sehingga event realtime yang terkirim berulang tidak menghasilkan
  notifikasi ganda.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @jenis ~w(
    new_follower post_liked new_comment comment_reply mention new_message
    collaboration_invitation collaboration_accepted project_update moderation_action
  )

  schema "notifications" do
    field :type, :string
    field :subject_type, :string
    field :subject_id, :integer
    field :data, :map
    field :read_at, :utc_datetime

    belongs_to :user, RuangKarya.Accounts.User
    belongs_to :actor, RuangKarya.Accounts.User

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def jenis, do: @jenis

  def changeset(notification, attrs) do
    notification
    |> cast(attrs, [:type, :subject_type, :subject_id, :data])
    |> validate_required([:type])
    |> validate_inclusion(:type, @jenis)
    |> unique_constraint([:user_id, :type, :actor_id, :subject_type, :subject_id],
      name: :notifications_unique_event_index,
      message: "notifikasi serupa sudah ada"
    )
  end

  @doc "Judul singkat notifikasi untuk ditampilkan pada daftar."
  def judul(%__MODULE__{type: "new_follower"}), do: "mengikuti Anda"
  def judul(%__MODULE__{type: "post_liked"}), do: "menyukai postingan Anda"
  def judul(%__MODULE__{type: "new_comment"}), do: "mengomentari postingan Anda"
  def judul(%__MODULE__{type: "comment_reply"}), do: "membalas komentar Anda"
  def judul(%__MODULE__{type: "mention"}), do: "menyebut Anda"
  def judul(%__MODULE__{type: "new_message"}), do: "mengirim pesan baru"
  def judul(%__MODULE__{type: "collaboration_invitation"}), do: "mengirim lamaran kolaborasi"
  def judul(%__MODULE__{type: "collaboration_accepted"}), do: "menerima lamaran kolaborasi Anda"
  def judul(%__MODULE__{type: "project_update"}), do: "memperbarui proyek"
  def judul(%__MODULE__{type: "moderation_action"}), do: "tindakan moderasi pada akun Anda"
  def judul(_), do: "aktivitas baru"

  @doc """
  Label jenis notifikasi berdasarkan kode jenisnya.

  Dipakai pada halaman preferensi, tempat yang tersedia hanyalah kode jenis,
  bukan struct notifikasi.
  """
  def label_jenis(jenis) when is_binary(jenis), do: judul(%__MODULE__{type: jenis})
  def label_jenis(_), do: judul(nil)

  @doc "Nama ikon yang mewakili jenis notifikasi."
  def ikon(%__MODULE__{type: "new_follower"}), do: "user-plus"
  def ikon(%__MODULE__{type: "post_liked"}), do: "heart"
  def ikon(%__MODULE__{type: "new_comment"}), do: "message-circle"
  def ikon(%__MODULE__{type: "comment_reply"}), do: "reply"
  def ikon(%__MODULE__{type: "mention"}), do: "at-sign"
  def ikon(%__MODULE__{type: "new_message"}), do: "mail"
  def ikon(%__MODULE__{type: "collaboration_invitation"}), do: "handshake"
  def ikon(%__MODULE__{type: "collaboration_accepted"}), do: "check-check"
  def ikon(%__MODULE__{type: "project_update"}), do: "folder-open"
  def ikon(%__MODULE__{type: "moderation_action"}), do: "shield"
  def ikon(_), do: "bell"
end
