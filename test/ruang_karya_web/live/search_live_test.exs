defmodule RuangKaryaWeb.SearchLiveTest do
  @moduledoc """
  Pengujian halaman pencarian dan jelajah.
  """

  use RuangKaryaWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias RuangKarya.AccountsFixtures
  alias RuangKarya.PostsFixtures
  alias RuangKarya.ProjectsFixtures

  describe "pencarian" do
    setup :register_and_log_in_user

    test "menemukan kreator berdasarkan nama", %{conn: conn} do
      AccountsFixtures.user_fixture(%{display_name: "Damar Wijaya"})

      {:ok, _view, html} = live(conn, "/search?q=Damar")

      assert html =~ "Damar Wijaya"
    end

    test "menemukan postingan berdasarkan isi", %{conn: conn, user: user} do
      PostsFixtures.post_fixture(user, %{body: "Analisis hierarki visual pada poster."})

      {:ok, _view, html} = live(conn, "/search?q=hierarki")

      assert html =~ "Analisis hierarki visual pada poster."
    end

    test "menemukan proyek berdasarkan judul", %{conn: conn, user: user} do
      ProjectsFixtures.project_fixture(user, %{title: "Papan Kualitas Udara"})

      {:ok, _view, html} = live(conn, "/search?q=Kualitas")

      assert html =~ "Papan Kualitas Udara"
    end

    test "kata kunci tanpa hasil menampilkan pesan", %{conn: conn} do
      {:ok, _view, html} = live(conn, "/search?q=zzz-tidak-ada")

      assert html =~ "Tidak ada hasil"
    end

    test "mengubah kata kunci memakai patch", %{conn: conn} do
      {:ok, view, _html} = live(conn, "/search")

      view
      |> form("#form-pencarian", %{q: "tipografi"})
      |> render_change()

      assert_patch(view, "/search?q=tipografi")
    end

    test "tab hasil dapat dipilih", %{conn: conn} do
      {:ok, view, _html} = live(conn, "/search?q=karya")

      assert view |> render() =~ "Semua"
    end
  end

  describe "jelajah" do
    test "dapat dibuka tanpa masuk", %{conn: conn} do
      AccountsFixtures.user_fixture(%{display_name: "Kreator Terbuka"})

      {:ok, _view, html} = live(conn, "/explore")

      assert html =~ "Jelajah"
    end

    test "menampilkan kreator populer", %{conn: conn} do
      AccountsFixtures.user_fixture(%{display_name: "Soraya Hadi"})

      {:ok, _view, html} = live(conn, "/explore")

      assert html =~ "Soraya Hadi"
    end

    test "pencarian dari jelajah memakai patch", %{conn: conn} do
      {:ok, view, _html} = live(conn, "/explore")

      view
      |> form("#form-pencarian-jelajah", %{q: "ilustrasi"})
      |> render_change()

      assert_patch(view, "/explore?q=ilustrasi")
    end
  end
end
