defmodule RuangKarya.Accounts do
  @moduledoc """
  Context untuk autentikasi dan pengelolaan akun.

  Menangani pendaftaran, sesi, verifikasi email, pengaturan ulang kata sandi,
  perubahan identitas, penonaktifan, dan penghapusan akun. Seluruh operasi yang
  menyentuh lebih dari satu tabel dijalankan dalam transaksi.
  """

  import Ecto.Query, warn: false

  alias RuangKarya.Repo
  alias RuangKarya.Accounts.{User, UserToken, UserNotifier}

  ## Pengambilan data

  @doc "Mengambil pengguna berdasarkan email."
  def get_user_by_email(email) when is_binary(email) do
    Repo.get_by(User, email: email)
  end

  @doc """
  Mengambil pengguna berdasarkan email dan kata sandi.

  Mengembalikan `nil` bila kredensial tidak cocok atau akun tidak aktif.
  """
  def get_user_by_email_and_password(email, password)
      when is_binary(email) and is_binary(password) do
    user = Repo.get_by(User, email: email)

    if User.valid_password?(user, password) and User.aktif?(user) do
      user
    end
  end

  @doc "Mengambil pengguna berdasarkan id, menghasilkan `Ecto.NoResultsError` bila tidak ada."
  def get_user!(id), do: Repo.get!(User, id)

  @doc "Mengambil pengguna berdasarkan id."
  def get_user(id), do: Repo.get(User, id)

  @doc "Mengambil pengguna berdasarkan username, tanpa membedakan kapitalisasi."
  def get_user_by_username(username) when is_binary(username) do
    username = User.normalisasi_username(username)
    Repo.get_by(User, username: username)
  end

  @doc "Mengambil pengguna beserta profil, pengaturan, keahlian, dan tautan."
  def get_user_with_profile(id) do
    Repo.one(
      from u in User,
        where: u.id == ^id,
        preload: [:profile, :setting, :skills, :links]
    )
  end

  @doc "Mengambil pengguna beserta profil berdasarkan username."
  def get_user_with_profile_by_username(username) do
    username = User.normalisasi_username(username)

    Repo.one(
      from u in User,
        where: u.username == ^username,
        preload: [:profile, :setting, :skills, :links]
    )
  end

  ## Pendaftaran

  @doc """
  Mendaftarkan pengguna baru.

  Selain baris pengguna, fungsi ini membuat profil kosong, pengaturan bawaan,
  dan preferensi notifikasi agar seluruh antarmuka memiliki data awal.
  """
  def register_user(attrs) do
    Repo.transact(fn ->
      with {:ok, user} <-
             %User{}
             |> User.registration_changeset(attrs)
             |> Repo.insert() do
        {:ok, _profil} = RuangKarya.Profiles.ensure_profile(user)
        {:ok, _pengaturan} = RuangKarya.Profiles.ensure_settings(user)
        {:ok, _preferensi} = RuangKarya.Notifications.ensure_preferences(user)
        {:ok, user}
      end
    end)
  end

  @doc """
  Mengembalikan changeset pendaftaran untuk ditampilkan pada formulir.
  """
  def change_user_registration(user, attrs \\ %{}, opts \\ []) do
    User.registration_changeset(user, attrs, opts)
  end

  ## Sudo mode

  @doc """
  Memeriksa apakah pengguna berada pada mode sudo.

  Mode sudo aktif bila autentikasi terakhir terjadi dalam 20 menit terakhir.
  Batas dapat diubah melalui argumen kedua (dalam menit, bernilai negatif).
  """
  def sudo_mode?(user, minutes \\ -20)

  def sudo_mode?(%User{authenticated_at: ts}, minutes) when is_struct(ts, DateTime) do
    DateTime.after?(ts, DateTime.add(DateTime.utc_now(), minutes, :minute))
  end

  def sudo_mode?(_user, _minutes), do: false

  ## Perubahan identitas

  @doc "Changeset untuk mengubah email."
  def change_user_email(user, attrs \\ %{}, opts \\ []) do
    User.email_changeset(user, attrs, opts)
  end

  @doc """
  Memperbarui email pengguna berdasarkan token konfirmasi.

  Token yang sah langsung dihapus agar tidak dapat dipakai ulang.
  """
  def update_user_email(user, token) do
    context = "change:#{user.email}"

    Repo.transact(fn ->
      with {:ok, query} <- UserToken.verify_change_email_token_query(token, context),
           %UserToken{sent_to: email} <- Repo.one(query),
           {:ok, user} <- Repo.update(User.email_changeset(user, %{email: email})),
           {_count, _result} <-
             Repo.delete_all(from(UserToken, where: [user_id: ^user.id, context: ^context])) do
        {:ok, user}
      else
        _ -> {:error, :transaction_aborted}
      end
    end)
  end

  @doc "Changeset untuk mengubah username."
  def change_username(user, attrs \\ %{}) do
    User.username_changeset(user, attrs)
  end

  @doc "Menyimpan perubahan username."
  def update_username(user, attrs) do
    user
    |> User.username_changeset(attrs)
    |> Repo.update()
  end

  @doc "Changeset untuk mengubah nama tampilan."
  def change_display_name(user, attrs \\ %{}) do
    User.display_name_changeset(user, attrs)
  end

  @doc "Menyimpan perubahan nama tampilan."
  def update_display_name(user, attrs) do
    user
    |> User.display_name_changeset(attrs)
    |> Repo.update()
  end

  ## Kata sandi

  @doc "Changeset untuk mengubah kata sandi."
  def change_user_password(user, attrs \\ %{}, opts \\ []) do
    User.password_changeset(user, attrs, opts)
  end

  @doc """
  Memperbarui kata sandi dan membatalkan seluruh token yang ada.

  Mengembalikan `{:ok, {user, token_kedaluwarsa}}`.
  """
  def update_user_password(user, attrs) do
    user
    |> User.password_changeset(attrs)
    |> update_user_and_delete_all_tokens()
  end

  ## Sesi

  @doc "Membuat token sesi baru untuk pengguna."
  def generate_user_session_token(user) do
    {token, user_token} = UserToken.build_session_token(user)
    Repo.insert!(user_token)
    token
  end

  @doc "Mengambil pengguna berdasarkan token sesi bertanda tangan."
  def get_user_by_session_token(token) do
    case get_user_with_session_inserted_at(token) do
      {user, _inserted_at} -> user
      nil -> nil
    end
  end

  @doc """
  Mengambil pengguna beserta waktu token sesi dibuat.

  Waktu tersebut dipakai untuk memutuskan apakah sesi perlu diperbarui tanpa
  memaksa pengguna masuk ulang.

  Profil ikut dimuat karena hampir setiap halaman menampilkan foto profil
  pengguna yang sedang masuk. Tanpa pemuatan awal ini, komponen avatar akan
  jatuh ke inisial huruf meskipun pengguna sudah mengunggah foto.
  """
  def get_user_with_session_inserted_at(token) do
    {:ok, query} = UserToken.verify_session_token_query(token)

    case Repo.one(query) do
      {user, inserted_at} -> {Repo.preload(user, :profile), inserted_at}
      nil -> nil
    end
  end

  @doc "Mengambil pengguna berdasarkan token tautan ajaib."
  def get_user_by_magic_link_token(token) do
    with {:ok, query} <- UserToken.verify_magic_link_token_query(token),
         {user, _token} <- Repo.one(query) do
      user
    else
      _ -> nil
    end
  end

  @doc """
  Memproses login melalui tautan ajaib.

  Pengguna yang belum terverifikasi akan langsung dikonfirmasi dan seluruh
  token lamanya dibatalkan.
  """
  def login_user_by_magic_link(token) do
    {:ok, query} = UserToken.verify_magic_link_token_query(token)

    case Repo.one(query) do
      {%User{confirmed_at: nil} = user, _token} ->
        # Tautan dikirim ke alamat surel pemilik akun, sehingga membuka tautan
        # sudah membuktikan kepemilikan alamat tersebut. Kata sandi yang dibuat
        # saat pendaftaran tidak dihapus agar pengguna tetap dapat masuk dengan
        # kata sandi setelah konfirmasi.
        user
        |> User.confirm_changeset()
        |> update_user_and_delete_all_tokens()

      {user, token} ->
        Repo.delete!(token)
        {:ok, {user, []}}

      nil ->
        {:error, :not_found}
    end
  end

  @doc "Mengirim instruksi perubahan email ke alamat baru."
  def deliver_user_update_email_instructions(%User{} = user, current_email, update_email_url_fun)
      when is_function(update_email_url_fun, 1) do
    {encoded_token, user_token} = UserToken.build_email_token(user, "change:#{current_email}")

    Repo.insert!(user_token)
    UserNotifier.deliver_update_email_instructions(user, update_email_url_fun.(encoded_token))
  end

  @doc "Mengirim tautan masuk ke email pengguna."
  def deliver_login_instructions(%User{} = user, magic_link_url_fun)
      when is_function(magic_link_url_fun, 1) do
    {encoded_token, user_token} = UserToken.build_email_token(user, "login")
    Repo.insert!(user_token)
    UserNotifier.deliver_login_instructions(user, magic_link_url_fun.(encoded_token))
  end

  ## Pengaturan ulang kata sandi

  @doc """
  Mengirim tautan pengaturan ulang kata sandi ke surel pengguna.

  Tautan yang dihasilkan memakai konteks `"reset_password"` sehingga tidak dapat
  dipakai untuk konfirmasi akun maupun perubahan surel. Token hanya berlaku satu
  hari dan dihapus setelah dipakai.

  Pemanggil bertanggung jawab memastikan permintaan tidak membocorkan keberadaan
  akun: fungsi ini hanya dipanggil ketika pengguna benar-benar ditemukan, dan
  antarmuka selalu menampilkan pesan yang sama.
  """
  def deliver_reset_password_instructions(%User{} = user, reset_password_url_fun)
      when is_function(reset_password_url_fun, 1) do
    {encoded_token, user_token} = UserToken.build_email_token(user, "reset_password")
    Repo.insert!(user_token)
    UserNotifier.deliver_reset_password_instructions(user, reset_password_url_fun.(encoded_token))
  end

  @doc """
  Mengambil pengguna berdasarkan token pengaturan ulang kata sandi.

  Mengembalikan `nil` bila token tidak valid, sudah kedaluwarsa, atau sudah
  pernah dipakai.
  """
  def get_user_by_reset_password_token(token) when is_binary(token) do
    with {:ok, query} <- UserToken.verify_reset_password_token_query(token),
         {user, _token} <- Repo.one(query) do
      user
    else
      _ -> nil
    end
  end

  @doc """
  Menyimpan kata sandi baru hasil pengaturan ulang.

  Seluruh token milik pengguna dihapus, termasuk token pengaturan ulang yang baru
  saja dipakai dan seluruh token sesi. Dengan begitu setiap perangkat yang masih
  masuk harus mengautentikasi ulang memakai kata sandi baru.
  """
  def reset_user_password(%User{} = user, attrs) do
    user
    |> User.password_changeset(attrs)
    |> update_user_and_delete_all_tokens()
  end

  @doc "Menghapus token sesi bertanda tangan."
  def delete_user_session_token(token) do
    Repo.delete_all(from(UserToken, where: [token: ^token, context: "session"]))
    :ok
  end

  ## Status dan siklus hidup akun

  @doc """
  Menonaktifkan akun atas permintaan pemiliknya.

  Akun yang nonaktif tidak dapat dipakai untuk masuk. Seluruh token sesi
  dibatalkan agar perangkat lain langsung keluar.
  """
  def deactivate_user(%User{} = user) do
    Repo.transact(fn ->
      with {:ok, user} <- user |> Ecto.Changeset.change(status: "deactivated") |> Repo.update() do
        Repo.delete_all(from t in UserToken, where: t.user_id == ^user.id)
        {:ok, user}
      end
    end)
  end

  @doc "Mengaktifkan kembali akun yang sebelumnya dinonaktifkan pemiliknya."
  def reactivate_user(%User{status: "deactivated"} = user) do
    user |> Ecto.Changeset.change(status: "active") |> Repo.update()
  end

  @doc """
  Menghapus akun beserta seluruh data terkait.

  Penghapusan mengandalkan `ON DELETE CASCADE` pada foreign key, sehingga
  postingan, komentar, pesan, dan relasi sosial ikut terhapus.
  """
  def delete_user(%User{} = user) do
    Repo.delete(user)
  end

  @doc "Memperbarui penanda aktivitas terakhir pengguna."
  def touch_last_seen(%User{} = user) do
    user
    |> Ecto.Changeset.change(last_seen_at: DateTime.utc_now(:second))
    |> Repo.update()
  end

  ## Administrasi

  @doc """
  Mendaftar pengguna dengan dukungan pencarian, filter peran, dan paginasi.

  Opsi yang didukung: `:query`, `:role`, `:status`, `:page`, `:page_size`.
  """
  def list_users(opts \\ []) do
    query = Keyword.get(opts, :query, "")
    role = Keyword.get(opts, :role)
    status = Keyword.get(opts, :status)
    page = max(Keyword.get(opts, :page, 1), 1)
    page_size = Keyword.get(opts, :page_size, 20)

    base = from u in User, order_by: [desc: u.inserted_at]

    base
    |> filter_query(query)
    |> filter_eq(:role, role)
    |> filter_eq(:status, status)
    |> limit(^page_size)
    |> offset(^((page - 1) * page_size))
    |> Repo.all()
  end

  @doc "Menghitung jumlah pengguna dengan filter yang sama seperti `list_users/1`."
  def count_users(opts \\ []) do
    query = Keyword.get(opts, :query, "")
    role = Keyword.get(opts, :role)
    status = Keyword.get(opts, :status)

    from(u in User)
    |> filter_query(query)
    |> filter_eq(:role, role)
    |> filter_eq(:status, status)
    |> Repo.aggregate(:count)
  end

  defp filter_query(query, ""), do: query

  defp filter_query(query, term) do
    pola = "%" <> String.downcase(String.trim(term)) <> "%"

    from u in query,
      where:
        like(fragment("LOWER(?)", u.username), ^pola) or
          like(fragment("LOWER(?)", u.display_name), ^pola) or
          like(fragment("LOWER(?)", u.email), ^pola)
  end

  defp filter_eq(query, _field, nil), do: query
  defp filter_eq(query, _field, ""), do: query
  defp filter_eq(query, field, value), do: from(u in query, where: field(u, ^field) == ^value)

  @doc "Mengubah status akun pengguna. Dipakai oleh panel moderasi."
  def set_user_status(%User{} = user, status, opts \\ []) do
    changeset =
      user
      |> Ecto.Changeset.change(
        status: status,
        suspended_until: Keyword.get(opts, :suspended_until)
      )

    Repo.update(changeset)
  end

  @doc """
  Mengubah peran pengguna.

  Peran hanya dapat diubah oleh administrator, dan pemeriksaan tersebut
  dilakukan di lapisan pemanggil karena perubahan peran bukan urusan context
  akun. Nilai yang diterima adalah `"member"`, `"moderator"`, atau `"admin"`.
  """
  def set_user_role(%User{} = user, peran) when peran in ["member", "moderator", "admin"] do
    user |> Ecto.Changeset.change(role: peran) |> Repo.update()
  end

  def set_user_role(%User{}, _peran), do: {:error, :peran_tidak_dikenal}

  ## Bantuan token

  defp update_user_and_delete_all_tokens(changeset) do
    Repo.transact(fn ->
      with {:ok, user} <- Repo.update(changeset) do
        tokens_to_expire = Repo.all_by(UserToken, user_id: user.id)

        Repo.delete_all(from(t in UserToken, where: t.id in ^Enum.map(tokens_to_expire, & &1.id)))

        {:ok, {user, tokens_to_expire}}
      end
    end)
  end
end
