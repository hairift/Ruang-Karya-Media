defmodule RuangKarya.MessagingTest do
  @moduledoc """
  Pengujian perpesanan: percakapan langsung, grup, isi pesan, reaksi, dan
  pembacaan.
  """

  use RuangKarya.DataCase, async: true

  import RuangKarya.AccountsFixtures

  alias RuangKarya.Messaging

  describe "percakapan langsung" do
    setup do
      %{pengguna: user_fixture(), lawan: user_fixture()}
    end

    test "membuat percakapan baru sekali saja", %{pengguna: pengguna, lawan: lawan} do
      assert {:ok, percakapan} = Messaging.find_or_create_direct(pengguna, lawan)
      refute percakapan.is_group

      assert {:ok, sama} = Messaging.find_or_create_direct(pengguna, lawan)
      assert sama.id == percakapan.id

      assert {:ok, sama_juga} = Messaging.find_or_create_direct(lawan, pengguna)
      assert sama_juga.id == percakapan.id
    end

    test "menolak percakapan dengan diri sendiri", %{pengguna: pengguna} do
      assert {:error, :diri_sendiri} = Messaging.find_or_create_direct(pengguna, pengguna)
    end

    test "percakapan hanya dapat dibuka anggotanya", %{pengguna: pengguna, lawan: lawan} do
      {:ok, percakapan} = Messaging.find_or_create_direct(pengguna, lawan)
      orang_lain = user_fixture()

      assert Messaging.get_conversation(percakapan.id, pengguna)
      assert Messaging.get_conversation(percakapan.id, lawan)
      refute Messaging.get_conversation(percakapan.id, orang_lain)
    end
  end

  describe "grup" do
    setup do
      %{pembuat: user_fixture(), a: user_fixture(), b: user_fixture()}
    end

    test "membuat grup dengan anggota", %{pembuat: pembuat, a: a, b: b} do
      assert {:ok, grup} = Messaging.create_group(pembuat, "Tim Editorial", [a.id, b.id])
      assert grup.is_group
      assert grup.title == "Tim Editorial"
      assert length(Messaging.member_ids(grup.id)) == 3
    end

    test "menolak grup tanpa anggota lain", %{pembuat: pembuat} do
      assert {:error, :anggota_kurang} = Messaging.create_group(pembuat, "Sendiri", [])
    end

    test "mengganti nama grup", %{pembuat: pembuat, a: a} do
      {:ok, grup} = Messaging.create_group(pembuat, "Nama Awal", [a.id])
      assert {:ok, grup} = Messaging.rename_group(grup, "Nama Baru")
      assert grup.title == "Nama Baru"
    end
  end

  describe "pesan" do
    setup do
      pengguna = user_fixture()
      lawan = user_fixture()
      {:ok, percakapan} = Messaging.find_or_create_direct(pengguna, lawan)
      %{pengguna: pengguna, lawan: lawan, percakapan: percakapan}
    end

    test "mengirim pesan dan menampilkannya pada daftar", %{pengguna: pengguna, percakapan: c} do
      assert {:ok, pesan} = Messaging.send_message(pengguna, c, %{body: "Halo, apa kabar?"})
      assert pesan.body == "Halo, apa kabar?"

      daftar = Messaging.list_messages(c.id)
      assert Enum.any?(daftar, &(&1.id == pesan.id))
    end

    test "menolak pesan kosong", %{pengguna: pengguna, percakapan: c} do
      assert {:error, :pesan_kosong} = Messaging.send_message(pengguna, c, %{body: "   "})
    end

    test "menolak pesan dari bukan anggota", %{percakapan: c} do
      orang_lain = user_fixture()
      assert {:error, :tidak_diizinkan} = Messaging.send_message(orang_lain, c, %{body: "Halo?"})
    end

    test "menghitung pesan belum dibaca lalu menandainya terbaca", %{
      pengguna: pengguna,
      lawan: lawan,
      percakapan: c
    } do
      {:ok, _} = Messaging.send_message(pengguna, c, %{body: "Satu"})
      {:ok, _} = Messaging.send_message(pengguna, c, %{body: "Dua"})

      assert Messaging.total_unread(lawan) == 2

      Messaging.mark_read(lawan, c)
      assert Messaging.total_unread(lawan) == 0
    end

    test "menambahkan dan menghapus reaksi", %{pengguna: pengguna, lawan: lawan, percakapan: c} do
      {:ok, pesan} = Messaging.send_message(pengguna, c, %{body: "Lihat ini."})

      assert {:ok, :ditambahkan} = Messaging.add_reaction(lawan, pesan, "👍")
      pesan = Messaging.get_message(pesan.id, lawan)
      assert Enum.any?(pesan.reactions, &(&1.emoji == "👍"))

      assert {:ok, :dihapus} = Messaging.remove_reaction(lawan, pesan, "👍")
      pesan = Messaging.get_message(pesan.id, lawan)
      refute Enum.any?(pesan.reactions, &(&1.emoji == "👍"))
    end

    test "menghapus pesan sendiri", %{pengguna: pengguna, percakapan: c} do
      {:ok, pesan} = Messaging.send_message(pengguna, c, %{body: "Salah kirim."})
      assert {:ok, pesan} = Messaging.delete_message(pengguna, pesan)

      # Penghapusan bersifat lunak: isi pesan dikosongkan dan waktunya dicatat.
      assert is_nil(pesan.body)
      assert pesan.deleted_at
    end

    test "tidak dapat menghapus pesan orang lain", %{
      pengguna: pengguna,
      lawan: lawan,
      percakapan: c
    } do
      {:ok, pesan} = Messaging.send_message(pengguna, c, %{body: "Milik saya."})
      assert {:error, :tidak_diizinkan} = Messaging.delete_message(lawan, pesan)
    end
  end

  describe "daftar percakapan" do
    test "memuat pesan terakhir dan jumlah belum dibaca" do
      pengguna = user_fixture()
      lawan = user_fixture()
      {:ok, c} = Messaging.find_or_create_direct(pengguna, lawan)
      {:ok, _} = Messaging.send_message(lawan, c, %{body: "Halo dari lawan."})

      [entri] = Messaging.list_conversations(pengguna)
      assert entri.conversation.id == c.id
      assert entri.pesan_terakhir.body == "Halo dari lawan."
      assert entri.belum_dibaca == 1
      assert entri.lawan.user.id == lawan.id
    end
  end
end
