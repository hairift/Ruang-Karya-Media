defmodule RuangKarya.AccountsFixtures do
  @moduledoc """
  Pembantu pengujian untuk membuat data melalui context `RuangKarya.Accounts`.

  Seluruh data dibuat lewat jalur resmi (changeset dan context), bukan dengan
  menyisipkan baris langsung ke basis data. Dengan begitu pengujian ikut
  memverifikasi aturan validasi yang berlaku di aplikasi.
  """

  import Ecto.Query

  alias RuangKarya.Accounts
  alias RuangKarya.Accounts.Scope
  alias RuangKarya.Repo

  @dokumen "Kata-sandi-panjang-123"

  def unique_user_email, do: "pengguna#{System.unique_integer([:positive])}@contoh.test"

  def unique_username do
    "kreator#{System.unique_integer([:positive])}"
  end

  def valid_user_password, do: @dokumen

  def valid_user_attributes(attrs \\ %{}) do
    Enum.into(attrs, %{
      email: unique_user_email(),
      username: unique_username(),
      display_name: "Kreator Contoh",
      password: valid_user_password()
    })
  end

  @doc "Mendaftarkan pengguna tanpa mengonfirmasi alamat emailnya."
  def unconfirmed_user_fixture(attrs \\ %{}) do
    {:ok, user} =
      attrs
      |> valid_user_attributes()
      |> Accounts.register_user()

    user
  end

  @doc "Mendaftarkan pengguna yang alamat emailnya sudah dikonfirmasi."
  def user_fixture(attrs \\ %{}) do
    user = unconfirmed_user_fixture(attrs)

    {:ok, user} =
      user
      |> Ecto.Changeset.change(confirmed_at: DateTime.utc_now(:second))
      |> Repo.update()

    user
  end

  @doc "Membuat pengguna dengan peran moderator."
  def moderator_fixture(attrs \\ %{}) do
    user_fixture(attrs)
    |> ubah_peran("moderator")
  end

  @doc "Membuat pengguna dengan peran administrator."
  def admin_fixture(attrs \\ %{}) do
    user_fixture(attrs)
    |> ubah_peran("admin")
  end

  defp ubah_peran(user, peran) do
    {:ok, user} =
      user
      |> Ecto.Changeset.change(role: peran)
      |> Repo.update()

    user
  end

  def user_scope_fixture do
    user_fixture()
    |> user_scope_fixture()
  end

  def user_scope_fixture(user) do
    Scope.for_user(user)
  end

  @doc "Mengatur kata sandi pengguna menjadi kata sandi bawaan pengujian."
  def set_password(user) do
    {:ok, {user, _expired_tokens}} =
      Accounts.update_user_password(user, %{password: valid_user_password()})

    user
  end

  def extract_user_token(fun) do
    {:ok, captured_email} = fun.(&"[TOKEN]#{&1}[TOKEN]")
    [_, token | _] = String.split(captured_email.text_body, "[TOKEN]")
    token
  end

  def override_token_authenticated_at(token, authenticated_at) when is_binary(token) do
    Repo.update_all(
      from(t in Accounts.UserToken,
        where: t.token == ^token
      ),
      set: [authenticated_at: authenticated_at]
    )
  end

  def generate_user_magic_link_token(user) do
    {encoded_token, user_token} = Accounts.UserToken.build_email_token(user, "login")
    Repo.insert!(user_token)
    {encoded_token, user_token.token}
  end

  def offset_user_token(token, amount_to_add, unit) do
    dt = DateTime.add(DateTime.utc_now(:second), amount_to_add, unit)

    Repo.update_all(
      from(ut in Accounts.UserToken, where: ut.token == ^token),
      set: [inserted_at: dt, authenticated_at: dt]
    )
  end
end
