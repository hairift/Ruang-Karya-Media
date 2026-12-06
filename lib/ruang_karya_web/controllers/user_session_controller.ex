defmodule RuangKaryaWeb.UserSessionController do
  @moduledoc """
  Pengendali sesi untuk masuk dan keluar.

  Formulir masuk mengirim permintaan biasa (bukan LiveView) agar kata sandi
  tidak pernah melewati proses LiveView. Pesan kesalahan sengaja disamakan untuk
  email tidak dikenal maupun kata sandi salah, sehingga formulir tidak dapat
  dipakai memeriksa keberadaan akun.
  """

  use RuangKaryaWeb, :controller

  alias RuangKarya.Accounts
  alias RuangKarya.RateLimiter
  alias RuangKaryaWeb.UserAuth

  # Lima percobaan gagal per lima menit untuk kombinasi alamat IP dan email.
  # Batas ini cukup ketat untuk memperlambat percobaan tebak kata sandi, namun
  # tidak mengganggu pengguna yang salah mengetik beberapa kali.
  @batas_masuk 5
  @jendela_masuk 300

  def create(conn, %{"_action" => "confirmed"} = params) do
    create(conn, params, "Akun berhasil dikonfirmasi. Selamat datang.")
  end

  def create(conn, params) do
    create(conn, params, "Berhasil masuk. Selamat datang kembali.")
  end

  # Masuk melalui tautan surel
  defp create(conn, %{"user" => %{"token" => token} = user_params}, info) do
    case Accounts.login_user_by_magic_link(token) do
      {:ok, {user, tokens_to_disconnect}} ->
        UserAuth.disconnect_sessions(tokens_to_disconnect)

        conn
        |> put_flash(:info, info)
        |> UserAuth.log_in_user(user, user_params)

      _ ->
        conn
        |> put_flash(:error, "Tautan tidak valid atau sudah kedaluwarsa.")
        |> redirect(to: ~p"/users/log-in")
    end
  end

  # Masuk dengan email dan kata sandi
  defp create(conn, %{"user" => user_params}, info) do
    %{"email" => email, "password" => password} = user_params
    kunci = kunci_masuk(conn, email)

    case RateLimiter.cek(kunci, @batas_masuk, @jendela_masuk) do
      {:error, :dibatasi} ->
        conn
        |> put_flash(
          :error,
          "Terlalu banyak percobaan masuk. Coba lagi dalam beberapa menit."
        )
        |> put_flash(:email, String.slice(email, 0, 160))
        |> redirect(to: ~p"/users/log-in")

      {:ok, _sisa} ->
        masuk_dengan_sandi(conn, user_params, email, password, info, kunci)
    end
  end

  defp masuk_dengan_sandi(conn, user_params, email, password, info, kunci) do
    if user = Accounts.get_user_by_email_and_password(email, password) do
      # Hitungan dihapus agar pengguna yang berhasil masuk tidak terkena batas
      # pada sesi berikutnya.
      RateLimiter.reset(kunci)

      conn
      |> put_flash(:info, info)
      |> UserAuth.log_in_user(user, user_params)
    else
      conn
      |> put_flash(:error, "Email atau kata sandi tidak cocok.")
      |> put_flash(:email, String.slice(email, 0, 160))
      |> redirect(to: ~p"/users/log-in")
    end
  end

  defp kunci_masuk(conn, email) do
    alamat =
      case conn.remote_ip do
        nil -> "tak-dikenal"
        ip -> ip |> :inet.ntoa() |> to_string()
      end

    "masuk:#{alamat}:#{String.downcase(to_string(email))}"
  end

  def update_password(conn, %{"user" => user_params} = params) do
    user = conn.assigns.current_scope.user
    true = Accounts.sudo_mode?(user)
    {:ok, {_user, expired_tokens}} = Accounts.update_user_password(user, user_params)

    # Seluruh sesi lama diputus agar perangkat lain memakai kata sandi baru.
    UserAuth.disconnect_sessions(expired_tokens)

    conn
    |> put_session(:user_return_to, "/settings")
    |> create(params, "Kata sandi berhasil diperbarui.")
  end

  def delete(conn, _params) do
    conn
    |> put_flash(:info, "Anda telah keluar dari akun.")
    |> UserAuth.log_out_user()
  end
end
