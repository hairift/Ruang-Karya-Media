defmodule RuangKaryaWeb.ProfileLiveTest do
  @moduledoc """
  Pengujian halaman profil publik, daftar pengikut, dan penyuntingan profil.
  """

  use RuangKaryaWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias RuangKarya.{Profiles, Social}
  alias RuangKarya.AccountsFixtures
  alias RuangKarya.PostsFixtures

  describe "profil publik" do
    test "menampilkan identitas dan karya kreator", %{conn: conn} do
      kreator = AccountsFixtures.user_fixture(%{display_name: "Nara Pradipta"})

      {:ok, _} =
        Profiles.update_profile(Profiles.get_profile(kreator.id), %{
          headline: "Ilustrator editorial"
        })

      PostsFixtures.post_fixture(kreator, %{body: "Ilustrasi sampul edisi Januari."})

      {:ok, _view, html} = live(conn, "/u/#{kreator.username}")

      assert html =~ "Nara Pradipta"
      assert html =~ "Ilustrator editorial"
      assert html =~ "Ilustrasi sampul edisi Januari."
    end

    test "profil yang tidak ada mengalihkan ke jelajah", %{conn: conn} do
      assert {:error, {:live_redirect, %{to: "/explore"}}} = live(conn, "/u/tidak-ada-999")
    end

    test "profil privat menyembunyikan karya dari pengunjung", %{conn: conn} do
      kreator = AccountsFixtures.user_fixture()
      {:ok, _} = Profiles.update_profile(Profiles.get_profile(kreator.id), %{is_private: true})
      PostsFixtures.post_fixture(kreator, %{body: "Karya yang dilindungi."})

      {:ok, _view, html} = live(conn, "/u/#{kreator.username}")

      refute html =~ "Karya yang dilindungi."
    end
  end

  describe "relasi sosial" do
    setup :register_and_log_in_user

    test "pengguna dapat mengikuti kreator lain", %{conn: conn, user: user} do
      kreator = AccountsFixtures.user_fixture()

      {:ok, view, _html} = live(conn, "/u/#{kreator.username}")

      view |> element("button[phx-click='ikuti']") |> render_click()

      assert Social.following?(user, kreator)
      assert Profiles.statistik(kreator.id).pengikut == 1
    end

    test "mengikuti lalu berhenti mengikuti", %{conn: conn, user: user} do
      kreator = AccountsFixtures.user_fixture()
      {:ok, _} = Social.follow(user, kreator)

      {:ok, view, _html} = live(conn, "/u/#{kreator.username}")

      view |> element("button[phx-click='ikuti']") |> render_click()

      refute Social.following?(user, kreator)
    end

    test "memblokir kreator menyembunyikan karyanya", %{conn: conn, user: user} do
      kreator = AccountsFixtures.user_fixture()
      PostsFixtures.post_fixture(kreator, %{body: "Karya yang akan diblokir."})

      {:ok, view, _html} = live(conn, "/u/#{kreator.username}")

      view |> element("button[phx-click='blokir']") |> render_click()

      assert Social.blocked?(user, kreator)
      refute render(view) =~ "Karya yang akan diblokir."
    end

    test "melaporkan profil menyimpan laporan", %{conn: conn} do
      kreator = AccountsFixtures.user_fixture()

      {:ok, view, _html} = live(conn, "/u/#{kreator.username}")

      view
      |> element("button[phx-click='buka_dialog'][phx-value-dialog='laporkan']")
      |> render_click()

      view
      |> form("#dialog-laporkan form", %{alasan: "spam"})
      |> render_submit()

      assert view |> render() =~ "Laporan"

      assert Enum.any?(
               RuangKarya.Moderation.list_reports(subject_type: "user"),
               &(&1.subject_id == kreator.id)
             )
    end

    test "profil sendiri tidak menampilkan tombol mengikuti", %{conn: conn, user: user} do
      {:ok, view, _html} = live(conn, "/u/#{user.username}")

      refute has_element?(view, "button[phx-click='ikuti']")
    end
  end

  describe "daftar pengikut" do
    setup :register_and_log_in_user

    test "menampilkan pengikut kreator", %{conn: conn, user: user} do
      kreator = AccountsFixtures.user_fixture(%{display_name: "Kreator Populer"})
      {:ok, _} = Social.follow(user, kreator)

      {:ok, _view, html} = live(conn, "/u/#{kreator.username}/followers")

      assert html =~ user.display_name
    end

    test "menampilkan akun yang diikuti", %{conn: conn, user: user} do
      kreator = AccountsFixtures.user_fixture(%{display_name: "Kreator Diikuti"})
      {:ok, _} = Social.follow(user, kreator)

      {:ok, _view, html} = live(conn, "/u/#{user.username}/following")

      assert html =~ "Kreator Diikuti"
    end
  end

  describe "penyuntingan profil" do
    setup :register_and_log_in_user

    test "menyimpan perubahan profil", %{conn: conn, user: user} do
      {:ok, view, _html} = live(conn, "/profile/edit")

      view
      |> form("#profil_form", profile: %{headline: "Desainer produk", location: "Bandung"})
      |> render_submit()

      profil = Profiles.get_profile(user.id)
      assert profil.headline == "Desainer produk"
      assert profil.location == "Bandung"
    end

    test "menambahkan keahlian", %{conn: conn, user: user} do
      {:ok, view, _html} = live(conn, "/profile/edit")

      view
      |> form("#keahlian_form", skill: %{name: "Tipografi"})
      |> render_submit()

      assert Enum.any?(Profiles.list_skills(user.id), &(&1.name == "Tipografi"))
    end

    test "menambahkan tautan sosial", %{conn: conn, user: user} do
      {:ok, view, _html} = live(conn, "/profile/edit")

      view
      |> form("#tautan_form", link: %{label: "Dribbble", url: "https://dribbble.com/contoh"})
      |> render_submit()

      tautan = Profiles.list_links(user.id)
      assert Enum.any?(tautan, &(&1.label == "Dribbble"))
    end
  end
end
