defmodule RuangKarya.Accounts.Scope do
  @moduledoc """
  Defines the scope of the caller to be used throughout the app.

  The `RuangKarya.Accounts.Scope` allows public interfaces to receive
  information about the caller, such as if the call is initiated from an
  end-user, and if so, which user. Additionally, such a scope can carry fields
  such as "super user" or other privileges for use in authorization checks,
  or to ensure specific code paths can only be accessed for a given scope.

  It is useful for logging as well as for scoping pubsub subscriptions and
  broadcasts when a caller subscribes to an interface or performs a particular
  action.

  Feel free to extend the fields on this struct to fit the needs of
  growing application requirements.
  """

  alias RuangKarya.Accounts.User

  defstruct user: nil

  @doc """
  Membuat scope untuk pengguna yang diberikan.

  Pengunjung anonim tetap memperoleh struct scope dengan `user` bernilai `nil`.
  Dengan begitu template dan LiveView dapat membaca `current_scope.user` tanpa
  pemeriksaan tambahan, dan tidak ada halaman publik yang gagal dirender hanya
  karena pengunjung belum masuk.
  """
  def for_user(%User{} = user) do
    %__MODULE__{user: user}
  end

  def for_user(nil), do: %__MODULE__{}
end
