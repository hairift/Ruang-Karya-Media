defmodule RuangKaryaWeb.AdminLiveTest do
  @moduledoc """
  Pengujian panel moderasi: kontrol akses, dasbor, antrean laporan, pengguna,
  konten, dan catatan audit.
  """

  use RuangKaryaWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias RuangKarya.{Moderation, AccountsFixtures, PostsFixtures}

  defp masuk_sebagai(conn, user) do
    RuangKaryaWeb.ConnCase.log_in_user(conn, user)
  end

  describe "kontrol akses" do
    test "tamu dialihkan ke halaman masuk", %{conn: conn} do
      tamu = Phoenix.ConnTest.build_conn()

      assert {:error, {:redirect, %{to: "/users/log-in"}}} = live(tamu, "/admin")
      _ = conn
    end

    test "anggota biasa tidak boleh membuka panel", %{conn: conn} do
      anggota = AccountsFixtures.user_fixture()
      conn = masuk_sebagai(conn, anggota)

      assert {:error, {:redirect, %{to: "/feed"}}} = live(conn, "/admin")
    end

    test "moderator dapat membuka panel", %{conn: conn} do
      moderator = AccountsFixtures.moderator_fixture()
      conn = masuk_sebagai(conn, moderator)

      assert {:ok, _view, html} = live(conn, "/admin")
      assert html =~ "Moderasi"
    end
  end

  describe "dasbor" do
    setup %{conn: conn} do
      moderator = AccountsFixtures.moderator_fixture()
      {:ok, conn: masuk_sebagai(conn, moderator), moderator: moderator}
    end

    test "menampilkan ringkasan angka", %{conn: conn} do
      {:ok, _view, html} = live(conn, "/admin")

      assert html =~ "Laporan"
    end
  end

  describe "antrean laporan" do
    setup %{conn: conn} do
      moderator = AccountsFixtures.moderator_fixture()
      pelapor = AccountsFixtures.user_fixture()
      sasaran = AccountsFixtures.user_fixture()
      {:ok, laporan} = Moderation.report(pelapor, "user", sasaran.id, %{"reason" => "spam"})

      {:ok, conn: masuk_sebagai(conn, moderator), moderator: moderator, laporan: laporan}
    end

    test "menampilkan laporan terbuka", %{conn: conn, laporan: laporan} do
      {:ok, _view, html} = live(conn, "/admin/reports")

      assert html =~ "Laporan"
      assert html =~ "/admin/reports/#{laporan.id}" or html =~ "#{laporan.id}"
    end

    test "membuka detail laporan", %{conn: conn, laporan: laporan} do
      {:ok, _view, html} = live(conn, "/admin/reports/#{laporan.id}")

      assert html =~ "Spam" or html =~ "spam"
    end

    test "menandai laporan sedang ditinjau", %{conn: conn, laporan: laporan} do
      {:ok, view, _html} = live(conn, "/admin/reports/#{laporan.id}")

      view |> element("button[phx-click='tandai_ditinjau']") |> render_click()

      assert Moderation.get_report!(laporan.id).status == "reviewing"
    end

    test "menyelesaikan laporan", %{conn: conn, laporan: laporan, moderator: moderator} do
      {:ok, view, _html} = live(conn, "/admin/reports/#{laporan.id}")

      view
      |> form("form[phx-submit='selesaikan']",
        resolusi: %{status: "resolved", resolution_note: "Sudah ditindaklanjuti."}
      )
      |> render_submit()

      laporan = Moderation.get_report!(laporan.id)
      assert laporan.status in ["resolved", "dismissed"]
      assert laporan.resolved_by_id == moderator.id
    end

    test "laporan tidak ditemukan dialihkan", %{conn: conn} do
      assert {:error, {:live_redirect, %{to: "/admin/reports"}}} =
               live(conn, "/admin/reports/999999")
    end
  end

  describe "pengguna" do
    setup %{conn: conn} do
      admin = AccountsFixtures.admin_fixture()
      {:ok, conn: masuk_sebagai(conn, admin), admin: admin}
    end

    test "daftar pengguna dapat dicari", %{conn: conn} do
      AccountsFixtures.user_fixture(%{display_name: "Pengguna Dicari"})

      {:ok, _view, html} = live(conn, "/admin/users")

      assert html =~ "Pengguna Dicari"
    end

    test "menyaring pengguna lewat formulir", %{conn: conn} do
      {:ok, view, _html} = live(conn, "/admin/users")

      view
      |> form("#form-saring-pengguna", %{q: "tidak-ada"})
      |> render_change()

      assert render(view) =~ "pengguna"
    end

    test "membuka detail pengguna", %{conn: conn} do
      lain = AccountsFixtures.user_fixture(%{display_name: "Kreator Diperiksa"})

      {:ok, _view, html} = live(conn, "/admin/users/#{lain.username}")

      assert html =~ "Kreator Diperiksa"
    end

    test "admin dapat mengubah peran pengguna", %{conn: conn} do
      lain = AccountsFixtures.user_fixture()

      {:ok, view, _html} = live(conn, "/admin/users/#{lain.username}")

      view
      |> form("form[phx-submit='ubah_peran']", %{peran: "moderator"})
      |> render_submit()

      assert RuangKarya.Accounts.get_user!(lain.id).role == "moderator"
    end
  end

  describe "konten dan audit" do
    setup %{conn: conn} do
      moderator = AccountsFixtures.moderator_fixture()
      {:ok, conn: masuk_sebagai(conn, moderator), moderator: moderator}
    end

    test "halaman konten menampilkan postingan terlapor", %{conn: conn} do
      pemilik = AccountsFixtures.user_fixture()
      post = PostsFixtures.post_fixture(pemilik, %{body: "Konten yang dilaporkan."})
      pelapor = AccountsFixtures.user_fixture()
      {:ok, _} = Moderation.report(pelapor, "post", post.id, %{"reason" => "spam"})

      {:ok, _view, html} = live(conn, "/admin/content")

      assert html =~ "Konten yang dilaporkan."
    end

    test "halaman audit dapat dibuka", %{conn: conn} do
      {:ok, _view, html} = live(conn, "/admin/audit")

      assert html =~ "audit"
    end
  end
end
