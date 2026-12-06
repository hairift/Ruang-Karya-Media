defmodule RuangKarya.Repo do
  use Ecto.Repo,
    otp_app: :ruang_karya,
    adapter: Ecto.Adapters.MyXQL
end
