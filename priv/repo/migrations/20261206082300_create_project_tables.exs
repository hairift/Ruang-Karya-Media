defmodule RuangKarya.Repo.Migrations.CreateProjectTables do
  use Ecto.Migration

  def change do
    create table(:projects) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :title, :string, null: false, size: 140
      add :slug, :string, null: false, size: 160
      add :summary, :string, size: 300
      add :description, :text
      add :category, :string, size: 40

      # Status: "planning", "in_progress", "completed", "on_hold",
      # "looking_for_collaborators".
      add :status, :string, null: false, size: 40, default: "planning"

      add :cover_path, :string, size: 255
      add :thumb_path, :string, size: 255
      add :project_url, :string, size: 300
      add :github_url, :string, size: 300
      add :demo_url, :string, size: 300

      # Daftar teknologi dan alat dipisahkan koma agar mudah ditampilkan dan
      # dicari tanpa tabel tambahan.
      add :technologies, :string, size: 300
      add :tools, :string, size: 300

      add :started_on, :date
      add :ended_on, :date
      add :is_public, :boolean, null: false, default: true
      add :featured, :boolean, null: false, default: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:projects, [:slug])
    create index(:projects, [:user_id])
    create index(:projects, [:status, :is_public])
    create index(:projects, [:category])
    create index(:projects, [:featured])

    create table(:project_media) do
      add :project_id, references(:projects, on_delete: :delete_all), null: false
      add :path, :string, null: false, size: 255
      add :thumb_path, :string, size: 255
      add :caption, :string, size: 300
      add :alt_text, :string, size: 300
      add :position, :integer, null: false, default: 0

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:project_media, [:project_id, :position])

    create table(:project_members) do
      add :project_id, references(:projects, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      # Peran: "owner", "maintainer", "contributor".
      add :role, :string, null: false, size: 20, default: "contributor"

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:project_members, [:project_id, :user_id])
    create index(:project_members, [:user_id])

    create table(:project_milestones) do
      add :project_id, references(:projects, on_delete: :delete_all), null: false
      add :title, :string, null: false, size: 140
      add :description, :text
      add :due_on, :date
      add :completed_at, :utc_datetime
      add :position, :integer, null: false, default: 0

      timestamps(type: :utc_datetime)
    end

    create index(:project_milestones, [:project_id, :position])

    create table(:project_updates) do
      add :project_id, references(:projects, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :body, :text, null: false

      timestamps(type: :utc_datetime)
    end

    create index(:project_updates, [:project_id, :inserted_at])
  end
end
