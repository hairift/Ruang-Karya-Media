defmodule RuangKarya.Search do
  @moduledoc """
  Pencarian lintas entitas.

  Setiap fungsi mengembalikan daftar terbatas agar hasil dapat ditampilkan
  cepat pada halaman pencarian maupun kotak saran. Pencocokan memakai
  `LIKE` yang tidak membedakan kapitalisasi; untuk data berukuran besar,
  indeks FULLTEXT dapat ditambahkan tanpa mengubah antarmuka ini.
  """

  import Ecto.Query, warn: false

  alias RuangKarya.Repo
  alias RuangKarya.Accounts.User
  alias RuangKarya.Posts
  alias RuangKarya.Posts.Hashtag
  alias RuangKarya.Profiles.UserSkill
  alias RuangKarya.Projects

  @batas 10

  @doc """
  Menjalankan pencarian pada seluruh entitas yang didukung.

  Mengembalikan map dengan kunci `:pengguna`, `:postingan`, `:proyek`,
  `:tagar`, dan `:keahlian`.
  """
  def semua(term, viewer \\ nil, opts \\ []) do
    if kosong?(term) do
      %{pengguna: [], postingan: [], proyek: [], tagar: [], keahlian: []}
    else
      batas = Keyword.get(opts, :batas, @batas)

      %{
        pengguna: pengguna(term, batas),
        postingan: Posts.search_posts(term, viewer: viewer, page_size: batas),
        proyek: Projects.list_projects(query: term, page_size: batas),
        tagar: tagar(term, batas),
        keahlian: keahlian(term, batas)
      }
    end
  end

  @doc "Mencari pengguna berdasarkan username atau nama tampilan."
  def pengguna(term, limit \\ @batas) do
    pola = pola(term)

    from(u in User,
      where:
        u.status == "active" and
          (like(fragment("LOWER(?)", u.username), ^pola) or
             like(fragment("LOWER(?)", u.display_name), ^pola)),
      order_by: [asc: u.username],
      limit: ^limit,
      preload: [:profile]
    )
    |> Repo.all()
  end

  @doc "Mencari tagar berdasarkan awalan maupun isi."
  def tagar(term, limit \\ @batas) do
    pola = pola(term)

    from(h in Hashtag,
      where: like(h.slug, ^pola) and h.posts_count > 0,
      order_by: [desc: h.posts_count],
      limit: ^limit
    )
    |> Repo.all()
  end

  @doc "Mencari keahlian yang dipakai pengguna lain."
  def keahlian(term, limit \\ @batas) do
    pola = pola(term)

    from(s in UserSkill,
      where: like(fragment("LOWER(?)", s.name), ^pola),
      group_by: s.name,
      order_by: [desc: count(s.id)],
      limit: ^limit,
      select: %{nama: s.name, jumlah: count(s.id)}
    )
    |> Repo.all()
  end

  defp pola(term) do
    "%" <> String.downcase(String.trim(term)) <> "%"
  end

  defp kosong?(nil), do: true
  defp kosong?(term) when is_binary(term), do: String.trim(term) == ""
end
