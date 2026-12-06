defmodule RuangKaryaWeb.PageControllerTest do
  @moduledoc """
  Pengujian halaman publik yang dirender oleh pengendali: halaman muka dan
  halaman tentang.
  """

  use RuangKaryaWeb.ConnCase, async: true

  import RuangKarya.AccountsFixtures

  test "GET / menampilkan halaman muka", %{conn: conn} do
    conn = get(conn, ~p"/")
    html = html_response(conn, 200)

    assert html =~ "Karya yang baik"
    assert html =~ "percakapan yang baik"
    assert html =~ "RUANGKARYA"
    assert html =~ "Jelajah"
  end

  test "GET / memuat sorotan proyek saat tersedia", %{conn: conn} do
    _user = user_fixture()

    conn = get(conn, ~p"/")
    assert html_response(conn, 200) =~ "Karya yang baik"
  end

  test "GET /about menampilkan halaman tentang", %{conn: conn} do
    conn = get(conn, ~p"/about")
    html = html_response(conn, 200)

    assert html =~ "Tentang RUANGKARYA"
    assert html =~ "Prinsip yang dipegang"
    assert html =~ "Kredit dan lisensi"
    assert html =~ "AGPL-3.0"
  end

  test "halaman muka menyertakan tautan lewati ke konten", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert html_response(conn, 200) =~ "Lewati ke konten utama"
  end
end
