defmodule RuangKaryaWeb.FeedbackLiveTest do
  @moduledoc """
  Pengujian halaman permintaan umpan balik.
  """

  use RuangKaryaWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias RuangKarya.{Posts, AccountsFixtures, PostsFixtures}

  test "dapat dibuka tanpa masuk", %{conn: conn} do
    pemilik = AccountsFixtures.user_fixture()
    PostsFixtures.feedback_fixture(pemilik, %{body: "Mohon masukan untuk tata letak ini."})

    {:ok, _view, html} = live(conn, "/feedback")

    assert html =~ "Mohon masukan untuk tata letak ini."
  end

  test "hanya menampilkan permintaan yang masih terbuka", %{conn: conn} do
    pemilik = AccountsFixtures.user_fixture()

    post = PostsFixtures.feedback_fixture(pemilik, %{body: "Umpan balik yang sudah selesai."})
    {:ok, _} = Posts.resolve_feedback(post)

    {:ok, _view, html} = live(conn, "/feedback")

    refute html =~ "Umpan balik yang sudah selesai."
  end

  test "penyaringan jenis umpan balik", %{conn: conn} do
    pemilik = AccountsFixtures.user_fixture()

    PostsFixtures.feedback_fixture(pemilik, %{
      body: "Tinjauan kode untuk modul autentikasi.",
      feedback_type: "code"
    })

    {:ok, view, _html} = live(conn, "/feedback")

    view
    |> form("#form-saring-umpan-balik", %{jenis: "code"})
    |> render_change()

    assert_patch(view, "/feedback?jenis=code")
    assert render(view) =~ "Tinjauan kode untuk modul autentikasi."
  end

  test "postingan biasa tidak muncul di daftar umpan balik", %{conn: conn} do
    pemilik = AccountsFixtures.user_fixture()
    PostsFixtures.post_fixture(pemilik, %{body: "Postingan biasa tanpa permintaan."})

    {:ok, _view, html} = live(conn, "/feedback")

    refute html =~ "Postingan biasa tanpa permintaan."
  end
end
