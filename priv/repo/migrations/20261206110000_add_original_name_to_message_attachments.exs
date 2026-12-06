defmodule RuangKarya.Repo.Migrations.AddOriginalNameToMessageAttachments do
  @moduledoc """
  Menambahkan nama asli berkas pada lampiran pesan.

  Sebelumnya hanya jalur acak yang disimpan, sehingga lampiran dokumen tidak
  dapat ditampilkan dengan nama yang dikenali pengirim. Kolom ini hanya berisi
  teks untuk ditampilkan; jalur berkas tetap memakai nama acak.
  """

  use Ecto.Migration

  def change do
    alter table(:message_attachments) do
      add :original_name, :string, size: 160
    end
  end
end
