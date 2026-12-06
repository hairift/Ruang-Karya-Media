defmodule RuangKarya.Storage.Local do
  @moduledoc """
  Adapter penyimpanan lokal.

  Berkas disimpan di bawah `priv/static/uploads` mengikuti pola
  `tahun/bulan/nama-acak.ekstensi`. Nama berkas dibuat ulang sepenuhnya dari
  nilai acak sehingga nama asli dari pengguna tidak pernah dipakai sebagai
  jalur, yang menghilangkan risiko path traversal.
  """

  @behaviour RuangKarya.Storage

  @akar "uploads"

  @impl true
  def simpan(nama, isi, _opts \\ []) do
    ekstensi = ekstensi_aman(nama)

    if is_nil(ekstensi) do
      {:error, :ekstensi_tidak_diizinkan}
    else
      sekarang = DateTime.utc_now()
      folder = Path.join([@akar, "#{sekarang.year}", bulan(sekarang.month)])
      nama_berkas = nama_acak() <> ekstensi
      relatif = Path.join(folder, nama_berkas)
      absolut = absolut(relatif)

      with :ok <- File.mkdir_p(Path.dirname(absolut)),
           :ok <- File.write(absolut, isi) do
        {:ok, relatif}
      end
    end
  end

  @impl true
  def hapus(path) do
    case absolut(path) do
      nil ->
        {:error, :jalur_tidak_valid}

      absolut ->
        case File.rm(absolut) do
          :ok -> :ok
          {:error, :enoent} -> :ok
          error -> error
        end
    end
  end

  @impl true
  def baca(path) do
    case absolut(path) do
      nil -> {:error, :jalur_tidak_valid}
      absolut -> File.read(absolut)
    end
  end

  @impl true
  def url(nil), do: nil
  def url(path), do: "/" <> String.replace(path, "\\", "/")

  @doc "Direktori akar penyimpanan pada disk."
  def direktori_akar do
    Path.join(:code.priv_dir(:ruang_karya), "static")
  end

  defp absolut(path) do
    path = String.replace(path, "\\", "/")

    if String.starts_with?(path, @akar <> "/") or path == @akar do
      Path.join(direktori_akar(), path)
    else
      nil
    end
  end

  defp bulan(bulan) when bulan < 10, do: "0#{bulan}"
  defp bulan(bulan), do: "#{bulan}"

  defp nama_acak do
    :crypto.strong_rand_bytes(16)
    |> Base.url_encode64(padding: false)
    |> String.replace(~r/[^A-Za-z0-9]/, "")
  end

  # Ekstensi yang boleh disimpan. Daftar ini sengaja eksplisit: berkas dengan
  # ekstensi lain ditolak, sehingga tidak ada cara menyimpan skrip yang dapat
  # dieksekusi dari direktori unggahan.
  @ekstensi_diizinkan ~w(.jpg .jpeg .png .gif .webp .pdf .txt .csv .zip .doc .docx .xls .xlsx .ppt .pptx)

  defp ekstensi_aman(nama) do
    ekstensi = nama |> Path.extname() |> String.downcase()

    if ekstensi in @ekstensi_diizinkan do
      if ekstensi == ".jpeg", do: ".jpg", else: ekstensi
    else
      nil
    end
  end
end
