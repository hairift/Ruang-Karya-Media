defmodule RuangKaryaWeb.UserLive.ConfirmationTest do
  @moduledoc """
  Pengujian halaman konfirmasi akun melalui tautan surel.
  """

  use RuangKaryaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import RuangKarya.AccountsFixtures

  alias RuangKarya.Accounts

  describe "halaman konfirmasi" do
    test "menampilkan halaman untuk pengguna yang belum terverifikasi", %{conn: conn} do
      user = unconfirmed_user_fixture()

      {:ok, _lv, html} =
        live(conn, ~p"/users/log-in/#{token_untuk(user)}")

      assert html =~ "Konfirmasi akun Anda"
      assert html =~ user.email
      assert html =~ "Konfirmasi dan tetap masuk"
    end

    test "menampilkan tombol masuk untuk pengguna yang sudah terverifikasi", %{conn: conn} do
      user = user_fixture()

      {:ok, _lv, html} =
        live(conn, ~p"/users/log-in/#{token_untuk(user)}")

      assert html =~ "Tautan masuk siap dipakai"
      assert html =~ user.email
    end

    test "mengalihkan ke halaman masuk untuk token tidak valid", %{conn: conn} do
      assert {:error, {:live_redirect, %{to: "/users/log-in"}}} =
               live(conn, ~p"/users/log-in/token-tidak-valid")
    end

    test "menyertakan token pada formulir konfirmasi", %{conn: conn} do
      user = unconfirmed_user_fixture()
      token = token_untuk(user)

      {:ok, lv, _html} = live(conn, ~p"/users/log-in/#{token}")

      html = render(lv)
      assert html =~ "confirmation_form"
      assert html =~ "Konfirmasi saja"

      # Token hanya dapat dipakai sekali: setelah ditukar, tautan tidak berlaku lagi.
      assert {:ok, {user, _}} = Accounts.login_user_by_magic_link(token)
      assert user.confirmed_at
      assert Accounts.get_user_by_magic_link_token(token) == nil
    end
  end

  defp token_untuk(user) do
    extract_user_token(fn url -> Accounts.deliver_login_instructions(user, url) end)
  end
end
