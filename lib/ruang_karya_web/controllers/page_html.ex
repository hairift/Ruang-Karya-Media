defmodule RuangKaryaWeb.PageHTML do
  @moduledoc """
  Template halaman publik yang dirender oleh `RuangKaryaWeb.PageController`.

  Template berada di direktori `page_html/` dan di-embed saat kompilasi sehingga
  tidak ada pembacaan berkas pada saat permintaan.
  """

  use RuangKaryaWeb, :html

  embed_templates "page_html/*"

  @doc """
  Memformat bilangan dengan pemisah ribuan bergaya Indonesia.

  Angka di bawah seribu ditampilkan apa adanya; angka yang lebih besar memakai
  titik sebagai pemisah agar mudah dibaca.
  """
  def format_angka(nilai) when is_integer(nilai) and nilai < 1000, do: Integer.to_string(nilai)

  def format_angka(nilai) when is_integer(nilai) do
    nilai
    |> Integer.to_string()
    |> String.reverse()
    |> String.graphemes()
    |> Enum.chunk_every(3)
    |> Enum.join(".")
    |> String.reverse()
  end

  def format_angka(_), do: "0"
end
