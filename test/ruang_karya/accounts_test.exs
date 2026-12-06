defmodule RuangKarya.AccountsTest do
  @moduledoc """
  Pengujian context akun: pendaftaran, sesi, tautan surel, dan perubahan
  identitas. Seluruh data dibuat melalui jalur resmi context sehingga aturan
  validasi ikut terverifikasi.
  """

  use RuangKarya.DataCase, async: true

  import RuangKarya.AccountsFixtures

  alias RuangKarya.{Accounts, Repo}
  alias RuangKarya.Accounts.{User, UserToken}

  describe "get_user_by_email/1" do
    test "mengembalikan pengguna bila email terdaftar" do
      user = user_fixture()
      assert Accounts.get_user_by_email(user.email).id == user.id
    end

    test "mengembalikan nil bila email tidak terdaftar" do
      assert Accounts.get_user_by_email("tidak-ada@contoh.test") == nil
    end
  end

  describe "get_user_by_email_and_password/2" do
    setup do
      %{user: set_password(user_fixture())}
    end

    test "mengembalikan pengguna bila email dan kata sandi benar", %{user: user} do
      assert Accounts.get_user_by_email_and_password(user.email, valid_user_password())
    end

    test "mengembalikan nil bila kata sandi salah", %{user: user} do
      refute Accounts.get_user_by_email_and_password(user.email, "kata-sandi-salah-sekali")
    end

    test "mengembalikan nil bila pengguna tidak ada" do
      refute Accounts.get_user_by_email_and_password("hantu@contoh.test", "apa-saja-panjang")
    end
  end

  describe "register_user/1" do
    test "membuat pengguna beserta profil, pengaturan, dan preferensi notifikasi" do
      attrs = valid_user_attributes()

      assert {:ok, user} = Accounts.register_user(attrs)
      assert user.email == attrs.email
      assert user.username == attrs.username
      assert user.display_name == attrs.display_name
      assert user.role == "member"
      assert user.status == "active"
      assert user.hashed_password
      assert is_nil(user.confirmed_at)

      assert RuangKarya.Profiles.get_profile(user)
      assert RuangKarya.Profiles.get_settings(user)
      assert length(RuangKarya.Notifications.list_preferences(user)) > 0
    end

    test "menolak email kosong" do
      attrs = valid_user_attributes(%{email: ""})
      assert {:error, changeset} = Accounts.register_user(attrs)
      assert %{email: ["wajib diisi"]} = errors_on(changeset)
    end

    test "menolak format email yang tidak valid" do
      attrs = valid_user_attributes(%{email: "bukan-email"})
      assert {:error, changeset} = Accounts.register_user(attrs)
      assert errors_on(changeset).email
    end

    test "menolak email yang sudah terdaftar" do
      user = user_fixture()
      attrs = valid_user_attributes(%{email: user.email})

      assert {:error, changeset} = Accounts.register_user(attrs)
      assert %{email: ["sudah terdaftar"]} = errors_on(changeset)
    end

    test "menolak username yang sudah dipakai" do
      user = user_fixture()
      attrs = valid_user_attributes(%{username: user.username})

      assert {:error, changeset} = Accounts.register_user(attrs)
      assert %{username: ["sudah dipakai"]} = errors_on(changeset)
    end

    test "menolak username yang dipakai sistem" do
      attrs = valid_user_attributes(%{username: "admin"})
      assert {:error, changeset} = Accounts.register_user(attrs)
      assert errors_on(changeset).username
    end

    test "menolak username dengan karakter di luar huruf kecil, angka, dan garis bawah" do
      attrs = valid_user_attributes(%{username: "Nama Pengguna!"})
      assert {:error, changeset} = Accounts.register_user(attrs)
      assert errors_on(changeset).username
    end

    test "menormalkan username menjadi huruf kecil" do
      attrs = valid_user_attributes(%{username: "KreatorBaru"})
      assert {:ok, user} = Accounts.register_user(attrs)
      assert user.username == "kreatorbaru"
    end

    test "menolak kata sandi yang terlalu pendek" do
      attrs = valid_user_attributes(%{password: "pendek"})
      assert {:error, changeset} = Accounts.register_user(attrs)
      assert errors_on(changeset).password
    end

    test "menolak nama tampilan yang terlalu pendek" do
      attrs = valid_user_attributes(%{display_name: "A"})
      assert {:error, changeset} = Accounts.register_user(attrs)
      assert errors_on(changeset).display_name
    end

    test "tidak menyimpan kata sandi mentah" do
      attrs = valid_user_attributes()
      assert {:ok, user} = Accounts.register_user(attrs)

      tersimpan = Repo.get!(User, user.id)
      refute tersimpan.hashed_password == attrs.password
      assert Bcrypt.verify_pass(attrs.password, tersimpan.hashed_password)
    end
  end

  describe "pengambilan pengguna" do
    test "mengambil pengguna berdasarkan id" do
      user = user_fixture()
      assert Accounts.get_user!(user.id).id == user.id
      assert Accounts.get_user(user.id).id == user.id
      assert Accounts.get_user(-1) == nil
    end

    test "mengambil pengguna berdasarkan username tanpa membedakan kapitalisasi" do
      user = user_fixture()
      assert Accounts.get_user_by_username(String.upcase(user.username)).id == user.id
    end

    test "mengambil pengguna beserta profil" do
      user = user_fixture()

      assert %User{profile: %RuangKarya.Profiles.Profile{}} =
               Accounts.get_user_with_profile(user.id)
    end
  end

  describe "token sesi" do
    setup do
      %{user: user_fixture()}
    end

    test "menghasilkan token yang dapat ditukar kembali menjadi pengguna", %{user: user} do
      token = Accounts.generate_user_session_token(user)
      assert Accounts.get_user_by_session_token(token).id == user.id
    end

    test "menolak token yang tidak dikenal" do
      assert Accounts.get_user_by_session_token("token-palsu") == nil
    end

    test "menolak token kedaluwarsa", %{user: user} do
      token = Accounts.generate_user_session_token(user)

      Repo.update_all(
        from(t in UserToken, where: t.user_id == ^user.id),
        set: [inserted_at: ~N[2020-01-01 00:00:00]]
      )

      assert Accounts.get_user_by_session_token(token) == nil
    end

    test "menghapus token sesi", %{user: user} do
      token = Accounts.generate_user_session_token(user)
      assert :ok = Accounts.delete_user_session_token(token)
      assert Accounts.get_user_by_session_token(token) == nil
    end
  end

  describe "tautan surel masuk" do
    setup do
      %{user: unconfirmed_user_fixture()}
    end

    test "mengirim tautan yang memuat token dan mengonfirmasi akun", %{user: user} do
      token =
        extract_user_token(fn url ->
          Accounts.deliver_login_instructions(user, url)
        end)

      assert Accounts.get_user_by_magic_link_token(token).id == user.id
      assert {:ok, {user, _expired}} = Accounts.login_user_by_magic_link(token)
      assert user.confirmed_at
    end

    test "menolak token yang tidak valid" do
      assert Accounts.get_user_by_magic_link_token("palsu") == nil
    end

    test "menolak token kedaluwarsa", %{user: user} do
      token =
        extract_user_token(fn url ->
          Accounts.deliver_login_instructions(user, url)
        end)

      Repo.update_all(
        from(t in UserToken, where: t.user_id == ^user.id),
        set: [inserted_at: ~N[2020-01-01 00:00:00]]
      )

      assert Accounts.get_user_by_magic_link_token(token) == nil
    end
  end

  describe "pengaturan ulang kata sandi" do
    setup do
      %{user: user_fixture()}
    end

    test "mengirim tautan dan mengizinkan penggantian kata sandi", %{user: user} do
      token =
        extract_user_token(fn url ->
          Accounts.deliver_reset_password_instructions(user, url)
        end)

      assert Accounts.get_user_by_reset_password_token(token).id == user.id

      assert {:ok, {updated, _expired}} =
               Accounts.reset_user_password(user, %{password: "kata-sandi-baru-2026"})

      assert Accounts.get_user_by_email_and_password(updated.email, "kata-sandi-baru-2026")
    end

    test "menolak token yang tidak valid" do
      assert Accounts.get_user_by_reset_password_token("palsu") == nil
    end

    test "menolak kata sandi baru yang terlalu pendek", %{user: user} do
      assert {:error, changeset} = Accounts.reset_user_password(user, %{password: "pendek"})
      assert errors_on(changeset).password
    end
  end

  describe "perubahan email" do
    setup do
      %{user: user_fixture()}
    end

    test "mengubah email dengan token yang sah", %{user: user} do
      email_baru = unique_user_email()

      token =
        extract_user_token(fn url ->
          Accounts.deliver_user_update_email_instructions(
            %{user | email: email_baru},
            user.email,
            url
          )
        end)

      assert {:ok, user} = Accounts.update_user_email(user, token)
      assert user.email == email_baru
    end

    test "menolak token yang tidak valid", %{user: user} do
      assert {:error, :transaction_aborted} = Accounts.update_user_email(user, "palsu")
    end

    test "menolak perubahan bila email tidak berubah", %{user: user} do
      changeset = Accounts.change_user_email(user, %{email: user.email})
      assert %{email: ["tidak berubah"]} = errors_on(changeset)
    end
  end

  describe "perubahan kata sandi" do
    setup do
      %{user: user_fixture()}
    end

    test "mengubah kata sandi dan membatalkan token lama", %{user: user} do
      token = Accounts.generate_user_session_token(user)

      assert {:ok, {user, _}} =
               Accounts.update_user_password(user, %{password: "kata-sandi-baru-2026"})

      assert Accounts.get_user_by_email_and_password(user.email, "kata-sandi-baru-2026")
      assert Accounts.get_user_by_session_token(token) == nil
    end

    test "menolak konfirmasi yang tidak sama", %{user: user} do
      changeset =
        Accounts.change_user_password(user, %{
          password: "kata-sandi-baru-2026",
          password_confirmation: "lain-sekali-2026"
        })

      assert %{password_confirmation: ["tidak sama dengan kata sandi"]} = errors_on(changeset)
    end
  end

  describe "perubahan identitas" do
    setup do
      %{user: user_fixture()}
    end

    test "mengubah username", %{user: user} do
      assert {:ok, user} = Accounts.update_username(user, %{username: "nama_baru"})
      assert user.username == "nama_baru"
    end

    test "menolak username yang sudah dipakai pengguna lain", %{user: user} do
      lain = user_fixture()
      assert {:error, changeset} = Accounts.update_username(user, %{username: lain.username})
      assert errors_on(changeset).username
    end

    test "mengubah nama tampilan", %{user: user} do
      assert {:ok, user} = Accounts.update_display_name(user, %{display_name: "Nama Baru"})
      assert user.display_name == "Nama Baru"
    end
  end

  describe "status akun" do
    test "menonaktifkan lalu mengaktifkan kembali akun" do
      user = user_fixture()

      assert {:ok, user} = Accounts.deactivate_user(user)
      assert user.status == "deactivated"
      refute User.aktif?(user)

      assert {:ok, user} = Accounts.reactivate_user(user)
      assert user.status == "active"
      assert User.aktif?(user)
    end

    test "menghapus akun beserta profilnya" do
      user = user_fixture()
      assert {:ok, _} = Accounts.delete_user(user)
      assert Accounts.get_user(user.id) == nil
      assert RuangKarya.Profiles.get_profile(user) == nil
    end
  end

  describe "daftar dan hitungan pengguna" do
    test "menyaring berdasarkan kata kunci, peran, dan status" do
      user = user_fixture(%{display_name: "Penari Bayangan"})
      _lain = user_fixture()
      admin = admin_fixture()

      assert Enum.any?(Accounts.list_users(query: "bayangan"), &(&1.id == user.id))
      assert Enum.map(Accounts.list_users(role: "admin"), & &1.id) == [admin.id]
      assert Accounts.count_users(role: "admin") == 1
      assert Accounts.count_users() >= 3
    end

    test "mengubah peran pengguna" do
      user = user_fixture()
      assert {:ok, user} = Accounts.set_user_role(user, "moderator")
      assert user.role == "moderator"
      assert {:error, :peran_tidak_dikenal} = Accounts.set_user_role(user, "raja")
    end
  end

  describe "aturan peran" do
    test "mengenali administrator dan moderator" do
      assert User.admin?(admin_fixture())
      assert User.moderator?(moderator_fixture())
      refute User.admin?(user_fixture())
      refute User.moderator?(user_fixture())
    end
  end
end
