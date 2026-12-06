defmodule RuangKarya.Repo.Migrations.CreatePostTables do
  use Ecto.Migration

  def change do
    create table(:posts) do
      add :user_id, references(:users, on_delete: :delete_all), null: false

      # Jenis postingan: "text", "image", "gallery", "project_update",
      # "showcase", "feedback".
      add :kind, :string, null: false, size: 30, default: "text"
      add :body, :text
      add :category, :string, size: 40
      add :visibility, :string, null: false, size: 20, default: "public"
      add :status, :string, null: false, size: 20, default: "published"

      # Kolom khusus permintaan umpan balik kreatif.
      add :feedback_type, :string, size: 30
      add :feedback_status, :string, size: 20

      add :pinned, :boolean, null: false, default: false
      add :comments_locked, :boolean, null: false, default: false
      add :repost_of_id, :bigint
      add :repost_comment, :text

      # Penghitung denormalisasi agar feed tidak perlu menghitung ulang
      # agregat pada setiap permintaan.
      add :likes_count, :integer, null: false, default: 0
      add :comments_count, :integer, null: false, default: 0
      add :reposts_count, :integer, null: false, default: 0
      add :bookmarks_count, :integer, null: false, default: 0

      add :published_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create index(:posts, [:user_id, :published_at])
    create index(:posts, [:status, :visibility, :published_at])
    create index(:posts, [:category, :published_at])
    create index(:posts, [:kind])
    create index(:posts, [:pinned])
    create index(:posts, [:repost_of_id])

    execute(
      "ALTER TABLE posts MODIFY COLUMN repost_of_id BIGINT UNSIGNED NULL",
      "ALTER TABLE posts MODIFY COLUMN repost_of_id BIGINT NULL"
    )

    execute(
      "ALTER TABLE posts ADD CONSTRAINT posts_repost_of_id_fkey " <>
        "FOREIGN KEY (repost_of_id) REFERENCES posts(id) ON DELETE SET NULL",
      "ALTER TABLE posts DROP FOREIGN KEY posts_repost_of_id_fkey"
    )

    create table(:post_media) do
      add :post_id, references(:posts, on_delete: :delete_all), null: false
      add :path, :string, null: false, size: 255
      add :thumb_path, :string, size: 255
      add :caption, :string, size: 300
      add :alt_text, :string, size: 300
      add :content_type, :string, size: 60
      add :byte_size, :integer
      add :width, :integer
      add :height, :integer
      add :position, :integer, null: false, default: 0

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create index(:post_media, [:post_id, :position])

    create table(:hashtags) do
      add :name, :string, null: false, size: 60
      add :slug, :string, null: false, size: 60
      add :posts_count, :integer, null: false, default: 0

      timestamps(type: :utc_datetime)
    end

    create unique_index(:hashtags, [:slug])
    create index(:hashtags, [:posts_count])

    create table(:post_hashtags) do
      add :post_id, references(:posts, on_delete: :delete_all), null: false
      add :hashtag_id, references(:hashtags, on_delete: :delete_all), null: false
    end

    create unique_index(:post_hashtags, [:post_id, :hashtag_id])
    create index(:post_hashtags, [:hashtag_id])

    create table(:likes) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :post_id, references(:posts, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:likes, [:user_id, :post_id])
    create index(:likes, [:post_id])

    create table(:comments) do
      add :post_id, references(:posts, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :parent_id, :bigint
      add :body, :text, null: false

      # Kedalaman balasan dibatasi di lapisan aplikasi (maksimal 3 tingkat).
      add :depth, :integer, null: false, default: 0
      add :helpful_count, :integer, null: false, default: 0

      timestamps(type: :utc_datetime)
    end

    create index(:comments, [:post_id, :inserted_at])
    create index(:comments, [:parent_id])
    create index(:comments, [:user_id])

    execute(
      "ALTER TABLE comments MODIFY COLUMN parent_id BIGINT UNSIGNED NULL",
      "ALTER TABLE comments MODIFY COLUMN parent_id BIGINT NULL"
    )

    execute(
      "ALTER TABLE comments ADD CONSTRAINT comments_parent_id_fkey " <>
        "FOREIGN KEY (parent_id) REFERENCES comments(id) ON DELETE CASCADE",
      "ALTER TABLE comments DROP FOREIGN KEY comments_parent_id_fkey"
    )

    # Penanda "umpan balik membantu" untuk fitur Creative Feedback.
    create table(:comment_helpfuls) do
      add :comment_id, references(:comments, on_delete: :delete_all), null: false
      add :user_id, references(:users, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:comment_helpfuls, [:comment_id, :user_id])

    create table(:bookmarks) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :post_id, references(:posts, on_delete: :delete_all), null: false

      timestamps(type: :utc_datetime, updated_at: false)
    end

    create unique_index(:bookmarks, [:user_id, :post_id])
    create index(:bookmarks, [:post_id])
  end
end
