defmodule RuangKarya.Repo.Migrations.CreateProfileTables do
  use Ecto.Migration

  def change do
    create table(:profiles) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :headline, :string, size: 140
      add :bio, :text
      add :location, :string, size: 100
      add :website, :string, size: 200
      add :expertise, :string, size: 120
      add :availability, :string, size: 30
      add :avatar_path, :string, size: 255
      add :cover_path, :string, size: 255
      add :is_private, :boolean, null: false, default: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:profiles, [:user_id])

    create table(:user_links) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :label, :string, null: false, size: 40
      add :url, :string, null: false, size: 300
      add :position, :integer, null: false, default: 0

      timestamps(type: :utc_datetime)
    end

    create index(:user_links, [:user_id, :position])

    create table(:user_skills) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :name, :string, null: false, size: 50
      add :position, :integer, null: false, default: 0

      timestamps(type: :utc_datetime)
    end

    create index(:user_skills, [:user_id, :position])
    create unique_index(:user_skills, [:user_id, :name])
    create index(:user_skills, [:name])

    create table(:user_settings) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :theme, :string, null: false, size: 20, default: "system"
      add :reduced_motion, :boolean, null: false, default: false
      add :show_activity, :boolean, null: false, default: true
      add :allow_messages_from, :string, null: false, size: 20, default: "everyone"
      add :email_notifications, :boolean, null: false, default: true

      timestamps(type: :utc_datetime)
    end

    create unique_index(:user_settings, [:user_id])

    create table(:notification_preferences) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :type, :string, null: false, size: 40
      add :in_app, :boolean, null: false, default: true
      add :email, :boolean, null: false, default: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:notification_preferences, [:user_id, :type])
  end
end
