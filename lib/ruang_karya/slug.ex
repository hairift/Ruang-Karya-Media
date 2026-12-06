defmodule RuangKarya.Slug do
  @moduledoc """
  Pembuat slug yang aman untuk URL.

  Slug dibuat dari judul, lalu diberi akhiran acak pendek. Akhiran ini membuat
  dua proyek dengan judul sama tetap memiliki URL berbeda tanpa perlu
  penomoran berurutan yang dapat bocor informasinya.
  """

  @doc "Mengubah teks menjadi slug dasar berisi huruf kecil, angka, dan tanda hubung."
  def slugify(nil), do: ""

  def slugify(teks) when is_binary(teks) do
    teks
    |> String.downcase()
    |> String.normalize(:nfd)
    |> String.replace(~r/[^a-z0-9\s-]/u, "")
    |> String.trim()
    |> String.replace(~r/[\s-]+/, "-")
    |> String.trim("-")
    |> String.slice(0, 80)
  end

  @doc """
  Membuat slug unik dengan memeriksa ketersediaan melalui fungsi pemeriksa.

  `pemeriksa` adalah fungsi yang menerima slug dan mengembalikan `true` bila
  slug sudah dipakai.
  """
  def unik(teks, pemeriksa) when is_function(pemeriksa, 1) do
    dasar =
      case slugify(teks) do
        "" -> "karya"
        slug -> slug
      end

    kandidat = dasar <> "-" <> acak(6)

    if pemeriksa.(kandidat) do
      unik(teks <> acak(4), pemeriksa)
    else
      kandidat
    end
  end

  defp acak(panjang) do
    :crypto.strong_rand_bytes(8)
    |> Base.url_encode64(padding: false)
    |> String.downcase()
    |> String.replace(~r/[^a-z0-9]/, "")
    |> String.pad_trailing(panjang, "0")
    |> String.slice(0, panjang)
  end
end
