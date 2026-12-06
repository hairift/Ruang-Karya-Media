defmodule RuangKaryaWeb.ProjectLiveTest do
  @moduledoc """
  Pengujian halaman proyek: daftar, detail, tonggak, catatan, dan anggota.
  """

  use RuangKaryaWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias RuangKarya.{Projects, AccountsFixtures, ProjectsFixtures}

  describe "daftar proyek" do
    test "dapat dibuka tanpa masuk dan menampilkan proyek publik", %{conn: conn} do
      pemilik = AccountsFixtures.user_fixture()
      ProjectsFixtures.project_fixture(pemilik, %{title: "Identitas Visual Kafe"})

      {:ok, _view, html} = live(conn, "/projects")

      assert html =~ "Identitas Visual Kafe"
    end

    test "proyek privat tidak tampil bagi pengunjung", %{conn: conn} do
      pemilik = AccountsFixtures.user_fixture()
      ProjectsFixtures.project_fixture(pemilik, %{title: "Proyek Rahasia", is_public: false})

      {:ok, _view, html} = live(conn, "/projects")

      refute html =~ "Proyek Rahasia"
    end

    test "penyaringan status memakai query string", %{conn: conn} do
      pemilik = AccountsFixtures.user_fixture()
      ProjectsFixtures.project_fixture(pemilik, %{title: "Proyek Selesai", status: "completed"})

      {:ok, view, _html} = live(conn, "/projects")

      view
      |> form("#form-saring-proyek", %{status: "completed"})
      |> render_change()

      assert_patch(view, "/projects?status=completed")
    end
  end

  describe "detail proyek" do
    setup :register_and_log_in_user

    test "menampilkan informasi proyek", %{conn: conn, user: user} do
      proyek =
        ProjectsFixtures.project_fixture(user, %{
          title: "Sistem Navigasi Museum",
          description: "Perancangan papan petunjuk untuk museum kota."
        })

      {:ok, _view, html} = live(conn, "/projects/#{proyek.slug}")

      assert html =~ "Sistem Navigasi Museum"
      assert html =~ "Perancangan papan petunjuk untuk museum kota."
    end

    test "proyek privat hanya dapat dibuka pemilik", %{conn: conn} do
      pemilik = AccountsFixtures.user_fixture()
      proyek = ProjectsFixtures.project_fixture(pemilik, %{is_public: false})

      assert {:error, {:live_redirect, %{to: "/projects"}}} =
               live(conn, "/projects/#{proyek.slug}")
    end

    test "pemilik menambahkan tonggak", %{conn: conn, user: user} do
      proyek = ProjectsFixtures.project_fixture(user)

      {:ok, view, _html} = live(conn, "/projects/#{proyek.slug}")

      view
      |> form("#tonggak_form", milestone: %{title: "Riset pengguna", due_on: "2026-03-01"})
      |> render_submit()

      assert Enum.any?(
               Projects.get_project!(proyek.id).milestones,
               &(&1.title == "Riset pengguna")
             )
    end

    test "pemilik menulis catatan pembaruan", %{conn: conn, user: user} do
      proyek = ProjectsFixtures.project_fixture(user)

      {:ok, view, _html} = live(conn, "/projects/#{proyek.slug}")

      view
      |> form("#catatan_form", update: %{body: "Versi pertama sudah dirilis."})
      |> render_submit()

      assert Enum.any?(
               Projects.get_project!(proyek.id).updates,
               &(&1.body == "Versi pertama sudah dirilis.")
             )
    end

    test "pengguna lain tidak melihat formulir pengelolaan", %{conn: conn} do
      pemilik = AccountsFixtures.user_fixture()
      proyek = ProjectsFixtures.project_fixture(pemilik)

      {:ok, view, _html} = live(conn, "/projects/#{proyek.slug}")

      refute has_element?(view, "#tonggak_form")
      refute has_element?(view, "#catatan_form")
    end
  end

  describe "formulir proyek" do
    setup :register_and_log_in_user

    test "membuat proyek baru", %{conn: conn, user: user} do
      {:ok, view, _html} = live(conn, "/projects/new")

      view
      |> form("#proyek_form",
        project: %{title: "Arsip Foto Kota", description: "Dokumentasi kota."}
      )
      |> render_submit()

      assert Enum.any?(
               Projects.list_user_projects(user.id, user),
               &(&1.title == "Arsip Foto Kota")
             )
    end

    test "judul terlalu pendek ditolak", %{conn: conn} do
      {:ok, view, _html} = live(conn, "/projects/new")

      html =
        view
        |> form("#proyek_form", project: %{title: "ab"})
        |> render_submit()

      assert html =~ "antara 3 sampai 140 karakter"
    end
  end
end
