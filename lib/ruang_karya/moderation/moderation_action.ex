defmodule RuangKarya.Moderation.ModerationAction do
  @moduledoc """
  Catatan tindakan moderasi terhadap pengguna.

  Riwayat tindakan disimpan permanen sebagai bagian dari transparansi moderasi.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @aksi ~w(warn restrict suspend ban reinstate)

  schema "moderation_actions" do
    field :action, :string
    field :reason, :string
    field :expires_at, :utc_datetime

    belongs_to :moderator, RuangKarya.Accounts.User
    belongs_to :target_user, RuangKarya.Accounts.User

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def aksi, do: @aksi

  def label_aksi("warn"), do: "Peringatan"
  def label_aksi("restrict"), do: "Pembatasan"
  def label_aksi("suspend"), do: "Penangguhan"
  def label_aksi("ban"), do: "Pemblokiran Permanen"
  def label_aksi("reinstate"), do: "Pemulihan Akun"
  def label_aksi(_), do: "Tindakan"

  def opsi_aksi, do: Enum.map(@aksi, &{label_aksi(&1), &1})

  def changeset(action, attrs) do
    action
    |> cast(attrs, [:action, :reason, :expires_at])
    |> validate_required([:action, :reason], message: "wajib diisi")
    |> validate_inclusion(:action, @aksi)
    |> validate_length(:reason, max: 1000, message: "maksimal 1000 karakter")
  end
end
