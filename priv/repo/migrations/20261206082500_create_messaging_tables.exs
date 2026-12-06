defmodule RuangKarya.Repo.Migrations.CreateMessagingTables do
  use Ecto.Migration

  def change do
    create table(:conversations) do
      add :is_group, :boolean, null: false, default: false
      add :title, :string, size: 120
      add :created_by_id, references(:users, on_delete: :nilify_all)
      add :last_message_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create index(:conversations, [:last_message_at])

    create table(:conversation_members) do
      add :conversation_id, references(:conversations, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :last_read_at, :utc_datetime
      add :is_muted, :boolean, null: false, default: false

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:conversation_members, [:conversation_id, :user_id])
    create index(:conversation_members, [:user_id])

    create table(:messages) do
      add :conversation_id, references(:conversations, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :body, :text
      add :reply_to_id, :bigint
      add :deleted_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create index(:messages, [:conversation_id, :id])
    create index(:messages, [:user_id])

    execute(
      "ALTER TABLE messages MODIFY COLUMN reply_to_id BIGINT UNSIGNED NULL",
      "ALTER TABLE messages MODIFY COLUMN reply_to_id BIGINT NULL"
    )

    execute(
      "ALTER TABLE messages ADD CONSTRAINT messages_reply_to_id_fkey " <>
        "FOREIGN KEY (reply_to_id) REFERENCES messages(id) ON DELETE SET NULL",
      "ALTER TABLE messages DROP FOREIGN KEY messages_reply_to_id_fkey"
    )

    create table(:message_attachments) do
      add :message_id, references(:messages, on_delete: :delete_all), null: false
      add :path, :string, null: false, size: 255
      add :thumb_path, :string, size: 255
      add :content_type, :string, size: 60
      add :byte_size, :integer

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:message_attachments, [:message_id])

    create table(:message_reactions) do
      add :message_id, references(:messages, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :emoji, :string, null: false, size: 16

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:message_reactions, [:message_id, :user_id, :emoji])
  end
end
