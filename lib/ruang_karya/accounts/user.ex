defmodule RuangKarya.Accounts.User do
  @moduledoc """
  Skema pengguna.

  Menyimpan kredensial, identitas publik, peran, dan status akun. Kolom peran
  dan status sengaja tidak dimasukkan ke dalam changeset pendaftaran agar tidak
  dapat diubah melalui input pengguna.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @username_format ~r/^[a-z0-9_]{3,30}$/
  @reserved_usernames ~w(
    admin administrator root sistem system support bantuan help api
    ruangkarya official moderasi moderator settings pengaturan explore
    jelajah search cari login masuk register daftar logout keluar
    about tentang profile profil project proyek messages pesan
    notifications notifikasi bookmarks simpanan feed beranda home
  )

  schema "users" do
    field :email, :string
    field :password, :string, virtual: true, redact: true
    field :hashed_password, :string, redact: true
    field :confirmed_at, :utc_datetime
    field :authenticated_at, :utc_datetime, virtual: true

    field :username, :string
    field :display_name, :string
    field :role, :string, default: "member"
    field :status, :string, default: "active"
    field :suspended_until, :utc_datetime
    field :last_seen_at, :utc_datetime

    has_one :profile, RuangKarya.Profiles.Profile
    has_one :setting, RuangKarya.Profiles.UserSetting
    has_many :skills, RuangKarya.Profiles.UserSkill
    has_many :links, RuangKarya.Profiles.UserLink

    timestamps(type: :utc_datetime)
  end

  @doc """
  Changeset untuk pendaftaran akun baru.

  Mewajibkan email, username, nama tampilan, dan kata sandi. Username
  dinormalisasi menjadi huruf kecil agar tidak terjadi duplikasi yang hanya
  berbeda kapitalisasi.
  """
  def registration_changeset(user, attrs, opts \\ []) do
    user
    |> cast(attrs, [:email, :username, :display_name, :password])
    |> update_change(:username, &normalisasi_username/1)
    |> update_change(:display_name, &String.trim/1)
    |> validate_email(opts)
    |> validate_username(opts)
    |> validate_display_name()
    |> validate_password(opts)
  end

  @doc """
  Changeset untuk mengubah email. Email harus benar-benar berubah agar
  perubahan tercatat.
  """
  def email_changeset(user, attrs, opts \\ []) do
    user
    |> cast(attrs, [:email])
    |> validate_email(opts)
    |> validate_email_changed()
  end

  @doc """
  Changeset untuk mengubah username dengan validasi format dan keunikan.
  """
  def username_changeset(user, attrs) do
    user
    |> cast(attrs, [:username])
    |> update_change(:username, &normalisasi_username/1)
    |> validate_username([])
  end

  @doc """
  Changeset untuk mengubah nama tampilan.
  """
  def display_name_changeset(user, attrs) do
    user
    |> cast(attrs, [:display_name])
    |> update_change(:display_name, &String.trim/1)
    |> validate_display_name()
  end

  @doc """
  Changeset untuk mengubah kata sandi.
  """
  def password_changeset(user, attrs, opts \\ []) do
    user
    |> cast(attrs, [:password])
    |> validate_confirmation(:password, message: "tidak sama dengan kata sandi")
    |> validate_password(opts)
  end

  defp validate_email(changeset, opts) do
    changeset =
      changeset
      |> validate_required([:email], message: "wajib diisi")
      |> validate_format(:email, ~r/^[^@,;\s]+@[^@,;\s]+\.[^@,;\s]+$/,
        message: "harus berupa alamat email yang valid"
      )
      |> validate_length(:email, max: 160, message: "maksimal 160 karakter")

    if Keyword.get(opts, :validate_unique, true) do
      changeset
      |> unsafe_validate_unique(:email, RuangKarya.Repo, message: "sudah terdaftar")
      |> unique_constraint(:email, message: "sudah terdaftar")
    else
      changeset
    end
  end

  defp validate_email_changed(changeset) do
    if get_field(changeset, :email) && get_change(changeset, :email) == nil do
      add_error(changeset, :email, "tidak berubah")
    else
      changeset
    end
  end

  defp validate_username(changeset, opts) do
    changeset =
      changeset
      |> validate_required([:username], message: "wajib diisi")
      |> validate_format(:username, @username_format,
        message: "hanya boleh huruf kecil, angka, dan garis bawah (3-30 karakter)"
      )
      |> validate_exclusion(:username, @reserved_usernames,
        message: "sudah dipakai sistem, pilih username lain"
      )

    if Keyword.get(opts, :validate_unique, true) do
      changeset
      |> unsafe_validate_unique(:username, RuangKarya.Repo, message: "sudah dipakai")
      |> unique_constraint(:username, message: "sudah dipakai")
    else
      changeset
    end
  end

  defp validate_display_name(changeset) do
    changeset
    |> validate_required([:display_name], message: "wajib diisi")
    |> validate_length(:display_name, min: 2, max: 60, message: "antara 2 sampai 60 karakter")
  end

  defp validate_password(changeset, opts) do
    changeset
    |> validate_required([:password], message: "wajib diisi")
    |> validate_length(:password,
      min: 12,
      max: 72,
      message: "minimal 12 karakter dan maksimal 72 byte"
    )
    |> maybe_hash_password(opts)
  end

  defp maybe_hash_password(changeset, opts) do
    hash_password? = Keyword.get(opts, :hash_password, true)
    password = get_change(changeset, :password)

    if hash_password? && password && changeset.valid? do
      changeset
      # Bcrypt membatasi panjang kata sandi hingga 72 byte.
      |> validate_length(:password, max: 72, count: :bytes)
      |> put_change(:hashed_password, Bcrypt.hash_pwd_salt(password))
      |> delete_change(:password)
    else
      changeset
    end
  end

  @doc """
  Menandai akun sebagai terverifikasi.
  """
  def confirm_changeset(user) do
    now = DateTime.utc_now(:second)
    change(user, confirmed_at: now)
  end

  @doc """
  Memverifikasi kata sandi.

  Jika pengguna tidak ditemukan atau tidak memiliki kata sandi, pemanggilan
  `Bcrypt.no_user_verify/0` tetap dijalankan untuk menyamakan waktu respons dan
  mengurangi risiko serangan berbasis waktu.
  """
  def valid_password?(%__MODULE__{hashed_password: hashed_password}, password)
      when is_binary(hashed_password) and byte_size(password) > 0 do
    Bcrypt.verify_pass(password, hashed_password)
  end

  def valid_password?(_, _) do
    Bcrypt.no_user_verify()
    false
  end

  @doc "Mengubah username menjadi huruf kecil tanpa spasi di tepi."
  def normalisasi_username(nil), do: nil

  def normalisasi_username(username) when is_binary(username) do
    username |> String.trim() |> String.downcase()
  end

  @doc "Mengembalikan `true` bila pengguna memiliki peran administrator."
  def admin?(%__MODULE__{role: "admin"}), do: true
  def admin?(_), do: false

  @doc "Mengembalikan `true` bila pengguna memiliki akses panel moderasi."
  def moderator?(%__MODULE__{role: role}), do: role in ["admin", "moderator"]
  def moderator?(_), do: false

  @doc "Mengembalikan `true` bila akun aktif dan tidak sedang dibatasi."
  def aktif?(%__MODULE__{status: "active", suspended_until: nil}), do: true

  def aktif?(%__MODULE__{status: "active", suspended_until: until}) do
    DateTime.compare(until, DateTime.utc_now()) == :lt
  end

  def aktif?(_), do: false

  @doc "Nama tampilan yang aman dipakai di antarmuka."
  def nama_tampil(%__MODULE__{display_name: name}) when is_binary(name) and name != "", do: name
  def nama_tampil(%__MODULE__{username: username}), do: username || "Pengguna"
end
