defmodule RuangKarya.Repo.Migrations.CreateCollaborationTables do
  use Ecto.Migration

  def change do
    create table(:collaboration_opportunities) do
      add :project_id, references(:projects, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :title, :string, null: false, size: 140
      add :description, :text
      add :role_title, :string, size: 100
      add :skills_needed, :string, size: 300
      add :commitment, :string, size: 100
      add :deadline, :date
      # Status: "open", "closed".
      add :status, :string, null: false, size: 20, default: "open"

      timestamps(type: :utc_datetime)
    end

    create index(:collaboration_opportunities, [:status, :inserted_at])
    create index(:collaboration_opportunities, [:project_id])
    create index(:collaboration_opportunities, [:user_id])

    create table(:collaboration_requests) do
      add :opportunity_id,
          references(:collaboration_opportunities, on_delete: :delete_all),
          null: false

      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :message, :text
      # Status: "pending", "accepted", "rejected", "cancelled".
      add :status, :string, null: false, size: 20, default: "pending"
      add :decided_at, :utc_datetime
      add :decided_by_id, references(:users, on_delete: :nilify_all)

      timestamps(type: :utc_datetime)
    end

    create unique_index(:collaboration_requests, [:opportunity_id, :user_id])
    create index(:collaboration_requests, [:user_id, :status])
  end
end
