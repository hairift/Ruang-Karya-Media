defmodule RuangKarya.Collaborations.Request do
  @moduledoc "Lamaran pengguna terhadap sebuah peluang kolaborasi."

  use Ecto.Schema
  import Ecto.Changeset

  @status ~w(pending accepted rejected cancelled)

  schema "collaboration_requests" do
    field :message, :string
    field :status, :string, default: "pending"
    field :decided_at, :utc_datetime

    belongs_to :opportunity, RuangKarya.Collaborations.Opportunity
    belongs_to :user, RuangKarya.Accounts.User
    belongs_to :decided_by, RuangKarya.Accounts.User

    timestamps(type: :utc_datetime)
  end

  def status, do: @status

  def label_status("pending"), do: "Menunggu"
  def label_status("accepted"), do: "Diterima"
  def label_status("rejected"), do: "Ditolak"
  def label_status("cancelled"), do: "Dibatalkan"
  def label_status(_), do: "Tidak diketahui"

  def kelas_status("accepted"), do: "rk-badge-sage"
  def kelas_status("pending"), do: "rk-badge-clay"
  def kelas_status("rejected"), do: "rk-badge-danger"
  def kelas_status(_), do: "rk-badge-neutral"

  def changeset(request, attrs) do
    request
    |> cast(attrs, [:message])
    |> update_change(:message, &String.trim/1)
    |> validate_length(:message, max: 1000, message: "maksimal 1000 karakter")
  end
end
