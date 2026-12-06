defmodule RuangKaryaWeb.NotificationLiveTest do
  @moduledoc """
  Pengujian halaman notifikasi: daftar, penandaan dibaca, dan penghapusan.
  """

  use RuangKaryaWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias RuangKarya.{AccountsFixtures, Notifications}
  alias RuangKarya.PostsFixtures

  setup :register_and_log_in_user

  defp notifikasi_fixture(user, aktor, jenis \\ "new_follower") do
    {:ok, notifikasi} =
      Notifications.notify(user.id, %{
        type: jenis,
        actor_id: aktor.id,
        subject_type: "user",
        subject_id: aktor.id,
        data: %{"username" => aktor.username}
      })

    notifikasi
  end

  test "menampilkan notifikasi yang diterima", %{conn: conn, user: user} do
    aktor = AccountsFixtures.user_fixture(%{display_name: "Rani Kusuma"})
    notifikasi_fixture(user, aktor)

    {:ok, _view, html} = live(conn, "/notifications")

    assert html =~ "Rani Kusuma"
  end

  test "menandai satu notifikasi sebagai dibaca", %{conn: conn, user: user} do
    aktor = AccountsFixtures.user_fixture()
    notifikasi = notifikasi_fixture(user, aktor)

    {:ok, view, _html} = live(conn, "/notifications")

    view
    |> element("button[phx-click='tandai_dibaca'][phx-value-id='#{notifikasi.id}']")
    |> render_click()

    assert Notifications.unread_count(user) == 0
  end

  test "menandai semua notifikasi sebagai dibaca", %{conn: conn, user: user} do
    for _ <- 1..3 do
      notifikasi_fixture(user, AccountsFixtures.user_fixture())
    end

    {:ok, view, _html} = live(conn, "/notifications")

    view |> element("button[phx-click='tandai_semua']") |> render_click()

    assert Notifications.unread_count(user) == 0
  end

  test "menghapus notifikasi dari daftar", %{conn: conn, user: user} do
    aktor = AccountsFixtures.user_fixture()
    notifikasi = notifikasi_fixture(user, aktor)

    {:ok, view, _html} = live(conn, "/notifications")

    view
    |> element("button[phx-click='hapus'][phx-value-id='#{notifikasi.id}']")
    |> render_click()

    assert Notifications.list(user) == []
  end

  test "halaman kosong menampilkan penjelasan", %{conn: conn} do
    {:ok, _view, html} = live(conn, "/notifications")

    assert html =~ "Belum ada"
  end

  test "notifikasi masuk tampil tanpa memuat ulang", %{conn: conn, user: user} do
    {:ok, view, _html} = live(conn, "/notifications")

    aktor = AccountsFixtures.user_fixture(%{display_name: "Bagas Pratama"})
    notifikasi_fixture(user, aktor)

    # Siaran PubSub diproses setelah halaman terhubung.
    Process.sleep(50)

    assert render(view) =~ "Bagas Pratama"
  end

  test "aksi suka dari pengguna lain menghasilkan notifikasi", %{conn: conn, user: user} do
    post = PostsFixtures.post_fixture(user)
    penggemar = AccountsFixtures.user_fixture()

    {:ok, _view, _html} = live(conn, "/notifications")

    {:ok, _} = RuangKarya.Posts.like(penggemar, post)

    assert Notifications.unread_count(user) == 1
  end
end
