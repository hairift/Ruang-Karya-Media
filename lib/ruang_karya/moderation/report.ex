defmodule RuangKarya.Moderation.Report do
  @moduledoc """
  Laporan pelanggaran yang dikirim pengguna.

  Laporan menyimpan sasaran secara polimorfik melalui `subject_type` dan
  `subject_id` agar satu alur penanganan dapat menangani berbagai jenis konten.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @sasaran ~w(user post comment message project)
  @alasan ~w(spam harassment hate_speech misinformation copyright impersonation other)
  @status ~w(open reviewing resolved dismissed)

  schema "reports" do
    field :subject_type, :string
    field :subject_id, :integer
    field :reason, :string
    field :details, :string
    field :status, :string, default: "open"
    field :resolved_at, :utc_datetime
    field :resolution_note, :string

    belongs_to :reporter, RuangKarya.Accounts.User
    belongs_to :resolved_by, RuangKarya.Accounts.User

    timestamps(type: :utc_datetime)
  end

  def sasaran, do: @sasaran
  def alasan, do: @alasan
  def status, do: @status

  def label_alasan("spam"), do: "Spam atau promosi berlebihan"
  def label_alasan("harassment"), do: "Pelecehan atau intimidasi"
  def label_alasan("hate_speech"), do: "Ujaran kebencian"
  def label_alasan("misinformation"), do: "Informasi menyesatkan"
  def label_alasan("copyright"), do: "Pelanggaran hak cipta"
  def label_alasan("impersonation"), do: "Peniruan identitas"
  def label_alasan(_), do: "Alasan lain"

  def opsi_alasan, do: Enum.map(@alasan, &{label_alasan(&1), &1})

  def label_status("open"), do: "Baru"
  def label_status("reviewing"), do: "Ditinjau"
  def label_status("resolved"), do: "Selesai"
  def label_status("dismissed"), do: "Diabaikan"
  def label_status(_), do: "Tidak diketahui"

  def kelas_status("open"), do: "rk-badge-danger"
  def kelas_status("reviewing"), do: "rk-badge-warning"
  def kelas_status("resolved"), do: "rk-badge-sage"
  def kelas_status(_), do: "rk-badge-neutral"

  def changeset(report, attrs) do
    report
    |> cast(attrs, [:subject_type, :subject_id, :reason, :details])
    |> validate_required([:subject_type, :subject_id, :reason], message: "wajib diisi")
    |> validate_inclusion(:subject_type, @sasaran)
    |> validate_inclusion(:reason, @alasan)
    |> validate_length(:details, max: 2000, message: "maksimal 2000 karakter")
  end

  def resolusi_changeset(report, attrs) do
    report
    |> cast(attrs, [:status, :resolution_note])
    |> validate_required([:status])
    |> validate_inclusion(:status, @status)
    |> validate_length(:resolution_note, max: 2000)
  end
end
