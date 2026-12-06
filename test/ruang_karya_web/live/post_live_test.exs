defmodule RuangKaryaWeb.PostLiveTest do
  @moduledoc """
  Pengujian halaman detail postingan: visibilitas, komentar, balasan, dan
  umpan balik kreatif.
  """

  use RuangKaryaWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias RuangKarya.Posts
  alias RuangKarya.AccountsFixtures
  alias RuangKarya.PostsFixtures

  setup :register_and_log_in_user

  describe "menampilkan postingan" do
    test "memuat isi postingan dan kolom komentar", %{conn: conn, user: user} do
      post = PostsFixtures.post_fixture(user, %{body: "Riset warna untuk identitas merek."})

      {:ok, _view, html} = live(conn, "/posts/#{post.id}")

      assert html =~ "Riset warna untuk identitas merek."
      assert html =~ "Komentar"
      assert html =~ "Tulis komentar"
    end

    test "postingan privat hanya dapat dibuka pemilik", %{conn: conn} do
      penulis = AccountsFixtures.user_fixture()

      post =
        PostsFixtures.post_fixture(penulis, %{
          body: "Catatan privat.",
          visibility: "private"
        })

      assert {:error, {:live_redirect, %{to: "/feed"}}} = live(conn, "/posts/#{post.id}")
    end

    test "postingan yang tidak ada mengalihkan ke beranda", %{conn: conn} do
      assert {:error, {:live_redirect, %{to: "/feed"}}} = live(conn, "/posts/999999")
    end

    test "postingan khusus pengikut tertutup bagi bukan pengikut", %{conn: conn} do
      penulis = AccountsFixtures.user_fixture()

      post =
        PostsFixtures.post_fixture(penulis, %{
          body: "Draf komunitas.",
          visibility: "followers"
        })

      assert {:error, {:live_redirect, %{to: "/feed"}}} = live(conn, "/posts/#{post.id}")
    end
  end

  describe "komentar" do
    test "mengirim komentar baru", %{conn: conn, user: user} do
      post = PostsFixtures.post_fixture(user)

      {:ok, view, _html} = live(conn, "/posts/#{post.id}")

      html =
        view
        |> form("#komentar_form", comment: %{body: "Komposisinya sudah kuat."})
        |> render_submit()

      assert html =~ "Komentar terkirim."
      assert html =~ "Komposisinya sudah kuat."
      assert Posts.get_post(post.id).comments_count == 1
    end

    test "komentar kosong ditolak", %{conn: conn, user: user} do
      post = PostsFixtures.post_fixture(user)

      {:ok, view, _html} = live(conn, "/posts/#{post.id}")

      html =
        view
        |> form("#komentar_form", comment: %{body: ""})
        |> render_submit()

      assert html =~ "wajib diisi" or html =~ "tidak boleh kosong"
      assert Posts.get_post(post.id).comments_count == 0
    end

    test "membalas komentar menyimpan induk dan kedalaman", %{conn: conn, user: user} do
      post = PostsFixtures.post_fixture(user)
      induk = PostsFixtures.comment_fixture(user, post, %{body: "Komentar induk."})

      {:ok, view, _html} = live(conn, "/posts/#{post.id}")

      view
      |> element("button[phx-click='balas'][phx-value-id='#{induk.id}']")
      |> render_click()

      view
      |> form("#komentar_form", comment: %{body: "Balasan saya."})
      |> render_submit()

      balasan =
        Posts.list_comments(Posts.get_post(post.id))
        |> Enum.flat_map(fn akar -> [akar | akar.replies] end)
        |> Enum.find(&(&1.body == "Balasan saya."))

      assert balasan.parent_id == induk.id
      assert balasan.depth == 1
    end

    test "menghapus komentar milik sendiri", %{conn: conn, user: user} do
      post = PostsFixtures.post_fixture(user)
      komentar = PostsFixtures.comment_fixture(user, post, %{body: "Akan dihapus."})

      {:ok, view, _html} = live(conn, "/posts/#{post.id}")

      view
      |> element("button[phx-click='hapus_komentar'][phx-value-id='#{komentar.id}']")
      |> render_click()

      assert Posts.get_comment(komentar.id) == nil
      assert Posts.get_post(post.id).comments_count == 0
    end

    test "komentar tertutup menolak kiriman baru", %{conn: conn, user: user} do
      post = PostsFixtures.post_fixture(user)

      {:ok, view, _html} = live(conn, "/posts/#{post.id}")

      view |> element("button[phx-click='tutup_komentar']") |> render_click()

      assert Posts.get_post(post.id).comments_locked
      refute has_element?(view, "#komentar_form")
    end
  end

  describe "umpan balik kreatif" do
    test "penulis dapat menandai umpan balik selesai", %{conn: conn, user: user} do
      post = PostsFixtures.feedback_fixture(user)

      {:ok, view, _html} = live(conn, "/posts/#{post.id}")

      view |> element("button[phx-click='selesaikan_umpan_balik']") |> render_click()

      assert Posts.get_post(post.id).feedback_status == "resolved"
    end

    test "penandaan selesai tidak tersedia bagi pengguna lain", %{conn: conn} do
      penulis = AccountsFixtures.user_fixture()
      post = PostsFixtures.feedback_fixture(penulis)

      {:ok, view, _html} = live(conn, "/posts/#{post.id}")

      refute has_element?(view, "button[phx-click='selesaikan_umpan_balik']")
    end

    test "komentar dapat ditandai membantu", %{conn: conn} do
      penulis = AccountsFixtures.user_fixture()
      post = PostsFixtures.post_fixture(penulis)
      komentar = PostsFixtures.comment_fixture(penulis, post, %{body: "Saran perbaikan kontras."})

      {:ok, view, _html} = live(conn, "/posts/#{post.id}")

      view
      |> element("button[phx-click='tandai_membantu'][phx-value-id='#{komentar.id}']")
      |> render_click()

      assert Posts.get_comment(komentar.id).helpful_count == 1
    end

    test "komentar sendiri tidak dapat ditandai membantu", %{conn: conn, user: user} do
      post = PostsFixtures.post_fixture(user)
      komentar = PostsFixtures.comment_fixture(user, post, %{body: "Komentar sendiri."})

      {:ok, view, _html} = live(conn, "/posts/#{post.id}")

      refute has_element?(
               view,
               "button[phx-click='tandai_membantu'][phx-value-id='#{komentar.id}']"
             )
    end
  end
end
