defmodule RuangKarya.Repo.Migrations.CreateNotificationTables do
  use Ecto.Migration

  def change do
    create table(:notifications) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :actor_id, references(:users, on_delete: :nilify_all)

      # Jenis: "new_follower", "post_liked", "new_comment", "comment_reply",
      # "mention", "new_message", "collaboration_invitation",
      # "collaboration_accepted", "project_update", "moderation_action".
      add :type, :string, null: false, size: 40

      add :subject_type, :string, size: 30
      add :subject_id, :bigint
      add :data, :map
      add :read_at, :utc_datetime

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:notifications, [:user_id, :inserted_at])
    create index(:notifications, [:user_id, :read_at])
    create index(:notifications, [:subject_type, :subject_id])

    # Kunci idempotensi untuk mencegah notifikasi ganda dari event berulang.
    create unique_index(:notifications, [:user_id, :type, :actor_id, :subject_type, :subject_id],
             name: :notifications_unique_event_index
           )
  end
end
