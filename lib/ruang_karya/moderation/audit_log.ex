defmodule RuangKarya.Moderation.AuditLog do
  @moduledoc """
  Jejak audit untuk tindakan administratif.

  Setiap entri mencatat pelaku, aksi, sasaran, dan metadata pendukung agar
  tindakan pengurus dapat ditelusuri kembali.
  """

  use Ecto.Schema
  import Ecto.Changeset

  schema "audit_logs" do
    field :action, :string
    field :target_type, :string
    field :target_id, :integer
    field :metadata, :map

    belongs_to :actor, RuangKarya.Accounts.User

    timestamps(type: :utc_datetime, updated_at: false)
  end

  def changeset(log, attrs) do
    log
    |> cast(attrs, [:action, :target_type, :target_id, :metadata])
    |> validate_required([:action])
    |> validate_length(:action, max: 60)
  end
end
