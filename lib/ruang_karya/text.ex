defmodule RuangKarya.Text do
  @moduledoc """
  Pengurai teks postingan untuk keperluan tampilan.

  Teks dipecah menjadi segmen terstruktur: teks biasa, tautan, tagar, dan
  sebutan pengguna. Pemecahan dilakukan di sisi server sehingga tampilan tidak
  memerlukan `innerHTML` dan seluruh isi tetap lolos escaping HEEx.
  """

  @pola ~r"(https?://[^\s]+|#[A-Za-z0-9_]{2,60}|@[A-Za-z0-9_]{3,30})"

  @doc """
  Memecah teks menjadi daftar segmen.

  Setiap segmen berupa tuple `{:teks | :tautan | :tagar | :sebutan, nilai}`.
  """
  def segmen(nil), do: []
  def segmen(""), do: []

  def segmen(teks) when is_binary(teks) do
    @pola
    |> Regex.split(teks, include_captures: true, trim: false)
    |> Enum.reject(&(&1 == ""))
    |> Enum.map(&klasifikasi/1)
  end

  defp klasifikasi(token) do
    cond do
      String.starts_with?(token, "http://") or String.starts_with?(token, "https://") ->
        {:tautan, token}

      String.starts_with?(token, "#") ->
        {:tagar, String.trim_leading(token, "#")}

      String.starts_with?(token, "@") ->
        {:sebutan, String.trim_leading(token, "@")}

      true ->
        {:teks, token}
    end
  end

  @doc """
  Membuat ringkasan teks dengan batas panjang.

  Pemotongan dilakukan pada batas kata agar tidak memutus kata di tengah.
  """
  def ringkas(teks, batas \\ 160)

  def ringkas(nil, _batas), do: ""

  def ringkas(teks, batas) when is_binary(teks) do
    teks = String.trim(teks)

    if String.length(teks) <= batas do
      teks
    else
      teks
      |> String.slice(0, batas)
      |> potong_pada_kata()
      |> Kernel.<>("...")
    end
  end

  defp potong_pada_kata(teks) do
    case String.split(teks, " ") do
      [_satu] -> teks
      bagian -> bagian |> Enum.drop(-1) |> Enum.join(" ")
    end
  end

  @doc "Jumlah kata pada teks."
  def jumlah_kata(nil), do: 0

  def jumlah_kata(teks) do
    teks |> String.split(~r/\s+/, trim: true) |> length()
  end

  @doc "Perkiraan waktu baca dalam menit, minimal satu menit."
  def waktu_baca(nil), do: 1

  def waktu_baca(teks) do
    max(div(jumlah_kata(teks), 200), 1)
  end
end
