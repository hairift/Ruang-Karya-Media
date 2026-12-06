defmodule RuangKarya.Media do
  @moduledoc """
  Validasi dan pengolahan gambar yang diunggah.

  Jenis berkas ditentukan dari magic bytes, bukan dari `content_type` yang
  dikirim peramban, karena nilai tersebut mudah dipalsukan. Gambar kemudian
  didekode, diperkecil bila melebihi lebar maksimum, dan disimpan bersama versi
  thumbnail.

  Pengolahan memakai `StbImage` yang berjalan di dalam VM tanpa layanan
  eksternal. Format yang diterima: JPEG, PNG, dan GIF (frame pertama).
  """

  @ukuran_maksimal 8_000_000
  @ukuran_lampiran 10_000_000
  @lebar_maksimal 1600
  @lebar_thumbnail 640
  @lebar_avatar 400

  @dokumen ~w(.pdf .txt .csv .zip .doc .docx .xls .xlsx .ppt .pptx)

  @tipe_dokumen %{
    ".pdf" => "application/pdf",
    ".txt" => "text/plain",
    ".csv" => "text/csv",
    ".zip" => "application/zip",
    ".doc" => "application/msword",
    ".docx" => "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
    ".xls" => "application/vnd.ms-excel",
    ".xlsx" => "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
    ".ppt" => "application/vnd.ms-powerpoint",
    ".pptx" => "application/vnd.openxmlformats-officedocument.presentationml.presentation"
  }

  @doc "Batas ukuran berkas dalam byte."
  def ukuran_maksimal, do: @ukuran_maksimal

  @doc "Batas ukuran lampiran pesan dalam byte."
  def ukuran_lampiran, do: @ukuran_lampiran

  @doc "Ekstensi yang diterima untuk unggahan gambar."
  def ekstensi_diterima, do: ~w(.jpg .jpeg .png .gif)

  @doc "Ekstensi yang diterima untuk lampiran pesan: gambar dan dokumen."
  def ekstensi_lampiran, do: ekstensi_diterima() ++ @dokumen

  @doc """
  Memproses unggahan gambar.

  Opsi:
  - `:lebar_maksimal` lebar maksimum gambar utama,
  - `:lebar_thumbnail` lebar maksimum thumbnail (0 untuk melewati thumbnail).
  """
  def proses(%Plug.Upload{} = upload, opts \\ []) do
    lebar_maks = Keyword.get(opts, :lebar_maksimal, @lebar_maksimal)
    lebar_thumb = Keyword.get(opts, :lebar_thumbnail, @lebar_thumbnail)

    with {:ok, isi} <- baca(upload),
         :ok <- validasi_ukuran(isi),
         {:ok, tipe} <- deteksi_tipe(isi),
         {:ok, gambar} <- dekode(isi, tipe),
         {:ok, utama} <- siapkan(isi, tipe, gambar, lebar_maks),
         {:ok, path} <- simpan_berkas(utama, tipe),
         {:ok, thumb_path} <- simpan_thumbnail(isi, tipe, gambar, lebar_thumb) do
      {tinggi, lebar, _kanal} = gambar.shape

      {:ok,
       %{
         path: path,
         thumb_path: thumb_path,
         content_type: tipe_konten(tipe),
         byte_size: byte_size(utama),
         width: lebar,
         height: tinggi
       }}
    end
  end

  @doc """
  Memproses gambar profil dengan ukuran persegi dan tanpa thumbnail terpisah.
  """
  def proses_avatar(%Plug.Upload{} = upload) do
    proses(upload, lebar_maksimal: @lebar_avatar, lebar_thumbnail: 0)
  end

  @doc """
  Memproses lampiran pesan: gambar atau dokumen.

  Gambar melewati jalur yang sama dengan unggahan lain sehingga memperoleh
  thumbnail dan diperkecil bila terlalu besar. Dokumen disimpan apa adanya,
  tetapi ekstensinya tetap dibatasi daftar putih dan ukurannya dibatasi
  [#{@ukuran_lampiran}](byte) agar tidak ada berkas asing yang masuk ke direktori
  unggahan.

  Mengembalikan peta dengan `:path`, `:thumb_path`, `:content_type`,
  `:byte_size`, dan `:original_name`.
  """
  def proses_lampiran(%Plug.Upload{} = upload) do
    with {:ok, isi} <- baca(upload),
         :ok <- validasi_ukuran_lampiran(isi) do
      if gambar?(isi) do
        proses_gambar_lampiran(upload, isi)
      else
        proses_dokumen_lampiran(upload, isi)
      end
    end
  end

  defp proses_gambar_lampiran(upload, _isi) do
    case proses(upload) do
      {:ok, media} ->
        {:ok, Map.put(media, :original_name, nama_asli(upload.filename))}

      {:error, alasan} ->
        {:error, alasan}
    end
  end

  defp proses_dokumen_lampiran(upload, isi) do
    ekstensi = upload.filename |> Path.extname() |> String.downcase()

    if ekstensi in @dokumen do
      case RuangKarya.Storage.simpan(upload.filename, isi) do
        {:ok, path} ->
          {:ok,
           %{
             path: path,
             thumb_path: nil,
             content_type: Map.get(@tipe_dokumen, ekstensi, "application/octet-stream"),
             byte_size: byte_size(isi),
             original_name: nama_asli(upload.filename)
           }}

        {:error, _} ->
          {:error, :gagal_menyimpan}
      end
    else
      {:error, :format_tidak_didukung}
    end
  end

  defp gambar?(isi) do
    match?({:ok, _}, deteksi_tipe(isi))
  end

  defp validasi_ukuran_lampiran(isi) do
    if byte_size(isi) > @ukuran_lampiran do
      {:error, :terlalu_besar}
    else
      :ok
    end
  end

  # Nama asli hanya dipakai sebagai teks yang ditampilkan, tidak pernah sebagai
  # jalur berkas. Karakter kendali dan garis miring dibuang agar tidak merusak
  # tata letak maupun tautan.
  defp nama_asli(nama) when is_binary(nama) do
    nama
    |> Path.basename()
    |> String.replace(~r/[[:cntrl:]\/\\]/, "")
    |> String.slice(0, 120)
  end

  defp nama_asli(_), do: "berkas"

  defp baca(%Plug.Upload{path: path}) do
    case File.read(path) do
      {:ok, isi} -> {:ok, isi}
      {:error, _} -> {:error, :tidak_dapat_dibaca}
    end
  end

  defp validasi_ukuran(isi) do
    if byte_size(isi) > @ukuran_maksimal do
      {:error, :terlalu_besar}
    else
      :ok
    end
  end

  @doc """
  Menentukan jenis gambar dari magic bytes.

  Mengembalikan `{:ok, :jpeg | :png | :gif}` atau `{:error, :format_tidak_didukung}`.
  """
  def deteksi_tipe(<<0xFF, 0xD8, 0xFF, _::binary>>), do: {:ok, :jpeg}

  def deteksi_tipe(<<0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, _::binary>>),
    do: {:ok, :png}

  def deteksi_tipe(<<"GIF8", _::binary>>), do: {:ok, :gif}

  def deteksi_tipe(_), do: {:error, :format_tidak_didukung}

  defp dekode(isi, :gif) do
    case StbImage.read_gif_binary(isi) do
      {:ok, [frame | _], _delays} -> {:ok, frame}
      {:error, _} -> {:error, :gambar_rusak}
    end
  end

  defp dekode(isi, tipe) do
    kanal = if tipe == :png, do: 4, else: 3

    case StbImage.read_binary(isi, channels: kanal) do
      {:ok, gambar} -> {:ok, gambar}
      {:error, _} -> {:error, :gambar_rusak}
    end
  end

  defp siapkan(_isi, tipe, gambar, lebar_maks) do
    {tinggi, lebar, _kanal} = gambar.shape

    if lebar <= lebar_maks do
      # Tetap disandikan ulang agar metadata EXIF dan data tak terpakai hilang.
      {:ok, StbImage.to_binary(gambar, format(tipe))}
    else
      tinggi_baru = max(div(tinggi * lebar_maks, lebar), 1)
      diperkecil = StbImage.resize(gambar, tinggi_baru, lebar_maks)
      {:ok, StbImage.to_binary(diperkecil, format(tipe))}
    end
  rescue
    _ -> {:error, :gagal_memproses}
  end

  defp simpan_thumbnail(_isi, _tipe, _gambar, 0), do: {:ok, nil}

  defp simpan_thumbnail(isi, tipe, gambar, lebar_thumb) do
    {tinggi, lebar, _kanal} = gambar.shape

    if lebar <= lebar_thumb do
      with {:ok, path} <- simpan_berkas(StbImage.to_binary(gambar, format(tipe)), tipe) do
        {:ok, path}
      end
    else
      tinggi_baru = max(div(tinggi * lebar_thumb, lebar), 1)
      kecil = StbImage.resize(gambar, tinggi_baru, lebar_thumb)
      simpan_berkas(StbImage.to_binary(kecil, format(tipe)), tipe)
    end
  rescue
    _ ->
      # Thumbnail bersifat pelengkap; bila gagal, gambar utama tetap dipakai.
      simpan_berkas(isi, tipe)
  end

  defp simpan_berkas(biner, tipe) do
    RuangKarya.Storage.simpan("unggahan" <> ekstensi(tipe), biner)
  end

  defp format(:jpeg), do: :jpg
  defp format(:png), do: :png
  defp format(:gif), do: :png

  defp ekstensi(:jpeg), do: ".jpg"
  defp ekstensi(:png), do: ".png"
  defp ekstensi(:gif), do: ".gif"

  defp tipe_konten(:jpeg), do: "image/jpeg"
  defp tipe_konten(:png), do: "image/png"
  defp tipe_konten(:gif), do: "image/gif"

  @doc "Menghapus berkas gambar beserta thumbnail-nya."
  def hapus(nil), do: :ok
  def hapus(path), do: RuangKarya.Storage.hapus(path)
end
