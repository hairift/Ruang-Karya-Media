defmodule RuangKarya.PostsFixtures do
  @moduledoc """
  Pembantu pengujian untuk postingan dan komentar.
  """

  alias RuangKarya.Posts

  @doc "Membuat postingan teks yang sudah terbit."
  def post_fixture(user, attrs \\ %{}) do
    attrs =
      Enum.into(attrs, %{
        body: "Catatan proses desain antarmuka #{System.unique_integer([:positive])}.",
        kind: "text",
        status: "published",
        visibility: "public"
      })

    {:ok, post} = Posts.create_post(user, attrs)
    post
  end

  @doc "Membuat draf postingan."
  def draft_fixture(user, attrs \\ %{}) do
    post_fixture(user, Enum.into(attrs, %{status: "draft"}))
  end

  @doc "Membuat postingan berjenis permintaan umpan balik."
  def feedback_fixture(user, attrs \\ %{}) do
    post_fixture(
      user,
      Enum.into(attrs, %{kind: "feedback", feedback_type: "ui_ux", feedback_status: "open"})
    )
  end

  @doc "Membuat komentar pada sebuah postingan."
  def comment_fixture(user, post, attrs \\ %{}) do
    {:ok, komentar} =
      Posts.create_comment(user, post, Enum.into(attrs, %{body: "Masukan singkat."}))

    komentar
  end
end
