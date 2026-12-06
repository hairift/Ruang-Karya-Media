defmodule RuangKaryaWeb.Presence do
  @moduledoc """
  Pelacakan kehadiran pengguna melalui Phoenix Presence.

  Setiap proses LiveView yang aktif mendaftarkan diri dengan topik per
  pengguna. Status online dihitung dari ada atau tidaknya metadata pada topik
  tersebut, sehingga tidak memerlukan tabel tambahan di database.
  """

  use Phoenix.Presence,
    otp_app: :ruang_karya,
    pubsub_server: RuangKarya.PubSub

  @doc "Topik presence untuk seorang pengguna."
  def topik(user_id), do: "pengguna:#{user_id}"

  @doc "Menandai pengguna sedang online pada proses pemanggil."
  def lacak(%{id: user_id} = user, metadata \\ %{}) do
    track(self(), topik(user_id), user_id, Map.put(metadata, :nama, user.display_name))
  end

  @doc "Memeriksa apakah pengguna sedang online."
  def online?(user_id) do
    case get_by_key(topik(user_id), user_id) do
      %{metas: [_ | _]} -> true
      _ -> false
    end
  end

  @doc "Daftar id pengguna yang sedang online dari kumpulan id tertentu."
  def daftar_online(user_ids) do
    user_ids
    |> Enum.filter(&online?/1)
    |> MapSet.new()
  end

  @doc "Waktu aktivitas terakhir yang tercatat pada presence."
  def terakhir_aktif(user_id) do
    case get_by_key(topik(user_id), user_id) do
      %{metas: [meta | _]} -> Map.get(meta, :online_at)
      _ -> nil
    end
  end
end
