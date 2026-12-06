defmodule RuangKarya.Repo.Migrations.CreateUsersAuthTables do
  use Ecto.Migration

  def change do
    create table(:users) do
      add :email, :string, null: false, size: 160
      add :hashed_password, :string
      add :confirmed_at, :utc_datetime

      # Identitas publik pengguna. Username dipakai pada URL profil sehingga
      # harus unik dan tidak dapat diubah tanpa validasi khusus.
      add :username, :string, null: false, size: 30
      add :display_name, :string, null: false, size: 60

      # Peran menentukan akses ke panel moderasi. Nilai yang dipakai:
      # "member", "moderator", "admin".
      add :role, :string, null: false, size: 20, default: "member"

      # Status akun: "active", "suspended", "banned".
      add :status, :string, null: false, size: 20, default: "active"
      add :suspended_until, :utc_datetime

      # Diperbarui berkala saat pengguna aktif untuk keperluan Presence.
      add :last_seen_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create unique_index(:users, [:email])
    create unique_index(:users, [:username])
    create index(:users, [:role])
    create index(:users, [:status])

    create table(:users_tokens) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :token, :binary, null: false, size: 32
      add :context, :string, null: false
      add :sent_to, :string
      add :authenticated_at, :utc_datetime

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:users_tokens, [:user_id])
    create unique_index(:users_tokens, [:context, :token])
  end
end
