defmodule RuangKarya.Repo.Migrations.CreateModerationTables do
  use Ecto.Migration

  def change do
    create table(:reports) do
      add :reporter_id, references(:users, on_delete: :delete_all), null: false
      # Jenis sasaran: "user", "post", "comment", "message", "project".
      add :subject_type, :string, null: false, size: 30
      add :subject_id, :bigint, null: false
      add :reason, :string, null: false, size: 60
      add :details, :text
      # Status: "open", "reviewing", "resolved", "dismissed".
      add :status, :string, null: false, size: 20, default: "open"
      add :resolved_by_id, references(:users, on_delete: :nilify_all)
      add :resolved_at, :utc_datetime
      add :resolution_note, :text

      timestamps(type: :utc_datetime)
    end

    create index(:reports, [:status, :inserted_at])
    create index(:reports, [:subject_type, :subject_id])
    create index(:reports, [:reporter_id])

    create table(:moderation_actions) do
      add :moderator_id, references(:users, on_delete: :nilify_all)
      add :target_user_id, references(:users, on_delete: :delete_all), null: false
      # Aksi: "warn", "restrict", "suspend", "ban", "reinstate".
      add :action, :string, null: false, size: 30
      add :reason, :text
      add :expires_at, :utc_datetime

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:moderation_actions, [:target_user_id, :inserted_at])

    create table(:audit_logs) do
      add :actor_id, references(:users, on_delete: :nilify_all)
      add :action, :string, null: false, size: 60
      add :target_type, :string, size: 30
      add :target_id, :bigint
      add :metadata, :map

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:audit_logs, [:inserted_at])
    create index(:audit_logs, [:actor_id])
    create index(:audit_logs, [:target_type, :target_id])
  end
end
