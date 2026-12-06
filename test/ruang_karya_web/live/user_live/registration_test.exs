defmodule RuangKaryaWeb.UserLive.RegistrationTest do
  @moduledoc """
  Pengujian halaman pendaftaran: render, validasi, pembuatan akun, dan navigasi.
  """

  use RuangKaryaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import RuangKarya.AccountsFixtures

  alias RuangKarya.Accounts

  describe "halaman pendaftaran" do
    test "menampilkan formulir", %{conn: conn} do
      {:ok, _lv, html} = live(conn, ~p"/users/register")

      assert html =~ "Buat akun"
      assert html =~ "Masuk di sini"
      assert html =~ "Nama tampilan"
    end

    test "mengalihkan pengguna yang sudah masuk", %{conn: conn} do
      result =
        conn
        |> log_in_user(user_fixture())
        |> live(~p"/users/register")
        |> follow_redirect(conn, ~p"/feed")

      assert {:ok, _conn} = result
    end

    test "menampilkan kesalahan untuk data yang tidak valid", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/register")

      html =
        lv
        |> element("#registration_form")
        |> render_change(user: %{"email" => "spasi di dalam"})

      assert html =~ "harus berupa alamat email yang valid"
    end

    test "menampilkan kesalahan untuk kata sandi pendek", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/register")

      html =
        lv
        |> element("#registration_form")
        |> render_change(user: %{"password" => "pendek"})

      assert html =~ "minimal 12 karakter"
    end
  end

  describe "pendaftaran" do
    test "membuat akun tanpa langsung memasukkan pengguna", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/register")

      email = unique_user_email()
      form = form(lv, "#registration_form", user: valid_user_attributes(%{email: email}))

      {:ok, _lv, html} = render_submit(form) |> follow_redirect(conn, ~p"/users/log-in")

      assert html =~ "Akun dibuat"
      assert html =~ email

      user = Accounts.get_user_by_email(email)
      assert user
      refute user.confirmed_at
    end

    test "menampilkan kesalahan untuk email yang sudah terdaftar", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/register")
      user = user_fixture()

      html =
        lv
        |> form("#registration_form",
          user: valid_user_attributes(%{email: user.email})
        )
        |> render_submit()

      assert html =~ "sudah terdaftar"
    end

    test "menampilkan kesalahan untuk username yang sudah dipakai", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/register")
      user = user_fixture()

      html =
        lv
        |> form("#registration_form",
          user: valid_user_attributes(%{username: user.username})
        )
        |> render_submit()

      assert html =~ "sudah dipakai"
    end
  end

  describe "navigasi pendaftaran" do
    test "mengalihkan ke halaman masuk saat tautan masuk diklik", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/register")

      {:ok, _login_live, login_html} =
        lv
        |> element("main a", "Masuk di sini")
        |> render_click()
        |> follow_redirect(conn, ~p"/users/log-in")

      assert login_html =~ "Masuk"
    end
  end
end
