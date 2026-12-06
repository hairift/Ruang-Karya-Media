defmodule RuangKaryaWeb.UserLive.SettingsTest do
  @moduledoc """
  Pengujian halaman pengaturan akun: identitas, keamanan, notifikasi, tampilan,
  serta alur konfirmasi perubahan email.
  """

  use RuangKaryaWeb.ConnCase, async: true

  import Ecto.Query
  import Phoenix.LiveViewTest
  import RuangKarya.AccountsFixtures

  alias RuangKarya.Accounts

  describe "akses halaman" do
    test "mengalihkan pengunjung yang belum masuk", %{conn: conn} do
      assert {:error, {:redirect, %{to: "/users/log-in"}}} = live(conn, ~p"/settings")
    end

    test "meminta konfirmasi ulang saat kata sandi diubah dari sesi lama", %{conn: conn} do
      user = user_fixture()
      conn = log_in_user(conn, user)

      lama = DateTime.add(DateTime.utc_now(:second), -11, :minute)

      RuangKarya.Repo.update_all(
        from(t in RuangKarya.Accounts.UserToken, where: t.user_id == ^user.id),
        set: [authenticated_at: lama]
      )

      {:ok, lv, _html} = live(conn, ~p"/settings?tab=keamanan")

      assert {:error, {:redirect, %{to: "/users/log-in"}}} =
               lv
               |> form("#sandi_form",
                 user: %{
                   password: "kata-sandi-baru-2026",
                   password_confirmation: "kata-sandi-baru-2026"
                 }
               )
               |> render_submit()
    end
  end

  describe "tampilan halaman" do
    test "menampilkan seluruh bagian", %{conn: conn} do
      user = user_fixture()

      {:ok, _lv, html} =
        conn
        |> log_in_user(user)
        |> live(~p"/settings")

      assert html =~ "Identitas akun"
      assert html =~ "Keamanan"
      assert html =~ "Notifikasi"
      assert html =~ "Tampilan"
      assert html =~ user.username
    end

    test "membuka bagian keamanan melalui parameter tab", %{conn: conn} do
      user = user_fixture()

      {:ok, _lv, html} =
        conn
        |> log_in_user(user)
        |> live(~p"/settings?tab=keamanan")

      assert html =~ "Kata sandi"
      assert html =~ "Nonaktifkan akun"
    end
  end

  describe "perubahan identitas" do
    setup do
      user = user_fixture()
      %{user: user, conn: log_in_user(Phoenix.ConnTest.build_conn(), user)}
    end

    test "mengubah username", %{conn: conn, user: user} do
      {:ok, lv, _html} = live(conn, ~p"/settings")

      html =
        lv
        |> form("#username_form", user: %{username: "nama_baru"})
        |> render_submit()

      assert html =~ "Username diperbarui"
      assert Accounts.get_user!(user.id).username == "nama_baru"
    end

    test "menolak username yang sudah dipakai", %{conn: conn} do
      lain = user_fixture()
      {:ok, lv, _html} = live(conn, ~p"/settings")

      html =
        lv
        |> form("#username_form", user: %{username: lain.username})
        |> render_submit()

      assert html =~ "sudah dipakai"
    end

    test "mengubah nama tampilan", %{conn: conn, user: user} do
      {:ok, lv, _html} = live(conn, ~p"/settings")

      html =
        lv
        |> form("#nama_form", user: %{display_name: "Nama Baru Sekali"})
        |> render_submit()

      assert html =~ "Nama tampilan diperbarui"
      assert Accounts.get_user!(user.id).display_name == "Nama Baru Sekali"
    end

    test "mengirim tautan konfirmasi saat email diubah", %{conn: conn, user: user} do
      {:ok, lv, _html} = live(conn, ~p"/settings")

      html =
        lv
        |> form("#email_form", user: %{email: "alamat-baru@contoh.test"})
        |> render_submit()

      assert html =~ "Tautan konfirmasi dikirim"
      # Alamat lama tetap berlaku sampai tautan dibuka.
      assert Accounts.get_user!(user.id).email == user.email
    end
  end

  describe "perubahan kata sandi" do
    test "menyimpan kata sandi baru", %{conn: conn} do
      user = user_fixture()
      conn = log_in_user(conn, user)

      {:ok, lv, _html} = live(conn, ~p"/settings?tab=keamanan")

      html =
        lv
        |> form("#sandi_form",
          user: %{password: "kata-sandi-baru-2026", password_confirmation: "kata-sandi-baru-2026"}
        )
        |> render_submit()

      assert html =~ "Kata sandi diperbarui"
      assert Accounts.get_user_by_email_and_password(user.email, "kata-sandi-baru-2026")
    end

    test "menolak konfirmasi yang tidak sama", %{conn: conn} do
      user = user_fixture()
      conn = log_in_user(conn, user)

      {:ok, lv, _html} = live(conn, ~p"/settings?tab=keamanan")

      html =
        lv
        |> form("#sandi_form",
          user: %{password: "kata-sandi-baru-2026", password_confirmation: "beda-sekali-2026"}
        )
        |> render_submit()

      assert html =~ "tidak sama dengan kata sandi"
    end
  end

  describe "konfirmasi perubahan email" do
    test "memperbarui email dengan token sah", %{conn: conn} do
      user = user_fixture()
      conn = log_in_user(conn, user)
      email_baru = unique_user_email()

      token =
        extract_user_token(fn url ->
          Accounts.deliver_user_update_email_instructions(
            %{user | email: email_baru},
            user.email,
            url
          )
        end)

      {:ok, _lv, html} = live(conn, ~p"/settings/confirm-email/#{token}")

      assert html =~ "Alamat email berhasil diperbarui"
      assert Accounts.get_user!(user.id).email == email_baru
    end

    test "menolak token tidak valid", %{conn: conn} do
      user = user_fixture()
      conn = log_in_user(conn, user)

      {:ok, _lv, html} = live(conn, ~p"/settings/confirm-email/token-palsu")

      assert html =~ "tidak berlaku atau sudah kedaluwarsa"
    end
  end

  describe "notifikasi" do
    test "mengubah preferensi notifikasi", %{conn: conn} do
      user = user_fixture()
      conn = log_in_user(conn, user)

      {:ok, lv, _html} = live(conn, ~p"/settings?tab=notifikasi")

      lv
      |> element("input[phx-value-jenis='new_follower'][phx-value-kolom='email']")
      |> render_click()

      preferensi =
        RuangKarya.Notifications.list_preferences(user)
        |> Enum.find(&(&1.type == "new_follower"))

      assert preferensi.email
    end
  end

  describe "nonaktifkan akun" do
    test "menonaktifkan akun dan keluar dari sesi", %{conn: conn} do
      user = user_fixture()
      conn = log_in_user(conn, user)

      {:ok, lv, _html} = live(conn, ~p"/settings?tab=keamanan")

      assert {:error, {:redirect, %{to: "/"}}} =
               lv
               |> element("button[phx-click='nonaktifkan_akun']")
               |> render_click()

      assert Accounts.get_user!(user.id).status == "deactivated"
    end
  end
end
