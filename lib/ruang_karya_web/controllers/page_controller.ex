defmodule RuangKaryaWeb.PageController do
  @moduledoc """
  Halaman publik yang dirender langsung dari server.

  Halaman muka dan halaman tentang tidak memerlukan status interaktif, sehingga
  dirender sebagai HTML biasa agar dapat diindeks mesin pencari dan tampil lebih
  cepat pada kunjungan pertama.
  """

  use RuangKaryaWeb, :controller

  alias RuangKarya.{Accounts, Posts, Projects}

  @doc """
  Halaman muka.

  Memuat sorotan proyek, tagar populer, dan angka ringkas platform. Seluruh data
  diambil dari context sehingga aturan visibilitas tetap berlaku.
  """
  def home(conn, _params) do
    render(conn, :home,
      page_title: "Ruang untuk berkarya dan bertumbuh bersama",
      sorotan_proyek: Projects.list_featured(3),
      tagar_populer: Posts.list_popular_hashtags(8),
      jumlah_kreator: Accounts.count_users(),
      jumlah_karya: Projects.count_projects(),
      jumlah_tulisan: Posts.count_published(),
      meta_description:
        "RUANGKARYA mempertemukan kreator, developer, dan desainer untuk membagikan karya, " <>
          "membangun portofolio, meminta umpan balik, dan menemukan rekan kolaborasi."
    )
  end

  @doc "Halaman tentang platform, prinsip desain, dan teknologi yang dipakai."
  def about(conn, _params) do
    render(conn, :about,
      page_title: "Tentang RUANGKARYA",
      meta_description:
        "Alasan RUANGKARYA dibuat, prinsip yang dipegang, dan cara platform ini dibangun " <>
          "memakai Elixir, Phoenix LiveView, dan MariaDB.",
      jumlah_kreator: Accounts.count_users(),
      jumlah_karya: Projects.count_projects(),
      jumlah_tulisan: Posts.count_published(),
      versi: versi_aplikasi()
    )
  end

  # Versi diambil dari metadata aplikasi agar halaman ini tidak pernah
  # menampilkan nomor yang berbeda dari `mix.exs`.
  defp versi_aplikasi do
    case Application.spec(:ruang_karya, :vsn) do
      nil -> "1.0.2"
      versi -> to_string(versi)
    end
  end
end
