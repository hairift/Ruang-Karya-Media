defmodule RuangKarya.CollaborationsTest do
  @moduledoc """
  Pengujian alur kolaborasi: peluang, pendaftaran, penerimaan, dan penolakan.
  """

  use RuangKarya.DataCase, async: true

  import RuangKarya.AccountsFixtures
  import RuangKarya.ProjectsFixtures

  alias RuangKarya.{Collaborations, Projects}

  describe "peluang kolaborasi" do
    setup do
      %{pemilik: user_fixture()}
    end

    test "membuat peluang pada proyek yang dikelola", %{pemilik: pemilik} do
      project = project_fixture(pemilik)
      peluang = opportunity_fixture(pemilik, project)

      assert peluang.project_id == project.id
      assert peluang.status == "open"
      assert "desain" in RuangKarya.Collaborations.Opportunity.daftar_keahlian(peluang)
    end

    test "menolak peluang tanpa judul", %{pemilik: pemilik} do
      project = project_fixture(pemilik)

      assert {:error, changeset} =
               Collaborations.create_opportunity(pemilik, project, %{title: ""})

      assert errors_on(changeset).title
    end

    test "daftar peluang terbuka menyaring kata kunci", %{pemilik: pemilik} do
      project = project_fixture(pemilik)
      peluang = opportunity_fixture(pemilik, project, %{title: "Butuh ilustrator"})

      assert Enum.any?(
               Collaborations.list_opportunities(query: "ilustrator"),
               &(&1.id == peluang.id)
             )
    end

    test "menutup peluang menghapusnya dari daftar terbuka", %{pemilik: pemilik} do
      project = project_fixture(pemilik)
      peluang = opportunity_fixture(pemilik, project)

      assert {:ok, peluang} = Collaborations.close_opportunity(peluang)
      assert peluang.status == "closed"

      ids = Collaborations.list_opportunities([]) |> Enum.map(& &1.id)
      refute peluang.id in ids
    end
  end

  describe "pendaftaran kolaborasi" do
    setup do
      %{pemilik: user_fixture(), pelamar: user_fixture()}
    end

    test "mengirim permintaan dan mencegah duplikasi", %{pemilik: pemilik, pelamar: pelamar} do
      project = project_fixture(pemilik)
      peluang = opportunity_fixture(pemilik, project)

      assert {:ok, permintaan} =
               Collaborations.apply(pelamar, peluang, %{message: "Saya tertarik membantu."})

      assert permintaan.status == "pending"
      assert Collaborations.applied?(peluang, pelamar)

      assert {:error, :sudah_melamar} =
               Collaborations.apply(pelamar, peluang, %{message: "Sekali lagi."})
    end

    test "pemilik tidak dapat mendaftar ke peluangnya sendiri", %{pemilik: pemilik} do
      project = project_fixture(pemilik)
      peluang = opportunity_fixture(pemilik, project)

      assert {:error, :peluang_sendiri} =
               Collaborations.apply(pemilik, peluang, %{message: "Saya pemiliknya."})
    end

    test "menerima permintaan menambahkan pelamar sebagai anggota", %{
      pemilik: pemilik,
      pelamar: pelamar
    } do
      project = project_fixture(pemilik)
      peluang = opportunity_fixture(pemilik, project)
      {:ok, permintaan} = Collaborations.apply(pelamar, peluang, %{message: "Siap bergabung."})

      assert {:ok, permintaan} = Collaborations.accept_request(permintaan, pemilik)
      assert permintaan.status == "accepted"
      assert Projects.member?(Projects.get_project!(project.id), pelamar)
    end

    test "menolak permintaan tidak menambahkan anggota", %{pemilik: pemilik, pelamar: pelamar} do
      project = project_fixture(pemilik)
      peluang = opportunity_fixture(pemilik, project)
      {:ok, permintaan} = Collaborations.apply(pelamar, peluang, %{message: "Coba dulu."})

      assert {:ok, permintaan} = Collaborations.reject_request(permintaan, pemilik)
      assert permintaan.status == "rejected"
      refute Projects.member?(Projects.get_project!(project.id), pelamar)
    end

    test "pelamar dapat membatalkan permintaannya", %{pemilik: pemilik, pelamar: pelamar} do
      project = project_fixture(pemilik)
      peluang = opportunity_fixture(pemilik, project)
      {:ok, permintaan} = Collaborations.apply(pelamar, peluang, %{message: "Mau ikut."})

      assert {:ok, permintaan} = Collaborations.cancel_request(pelamar, permintaan)
      assert permintaan.status == "cancelled"
      refute Collaborations.applied?(peluang, pelamar)
    end

    test "hanya pemilik peluang yang dapat memutuskan", %{pemilik: pemilik, pelamar: pelamar} do
      project = project_fixture(pemilik)
      peluang = opportunity_fixture(pemilik, project)
      {:ok, permintaan} = Collaborations.apply(pelamar, peluang, %{message: "Halo."})

      assert {:error, :tidak_diizinkan} = Collaborations.accept_request(permintaan, pelamar)
    end
  end
end
