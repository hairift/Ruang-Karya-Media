defmodule RuangKarya.ProjectsTest do
  @moduledoc """
  Pengujian context proyek: pembuatan, keanggotaan tim, tonggak, dan pembaruan.
  """

  use RuangKarya.DataCase, async: true

  import RuangKarya.AccountsFixtures
  import RuangKarya.ProjectsFixtures

  alias RuangKarya.Projects

  describe "create_project/2" do
    test "membuat proyek dengan slug unik dan pemilik sebagai anggota" do
      user = user_fixture()
      project = project_fixture(user, %{title: "Studio Tipografi"})

      assert String.starts_with?(project.slug, "studio-tipografi")
      assert project.user_id == user.id
      assert Projects.member?(project, user)
      assert Projects.can_manage?(project, user)
    end

    test "menambahkan akhiran bila slug sudah dipakai" do
      user = user_fixture()
      pertama = project_fixture(user, %{title: "Ruang Baca"})
      kedua = project_fixture(user, %{title: "Ruang Baca"})

      assert pertama.slug != kedua.slug
    end

    test "menolak judul kosong" do
      user = user_fixture()
      assert {:error, changeset} = Projects.create_project(user, %{title: ""})
      assert errors_on(changeset).title
    end
  end

  describe "visibilitas proyek" do
    test "proyek privat hanya terlihat pemilik" do
      pemilik = user_fixture()
      lain = user_fixture()
      project = project_fixture(pemilik, %{is_public: false})

      assert Projects.can_view?(project, pemilik)
      refute Projects.can_view?(project, lain)
      refute Projects.can_view?(project, nil)
    end

    test "proyek publik dapat dilihat siapa pun" do
      project = project_fixture(user_fixture())
      assert Projects.can_view?(project, nil)
    end
  end

  describe "anggota tim" do
    setup do
      %{pemilik: user_fixture(), anggota: user_fixture()}
    end

    test "menambah dan mengeluarkan anggota", %{pemilik: pemilik, anggota: anggota} do
      project = project_fixture(pemilik)

      assert {:ok, _} = Projects.add_member(project, anggota, "contributor")
      assert Projects.member?(project, anggota)

      assert {:ok, _} = Projects.remove_member(project, anggota.id)
      refute Projects.member?(project, anggota)
    end

    test "pemilik tidak dapat dikeluarkan", %{pemilik: pemilik} do
      project = project_fixture(pemilik)
      assert {:error, :pemilik} = Projects.remove_member(project, pemilik.id)
    end

    test "peran anggota dapat diubah", %{pemilik: pemilik, anggota: anggota} do
      project = project_fixture(pemilik)
      {:ok, _} = Projects.add_member(project, anggota, "contributor")

      assert {:ok, _} = Projects.update_member_role(project, anggota.id, "maintainer")
      assert Projects.can_manage?(project, anggota)
    end
  end

  describe "tonggak" do
    test "menambah dan menyelesaikan tonggak" do
      project = project_fixture(user_fixture())

      assert {:ok, tonggak} = Projects.add_milestone(project, %{title: "Rilis alpha"})
      refute tonggak.completed_at

      assert {:ok, tonggak} = Projects.toggle_milestone(project, tonggak.id)
      assert tonggak.completed_at

      assert {:ok, _} = Projects.delete_milestone(project, tonggak.id)
    end

    test "menolak tonggak tanpa judul" do
      project = project_fixture(user_fixture())
      assert {:error, changeset} = Projects.add_milestone(project, %{title: ""})
      assert errors_on(changeset).title
    end
  end

  describe "pembaruan proyek" do
    test "menambah dan menghapus pembaruan" do
      pemilik = user_fixture()
      project = project_fixture(pemilik)

      assert {:ok, pembaruan} =
               Projects.add_update(project, pemilik, %{body: "Menyelesaikan halaman beranda."})

      assert {:ok, _} = Projects.delete_update(project, pembaruan.id, pemilik)
    end

    test "anggota lain tidak dapat menghapus pembaruan orang lain" do
      pemilik = user_fixture()
      lain = user_fixture()
      project = project_fixture(pemilik)
      {:ok, _} = Projects.add_member(project, lain, "contributor")

      {:ok, pembaruan} = Projects.add_update(project, pemilik, %{body: "Catatan pemilik."})

      assert {:error, :tidak_diizinkan} =
               Projects.delete_update(project, pembaruan.id, lain)
    end
  end

  describe "daftar proyek" do
    test "menyaring berdasarkan kata kunci dan status" do
      user = user_fixture()
      project = project_fixture(user, %{title: "Arsip Fotografi", status: "completed"})

      assert Enum.any?(Projects.list_projects(query: "fotografi"), &(&1.id == project.id))
      assert Enum.any?(Projects.list_projects(status: "completed"), &(&1.id == project.id))
    end

    test "menghitung proyek milik pengguna" do
      user = user_fixture()
      _ = project_fixture(user)
      assert Projects.count_user_projects(user.id) == 1
    end
  end
end
