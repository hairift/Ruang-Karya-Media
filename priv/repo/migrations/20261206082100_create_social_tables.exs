defmodule RuangKarya.Repo.Migrations.CreateSocialTables do
  use Ecto.Migration

  def change do
    # Relasi mengikuti. Kunci utama gabungan mencegah duplikasi data.
    create table(:follows) do
      add :follower_id, references(:users, on_delete: :delete_all), null: false
      add :following_id, references(:users, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:follows, [:follower_id, :following_id])
    create index(:follows, [:following_id])

    # Pemblokiran berlaku dua arah pada lapisan aplikasi: konten pengguna yang
    # diblokir disembunyikan, dan pengguna yang memblokir tidak dapat diikuti.
    create table(:blocks) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :blocked_id, references(:users, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:blocks, [:user_id, :blocked_id])
    create index(:blocks, [:blocked_id])

    # Mute bersifat satu arah dan tidak terlihat oleh pengguna yang dimute.
    create table(:mutes) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :muted_id, references(:users, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:mutes, [:user_id, :muted_id])
    create index(:mutes, [:muted_id])
  end
end
