defmodule RuangKaryaWeb.BookmarkLiveTest do
  @moduledoc """
  Pengujian halaman simpanan pengguna.
  """

  use RuangKaryaWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias RuangKarya.Posts
  alias RuangKarya.AccountsFixtures
  alias RuangKarya.PostsFixtures

  setup :register_and_log_in_user

  test "menampilkan postingan yang disimpan", %{conn: conn, user: user} do
    penulis = AccountsFixtures.user_fixture()
    post = PostsFixtures.post_fixture(penulis, %{body: "Referensi tata letak majalah."})
    {:ok, _} = Posts.bookmark(user, post)

    {:ok, _view, html} = live(conn, "/bookmarks")

    assert html =~ "Referensi tata letak majalah."
  end

  test "halaman kosong menampilkan penjelasan", %{conn: conn} do
    {:ok, _view, html} = live(conn, "/bookmarks")

    assert html =~ "Belum ada"
  end

  test "menghapus simpanan menghilangkan kartu", %{conn: conn, user: user} do
    penulis = AccountsFixtures.user_fixture()
    post = PostsFixtures.post_fixture(penulis, %{body: "Karya yang disimpan."})
    {:ok, _} = Posts.bookmark(user, post)

    {:ok, view, _html} = live(conn, "/bookmarks")

    view
    |> element("button[phx-click='bookmark'][phx-value-id='#{post.id}']")
    |> render_click()

    refute Posts.bookmarked?(user, Posts.get_post(post.id))
  end

  test "halaman simpanan memerlukan masuk", %{conn: _conn} do
    tamu = Phoenix.ConnTest.build_conn()

    assert {:error, {:redirect, %{to: "/users/log-in"}}} = live(tamu, "/bookmarks")
  end
end
