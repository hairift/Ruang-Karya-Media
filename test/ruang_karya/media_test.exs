defmodule RuangKarya.MediaTest do
  @moduledoc """
  Pengujian validasi unggahan gambar dan adapter penyimpanan lokal.

  Jenis berkas ditentukan dari magic bytes, bukan dari nama atau
  `content_type`, sehingga berkas yang menyamar tetap ditolak.
  """

  use ExUnit.Case, async: true

  alias RuangKarya.{Media, Storage}

  # PNG 1x1 piksel yang valid, dipakai sebagai bahan uji.
  @png_base64 "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFBQIAX8jx0gAAAABJRU5ErkJggg=="

  defp png_biner, do: Base.decode64!(@png_base64)

  defp unggahan(isi, nama \\ "contoh.png") do
    path = Path.join(System.tmp_dir!(), "rk_uji_#{System.unique_integer([:positive])}_#{nama}")
    File.write!(path, isi)
    on_exit(fn -> File.rm(path) end)
    %Plug.Upload{path: path, filename: nama, content_type: "image/png"}
  end

  describe "deteksi jenis berkas" do
    test "mengenali PNG dari magic bytes" do
      assert {:ok, :png} = Media.deteksi_tipe(png_biner())
    end

    test "mengenali JPEG dari magic bytes" do
      assert {:ok, :jpeg} = Media.deteksi_tipe(<<0xFF, 0xD8, 0xFF, 0xE0, 0::size(64)>>)
    end

    test "mengenali GIF dari magic bytes" do
      assert {:ok, :gif} = Media.deteksi_tipe("GIF89a" <> <<0::size(64)>>)
    end

    test "menolak berkas yang bukan gambar" do
      assert {:error, :format_tidak_didukung} = Media.deteksi_tipe("bukan gambar sama sekali")
    end

    test "menolak SVG dan HTML yang menyamar sebagai gambar" do
      assert {:error, :format_tidak_didukung} = Media.deteksi_tipe("<svg></svg>")
      assert {:error, :format_tidak_didukung} = Media.deteksi_tipe("<html></html>")
    end
  end

  describe "pemrosesan unggahan" do
    test "menghasilkan jalur utama dan thumbnail" do
      unggahan = unggahan(png_biner())

      assert {:ok, hasil} = Media.proses(unggahan)
      assert hasil.path =~ "uploads/"
      assert hasil.thumb_path =~ "uploads/"
      assert hasil.content_type == "image/png"
      assert hasil.width == 1
      assert hasil.height == 1
      assert hasil.byte_size > 0
    end

    test "berkas yang menyamar tetap diproses sesuai isi sebenarnya" do
      # Nama berkas .jpg, tetapi isinya PNG.
      unggahan = unggahan(png_biner(), "menyamar.jpg")

      assert {:ok, hasil} = Media.proses(unggahan)
      assert hasil.content_type == "image/png"
    end

    test "menolak berkas yang bukan gambar" do
      unggahan = unggahan("teks biasa", "dokumen.png")

      assert {:error, :format_tidak_didukung} = Media.proses(unggahan)
    end

    test "menolak berkas melebihi batas ukuran" do
      besar = <<0xFF, 0xD8, 0xFF>> <> :binary.copy(<<0>>, Media.ukuran_maksimal())
      unggahan = unggahan(besar, "besar.jpg")

      assert {:error, :terlalu_besar} = Media.proses(unggahan)
    end

    test "avatar diproses tanpa thumbnail terpisah" do
      unggahan = unggahan(png_biner())

      assert {:ok, hasil} = Media.proses_avatar(unggahan)
      assert hasil.thumb_path == nil
    end
  end

  describe "adapter penyimpanan lokal" do
    test "menyimpan dan membaca kembali berkas" do
      assert {:ok, path} = Storage.simpan("contoh.png", "isi berkas")
      on_exit(fn -> Storage.hapus(path) end)

      assert path =~ "uploads/"
      assert {:ok, "isi berkas"} = Storage.baca(path)
      assert Storage.url(path) == "/" <> path
    end

    test "nama asli tidak dipakai sehingga aman dari path traversal" do
      assert {:ok, path} = Storage.simpan("../../rahasia.png", "isi")
      on_exit(fn -> Storage.hapus(path) end)

      refute path =~ ".."
      refute path =~ "rahasia"
    end

    test "menolak ekstensi yang tidak diizinkan" do
      assert {:error, :ekstensi_tidak_diizinkan} = Storage.simpan("skrip.sh", "echo")
    end

    test "menghapus berkas yang tidak ada tetap berhasil" do
      assert :ok = Storage.hapus("uploads/2099/01/tidak-ada.png")
    end

    test "menolak membaca jalur di luar akar penyimpanan" do
      assert {:error, :jalur_tidak_valid} = Storage.baca("../../mix.exs")
      assert {:error, :jalur_tidak_valid} = Storage.baca("/etc/passwd")
    end
  end
end
