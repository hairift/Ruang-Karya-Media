defmodule RuangKaryaWeb.FeedLiveTest do
  @moduledoc """
  Pengujian LiveView beranda: tab umpan, penyaringan, dan aksi pada kartu
  postingan.
  """

  use RuangKaryaWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias RuangKarya.{Posts, Social}
  alias RuangKarya.AccountsFixtures
  alias RuangKarya.PostsFixtures

  setup :register_and_log_in_user

  describe "memuat umpan" do
    test "tab terbaru menampilkan postingan yang sudah terbit", %{conn: conn, user: user} do
      _post = PostsFixtures.post_fixture(user, %{body: "Studi tipografi untuk sampul buku."})

      {:ok, _view, html} = live(conn, "/feed?tab=terbaru")

      assert html =~ "Studi tipografi untuk sampul buku."
      assert html =~ "Postingan"
    end

    test "draf tidak pernah muncul di umpan publik", %{conn: conn, user: user} do
      PostsFixtures.draft_fixture(user, %{body: "Rancangan yang belum siap terbit."})

      {:ok, _view, html} = live(conn, "/feed?tab=terbaru")

      refute html =~ "Rancangan yang belum siap terbit."
    end

    test "tab yang tidak dikenal kembali ke untuk-anda", %{conn: conn} do
      {:ok, view, _html} = live(conn, "/feed?tab=tidak-ada")

      assert view |> element("a.rk-tab[aria-current='page']") |> render() =~ "Untuk Anda"
    end

    test "umpan mengikuti hanya memuat akun yang diikuti", %{conn: conn, user: user} do
      kreator = AccountsFixtures.user_fixture()
      {:ok, _} = Social.follow(user, kreator)

      PostsFixtures.post_fixture(kreator, %{body: "Karya dari akun yang saya ikuti."})

      lain = AccountsFixtures.user_fixture()
      PostsFixtures.post_fixture(lain, %{body: "Karya dari akun asing."})

      {:ok, _view, html} = live(conn, "/feed?tab=mengikuti")

      assert html =~ "Karya dari akun yang saya ikuti."
      refute html =~ "Karya dari akun asing."
    end

    test "penyaringan kategori memakai query string", %{conn: conn, user: user} do
      PostsFixtures.post_fixture(user, %{
        body: "Eksplorasi ilustrasi digital.",
        category: "illustration"
      })

      {:ok, view, _html} = live(conn, "/feed")

      view
      |> element("#form-saring-kategori")
      |> render_change(%{"kategori" => "illustration"})

      assert_patch(view, "/feed?kategori=illustration")
      assert render(view) =~ "Eksplorasi ilustrasi digital."
    end

    test "halaman tagar menampilkan postingan bertagar", %{conn: conn, user: user} do
      PostsFixtures.post_fixture(user, %{body: "Belajar #tipografi huruf tebal."})

      {:ok, _view, html} = live(conn, "/tags/tipografi")

      assert html =~ "#tipografi"
      assert html =~ "Belajar"
    end

    test "umpan kosong menampilkan ajakan menjelajah", %{conn: conn} do
      {:ok, _view, html} = live(conn, "/feed?tab=mengikuti")

      assert html =~ "Belum ada karya di sini"
    end
  end

  describe "aksi pada kartu postingan" do
    test "tombol suka menambah penghitung", %{conn: conn, user: user} do
      post = PostsFixtures.post_fixture(user)

      {:ok, view, _html} = live(conn, "/feed?tab=terbaru")

      view
      |> element("button[phx-click='like'][phx-value-id='#{post.id}']")
      |> render_click()

      assert Posts.get_post(post.id).likes_count == 1
    end

    test "tombol suka kedua membatalkan suka", %{conn: conn, user: user} do
      post = PostsFixtures.post_fixture(user)

      {:ok, view, _html} = live(conn, "/feed?tab=terbaru")

      tombol = "button[phx-click='like'][phx-value-id='#{post.id}']"

      view |> element(tombol) |> render_click()
      view |> element(tombol) |> render_click()

      assert Posts.get_post(post.id).likes_count == 0
    end

    test "tombol simpan menambahkan ke daftar simpanan", %{conn: conn, user: user} do
      post = PostsFixtures.post_fixture(user)

      {:ok, view, _html} = live(conn, "/feed?tab=terbaru")

      view
      |> element("button[phx-click='bookmark'][phx-value-id='#{post.id}']")
      |> render_click()

      assert Posts.bookmarked?(user, Posts.get_post(post.id))
    end

    test "bagikan ulang membuat postingan turunan", %{conn: conn, user: user} do
      penulis = AccountsFixtures.user_fixture()
      post = PostsFixtures.post_fixture(penulis)

      {:ok, view, _html} = live(conn, "/feed?tab=terbaru")

      view
      |> element("button[phx-click='repost'][phx-value-id='#{post.id}']")
      |> render_click()

      assert Posts.reposted?(user, Posts.get_post(post.id))
    end

    test "tombol hapus tidak tersedia bagi bukan pemilik", %{conn: conn} do
      penulis = AccountsFixtures.user_fixture()
      post = PostsFixtures.post_fixture(penulis, %{body: "Karya milik orang lain."})

      {:ok, view, _html} = live(conn, "/feed?tab=terbaru")

      refute has_element?(
               view,
               "button[phx-click='delete_post'][phx-value-id='#{post.id}']"
             )

      assert Posts.get_post(post.id)
    end

    test "pemilik dapat menghapus postingannya", %{conn: conn, user: user} do
      post = PostsFixtures.post_fixture(user, %{body: "Karya yang akan dihapus."})

      {:ok, view, _html} = live(conn, "/feed?tab=terbaru")

      html =
        view
        |> element("button[phx-click='delete_post'][phx-value-id='#{post.id}']")
        |> render_click()

      assert html =~ "Postingan berhasil dihapus."
      refute Posts.get_post(post.id)
    end

    test "pemilik dapat menyematkan postingan", %{conn: conn, user: user} do
      post = PostsFixtures.post_fixture(user)

      {:ok, view, _html} = live(conn, "/feed?tab=terbaru")

      view
      |> element("button[phx-click='pin_post'][phx-value-id='#{post.id}']")
      |> render_click()

      assert Posts.get_post(post.id).pinned
    end
  end

  describe "muat lebih banyak" do
    test "menambah halaman berikutnya ke daftar", %{conn: conn, user: user} do
      for _ <- 1..12, do: PostsFixtures.post_fixture(user)

      {:ok, view, html} = live(conn, "/feed?tab=terbaru")

      assert html =~ "Muat lebih banyak"

      view |> element("button[phx-click='muat_lagi']") |> render_click()

      assert view |> render() =~ "Postingan"
    end
  end
end
