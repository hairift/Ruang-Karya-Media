defmodule RuangKarya.Kategori do
  @moduledoc """
  Katalog kategori konten yang dipakai bersama oleh postingan dan proyek.

  Slug disimpan di database agar stabil terhadap perubahan label, sementara
  label Bahasa Indonesia dipakai pada antarmuka.
  """

  @daftar [
    {"programming", "Pemrograman"},
    {"ui_ux", "Desain UI/UX"},
    {"photography", "Fotografi"},
    {"illustration", "Ilustrasi"},
    {"graphic_design", "Desain Grafis"},
    {"writing", "Penulisan"},
    {"video_motion", "Video dan Motion"},
    {"architecture", "Arsitektur"},
    {"creative_projects", "Proyek Kreatif"},
    {"others", "Lainnya"}
  ]

  @peta Map.new(@daftar)
  @slug Map.keys(@peta)

  @doc "Daftar kategori sebagai pasangan `{slug, label}`."
  def daftar, do: @daftar

  @doc "Daftar slug kategori."
  def slug, do: @slug

  @doc "Label yang dapat dibaca manusia untuk sebuah slug."
  def label(nil), do: "Tanpa kategori"
  def label(slug), do: Map.get(@peta, slug, slug)

  @doc "Mengembalikan `true` bila slug merupakan kategori yang dikenal."
  def valid?(slug), do: Map.has_key?(@peta, slug)

  @doc "Pilihan untuk elemen `select` pada formulir."
  def opsi, do: Enum.map(@daftar, fn {slug, label} -> {label, slug} end)
end
