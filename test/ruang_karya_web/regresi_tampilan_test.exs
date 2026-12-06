defmodule RuangKaryaWeb.RegresiTampilanTest do
  @moduledoc """
  Pengujian regresi untuk perbaikan tampilan dan unggahan.

  Setiap kasus di sini mewakili cacat yang pernah muncul di aplikasi, bukan
  sekadar menambah jumlah pengujian:

    * judul dokumen pernah tercetak ganda menjadi "RUANGKARYA · RUANGKARYA";
    * berkas unggahan pernah tersimpan tetapi tidak pernah disajikan sehingga
      gambar tampil rusak;
    * foto profil pengguna yang sedang masuk tidak pernah termuat sehingga
      avatar selalu jatuh ke inisial huruf.
  """

  use RuangKaryaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import RuangKarya.AccountsFixtures

  alias RuangKarya.Accounts
  alias RuangKaryaWeb.Layouts

  describe "judul dokumen" do
    test "halaman tanpa judul hanya memakai nama produk" do
      assert Layouts.judul_dokumen(nil) == "RUANGKARYA"
      assert Layouts.judul_dokumen("") == "RUANGKARYA"
    end

    test "judul halaman diberi akhiran nama produk satu kali" do
      assert Layouts.judul_dokumen("Jelajah") == "Jelajah · RUANGKARYA"
      refute String.contains?(Layouts.judul_dokumen("Jelajah"), "RUANGKARYA · RUANGKARYA")
    end
  end

  describe "penyajian berkas unggahan" do
    test "direktori unggahan termasuk jalur statis yang disajikan" do
      assert "uploads" in RuangKaryaWeb.static_paths()
    end

    test "berkas unggahan dapat diambil lewat endpoint" do
      nama = "uji-regresi-#{System.unique_integer([:positive])}.txt"
      relatif = Path.join(["uploads", nama])
      absolut = Path.join([Application.app_dir(:ruang_karya, "priv/static"), relatif])

      File.mkdir_p!(Path.dirname(absolut))
      File.write!(absolut, "isi uji")
      on_exit(fn -> File.rm(absolut) end)

      conn = get(build_conn(), "/" <> relatif)
      assert conn.status == 200
      assert conn.resp_body == "isi uji"
    end
  end

  describe "pemuatan profil pada sesi" do
    test "pengguna dari token sesi membawa profilnya" do
      pengguna = user_fixture()
      token = Accounts.generate_user_session_token(pengguna)

      termuat = Accounts.get_user_by_session_token(token)
      assert termuat.id == pengguna.id
      assert %RuangKarya.Profiles.Profile{} = termuat.profile
    end
  end

  describe "unggahan pada komposer karya" do
    # Formulir ini pernah memakai `phx-target={@myself}` padahal berupa LiveView,
    # bukan LiveComponent. Halaman tampil normal sampai pengguna memilih berkas,
    # lalu proses LiveView berhenti karena kunci `:myself` tidak ada. Akibatnya
    # gambar tidak pernah terunggah dan halaman tidak merespons lagi.
    test "memilih gambar tidak menghentikan proses LiveView", %{conn: conn} do
      conn = log_in_user(conn, user_fixture())

      {:ok, lv, _html} = live(conn, ~p"/posts/new")

      unggahan =
        file_input(lv, "#post_form", :foto, [
          %{name: "gambar-uji.png", content: png_satu_piksel(), type: "image/png"}
        ])

      assert render_upload(unggahan, "gambar-uji.png") =~ "gambar-uji.png"
      assert Process.alive?(lv.pid)
    end
  end

  # PNG 1×1 piksel yang sah, dipakai agar pengolahan gambar benar-benar berjalan.
  defp png_satu_piksel do
    Base.decode64!(
      "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=="
    )
  end
end
