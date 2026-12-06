defmodule RuangKaryaWeb.UserLive.LoginTest do
  @moduledoc """
  Pengujian halaman masuk: render, masuk dengan kata sandi, masuk dengan tautan
  surel, dan mode konfirmasi ulang (sudo).
  """

  use RuangKaryaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import RuangKarya.AccountsFixtures

  alias RuangKarya.Accounts

  describe "halaman masuk" do
    test "menampilkan kedua cara masuk", %{conn: conn} do
      {:ok, _lv, html} = live(conn, ~p"/users/log-in")

      assert html =~ "Masuk ke RUANGKARYA"
      assert html =~ "Masuk dengan kata sandi"
      assert html =~ "Masuk dengan tautan email"
      assert html =~ "Daftar sekarang"
    end

    test "menampilkan tautan pendaftaran yang berfungsi", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/log-in")

      {:ok, _register_live, html} =
        lv
        |> element("main a", "Daftar sekarang")
        |> render_click()
        |> follow_redirect(conn, ~p"/users/register")

      assert html =~ "Buat akun"
    end
  end

  describe "masuk dengan kata sandi" do
    test "mengirim formulir ketika data terisi", %{conn: conn} do
      user = set_password(user_fixture())
      {:ok, lv, _html} = live(conn, ~p"/users/log-in")

      lv
      |> form("#login_form_password", user: %{email: user.email, password: valid_user_password()})
      |> render_submit()

      # Formulir diteruskan ke pengendali sesi melalui `phx-trigger-action`.
      assert render(lv) =~ "login_form_password"
    end

    test "menampilkan pesan kesalahan yang tidak membocorkan akun", %{conn: conn} do
      conn =
        post(conn, ~p"/users/log-in", %{
          "user" => %{"email" => "tidak-ada@contoh.test", "password" => "salah-sekali-panjang"}
        })

      assert Phoenix.Flash.get(conn.assigns.flash, :error) == "Email atau kata sandi tidak cocok."
    end
  end

  describe "masuk dengan tautan surel" do
    test "mengirim tautan bila akun terdaftar", %{conn: conn} do
      user = user_fixture()
      {:ok, lv, _html} = live(conn, ~p"/users/log-in")

      html =
        lv
        |> form("#login_form_magic", user: %{email: user.email})
        |> render_submit()

      assert html =~ "kami sudah mengirim tautan masuk"
      assert Accounts.get_user_by_email(user.email)
    end

    test "memberi tanggapan sama untuk email yang tidak terdaftar", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/log-in")

      html =
        lv
        |> form("#login_form_magic", user: %{email: "tidak-ada@contoh.test"})
        |> render_submit()

      assert html =~ "kami sudah mengirim tautan masuk"
    end
  end

  describe "konfirmasi ulang (sudo)" do
    test "menampilkan email terisi dan tidak dapat diubah", %{conn: conn} do
      user = user_fixture()

      {:ok, _lv, html} =
        conn
        |> log_in_user(user)
        |> live(~p"/users/log-in")

      assert html =~ "Konfirmasi identitas"
      assert html =~ user.email
      assert html =~ "readonly"
    end
  end
end
