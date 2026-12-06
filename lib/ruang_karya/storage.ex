defmodule RuangKarya.Storage do
  @moduledoc """
  Abstraksi penyimpanan berkas.

  Context lain tidak pernah menyentuh sistem berkas secara langsung. Semua
  operasi melewati modul ini sehingga penggantian ke object storage yang
  kompatibel S3 cukup dilakukan dengan mengubah konfigurasi adapter dan
  menyediakan modul adapter baru.

  Adapter yang tersedia saat ini:

  - `RuangKarya.Storage.Local` menyimpan berkas pada folder lokal di bawah
    `priv/static/uploads`.
  """

  @typedoc "Lokasi berkas relatif terhadap akar penyimpanan."
  @type path :: String.t()

  @doc "Menyimpan berkas dan mengembalikan lokasi relatifnya."
  @callback simpan(nama :: String.t(), isi :: binary(), opts :: keyword()) ::
              {:ok, path()} | {:error, term()}

  @doc "Menghapus berkas pada lokasi tertentu."
  @callback hapus(path()) :: :ok | {:error, term()}

  @doc "Membaca isi berkas."
  @callback baca(path()) :: {:ok, binary()} | {:error, term()}

  @doc "Mengembalikan URL publik untuk berkas."
  @callback url(path()) :: String.t()

  @doc "Menyimpan berkas menggunakan adapter yang dikonfigurasi."
  def simpan(nama, isi, opts \\ []), do: adapter().simpan(nama, isi, opts)

  @doc "Menghapus berkas menggunakan adapter yang dikonfigurasi."
  def hapus(path), do: adapter().hapus(path)

  @doc "Membaca berkas menggunakan adapter yang dikonfigurasi."
  def baca(path), do: adapter().baca(path)

  @doc "Mengembalikan URL publik untuk berkas."
  def url(nil), do: nil
  def url(path), do: adapter().url(path)

  @doc "Modul adapter yang aktif."
  def adapter do
    Application.get_env(:ruang_karya, __MODULE__, [])
    |> Keyword.get(:adapter, RuangKarya.Storage.Local)
  end
end
