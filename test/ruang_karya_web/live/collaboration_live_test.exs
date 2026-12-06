defmodule RuangKaryaWeb.CollaborationLiveTest do
  @moduledoc """
  Pengujian halaman kolaborasi: daftar peluang, lamaran, dan keputusan pemilik.
  """

  use RuangKaryaWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias RuangKarya.{Collaborations, AccountsFixtures, ProjectsFixtures}

  describe "daftar peluang" do
    test "menampilkan peluang terbuka", %{conn: conn} do
      pemilik = AccountsFixtures.user_fixture()
      proyek = ProjectsFixtures.project_fixture(pemilik)
      ProjectsFixtures.opportunity_fixture(pemilik, proyek, %{title: "Butuh ilustrator sampul"})

      {:ok, _view, html} = live(conn, "/collaborations")

      assert html =~ "Butuh ilustrator sampul"
    end

    test "peluang tertutup tidak ditampilkan", %{conn: conn} do
      pemilik = AccountsFixtures.user_fixture()
      proyek = ProjectsFixtures.project_fixture(pemilik)

      ProjectsFixtures.opportunity_fixture(pemilik, proyek, %{
        title: "Peluang Selesai",
        status: "closed"
      })

      {:ok, _view, html} = live(conn, "/collaborations")

      refute html =~ "Peluang Selesai"
    end

    test "penyaringan status memakai query string", %{conn: conn} do
      pemilik = AccountsFixtures.user_fixture()
      proyek = ProjectsFixtures.project_fixture(pemilik)
      ProjectsFixtures.opportunity_fixture(pemilik, proyek, %{title: "Peluang Aktif"})

      {:ok, view, _html} = live(conn, "/collaborations")

      view
      |> form("#form-saring-peluang", %{status: "open"})
      |> render_change()

      assert_patch(view, "/collaborations?status=open")
    end
  end

  describe "detail peluang" do
    setup :register_and_log_in_user

    test "menampilkan rincian peluang", %{conn: conn} do
      pemilik = AccountsFixtures.user_fixture()
      proyek = ProjectsFixtures.project_fixture(pemilik)

      peluang =
        ProjectsFixtures.opportunity_fixture(pemilik, proyek, %{
          title: "Desainer antarmuka aplikasi"
        })

      {:ok, _view, html} = live(conn, "/collaborations/#{peluang.id}")

      assert html =~ "Desainer antarmuka aplikasi"
      assert html =~ "Kirim lamaran"
    end

    test "pengguna dapat melamar peluang", %{conn: conn, user: user} do
      pemilik = AccountsFixtures.user_fixture()
      proyek = ProjectsFixtures.project_fixture(pemilik)
      peluang = ProjectsFixtures.opportunity_fixture(pemilik, proyek)

      {:ok, view, _html} = live(conn, "/collaborations/#{peluang.id}")

      view
      |> form("#lamaran_form", request: %{message: "Saya punya pengalaman tiga tahun."})
      |> render_submit()

      lamaran = Collaborations.list_requests(peluang)
      assert Enum.any?(lamaran, &(&1.user_id == user.id))
    end

    test "pemilik tidak dapat melamar peluangnya sendiri", %{conn: conn, user: user} do
      proyek = ProjectsFixtures.project_fixture(user)
      peluang = ProjectsFixtures.opportunity_fixture(user, proyek)

      {:ok, view, _html} = live(conn, "/collaborations/#{peluang.id}")

      refute has_element?(view, "#lamaran_form")
    end

    test "pemilik menerima lamaran", %{conn: conn, user: user} do
      proyek = ProjectsFixtures.project_fixture(user)
      peluang = ProjectsFixtures.opportunity_fixture(user, proyek)
      pelamar = AccountsFixtures.user_fixture()
      {:ok, lamaran} = Collaborations.apply(pelamar, peluang, %{"message" => "Saya siap."})

      {:ok, view, _html} = live(conn, "/collaborations/#{peluang.id}")

      view
      |> element("button[phx-click='terima'][phx-value-id='#{lamaran.id}']")
      |> render_click()

      assert Collaborations.get_request!(lamaran.id).status == "accepted"
    end

    test "pemilik menolak lamaran", %{conn: conn, user: user} do
      proyek = ProjectsFixtures.project_fixture(user)
      peluang = ProjectsFixtures.opportunity_fixture(user, proyek)
      pelamar = AccountsFixtures.user_fixture()
      {:ok, lamaran} = Collaborations.apply(pelamar, peluang, %{"message" => "Saya siap."})

      {:ok, view, _html} = live(conn, "/collaborations/#{peluang.id}")

      view
      |> element("button[phx-click='tolak'][phx-value-id='#{lamaran.id}']")
      |> render_click()

      assert Collaborations.get_request!(lamaran.id).status == "rejected"
    end

    test "pengguna lain tidak melihat daftar lamaran", %{conn: conn} do
      pemilik = AccountsFixtures.user_fixture()
      proyek = ProjectsFixtures.project_fixture(pemilik)
      peluang = ProjectsFixtures.opportunity_fixture(pemilik, proyek)

      {:ok, view, _html} = live(conn, "/collaborations/#{peluang.id}")

      refute has_element?(view, "section[aria-labelledby='judul-lamaran-masuk']")
    end
  end

  describe "membuat peluang" do
    setup :register_and_log_in_user

    test "pemilik proyek dapat membuka peluang", %{conn: conn, user: user} do
      proyek = ProjectsFixtures.project_fixture(user)

      {:ok, view, _html} = live(conn, "/collaborations/new?project=#{proyek.id}")

      view
      |> form("#peluang_form",
        opportunity: %{
          title: "Pencari suara narasi",
          description: "Merekam narasi untuk video profil."
        }
      )
      |> render_submit()

      assert Enum.any?(Collaborations.list_opportunities(), &(&1.title == "Pencari suara narasi"))
    end

    test "pengguna tanpa proyek melihat penjelasan", %{conn: conn} do
      {:ok, _view, html} = live(conn, "/collaborations/new")

      assert html =~ "proyek" or html =~ "Proyek"
    end
  end
end
