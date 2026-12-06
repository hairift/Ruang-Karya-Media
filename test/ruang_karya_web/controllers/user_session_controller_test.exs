defmodule RuangKaryaWeb.UserSessionControllerTest do
  @moduledoc """
  Pengujian pengendali sesi: masuk dengan kata sandi, masuk dengan tautan surel,
  dan keluar. Pengujian juga memastikan pesan kesalahan tidak membocorkan
  keberadaan akun.
  """

  use RuangKaryaWeb.ConnCase, async: true

  import RuangKarya.AccountsFixtures
  alias RuangKarya.Accounts

  setup do
    %{unconfirmed_user: unconfirmed_user_fixture(), user: user_fixture()}
  end

  describe "POST /users/log-in dengan email dan kata sandi" do
    test "memasukkan pengguna dan mengarahkan ke beranda", %{conn: conn, user: user} do
      user = set_password(user)

      conn =
        post(conn, ~p"/users/log-in", %{
          "user" => %{"email" => user.email, "password" => valid_user_password()}
        })

      assert get_session(conn, :user_token)
      assert redirected_to(conn) == ~p"/feed"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "Berhasil masuk"
    end

    test "menyimpan pilihan ingat saya", %{conn: conn, user: user} do
      user = set_password(user)

      conn =
        post(conn, ~p"/users/log-in", %{
          "user" => %{
            "email" => user.email,
            "password" => valid_user_password(),
            "remember_me" => "true"
          }
        })

      assert conn.resp_cookies["_ruang_karya_web_user_remember_me"]
      assert redirected_to(conn) == ~p"/feed"
    end

    test "menghormati alamat tujuan semula", %{conn: conn, user: user} do
      user = set_password(user)

      conn =
        conn
        |> init_test_session(user_return_to: "/bookmarks")
        |> post(~p"/users/log-in", %{
          "user" => %{"email" => user.email, "password" => valid_user_password()}
        })

      assert redirected_to(conn) == "/bookmarks"
    end

    test "mengembalikan pesan yang sama untuk kredensial salah", %{conn: conn, user: user} do
      conn =
        post(conn, ~p"/users/log-in", %{
          "user" => %{"email" => user.email, "password" => "kata-sandi-salah"}
        })

      assert Phoenix.Flash.get(conn.assigns.flash, :error) == "Email atau kata sandi tidak cocok."
      assert redirected_to(conn) == ~p"/users/log-in"
      refute get_session(conn, :user_token)
    end

    test "tidak membedakan email tidak dikenal dan kata sandi salah", %{conn: conn} do
      conn =
        post(conn, ~p"/users/log-in", %{
          "user" => %{"email" => "tidak-ada@contoh.test", "password" => "kata-sandi-salah"}
        })

      assert Phoenix.Flash.get(conn.assigns.flash, :error) == "Email atau kata sandi tidak cocok."
    end
  end

  describe "POST /users/log-in dengan tautan surel" do
    test "memasukkan pengguna", %{conn: conn, user: user} do
      {token, _hashed_token} = generate_user_magic_link_token(user)

      conn = post(conn, ~p"/users/log-in", %{"user" => %{"token" => token}})

      assert get_session(conn, :user_token)
      assert redirected_to(conn) == ~p"/feed"
    end

    test "mengonfirmasi pengguna yang belum terverifikasi", %{conn: conn, unconfirmed_user: user} do
      {token, _hashed_token} = generate_user_magic_link_token(user)
      refute user.confirmed_at

      conn =
        post(conn, ~p"/users/log-in", %{
          "user" => %{"token" => token},
          "_action" => "confirmed"
        })

      assert get_session(conn, :user_token)
      assert redirected_to(conn) == ~p"/feed"
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "berhasil dikonfirmasi"
      assert Accounts.get_user!(user.id).confirmed_at
    end

    test "menolak tautan yang tidak valid", %{conn: conn} do
      conn = post(conn, ~p"/users/log-in", %{"user" => %{"token" => "tidak-valid"}})

      assert Phoenix.Flash.get(conn.assigns.flash, :error) ==
               "Tautan tidak valid atau sudah kedaluwarsa."

      assert redirected_to(conn) == ~p"/users/log-in"
    end
  end

  describe "DELETE /users/log-out" do
    test "mengeluarkan pengguna", %{conn: conn, user: user} do
      conn = conn |> log_in_user(user) |> delete(~p"/users/log-out")

      assert redirected_to(conn) == ~p"/"
      refute get_session(conn, :user_token)
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "telah keluar"
    end

    test "tetap berhasil bila pengguna belum masuk", %{conn: conn} do
      conn = delete(conn, ~p"/users/log-out")

      assert redirected_to(conn) == ~p"/"
      refute get_session(conn, :user_token)
      assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "telah keluar"
    end
  end
end
