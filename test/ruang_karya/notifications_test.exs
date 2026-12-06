defmodule RuangKarya.NotificationsTest do
  @moduledoc """
  Pengujian notifikasi: pembuatan, deduplikasi, preferensi, dan penandaan baca.
  """

  use RuangKarya.DataCase, async: true

  import RuangKarya.AccountsFixtures
  import RuangKarya.PostsFixtures

  alias RuangKarya.Notifications

  defp notifikasi(user, aktor, jenis \\ "new_follower") do
    Notifications.notify(user.id, %{
      type: jenis,
      actor_id: aktor.id,
      subject_type: "user",
      subject_id: aktor.id,
      data: %{"nama" => aktor.display_name}
    })
  end

  describe "pembuatan notifikasi" do
    setup do
      %{penerima: user_fixture(), aktor: user_fixture()}
    end

    test "menyimpan notifikasi baru", %{penerima: penerima, aktor: aktor} do
      assert {:ok, notifikasi} = notifikasi(penerima, aktor)
      assert notifikasi.type == "new_follower"
      assert notifikasi.actor_id == aktor.id
      assert Notifications.unread_count(penerima) == 1
    end

    test "mengabaikan notifikasi untuk diri sendiri", %{penerima: penerima} do
      assert {:ok, :dilewati} = notifikasi(penerima, penerima)
      assert Notifications.unread_count(penerima) == 0
    end

    test "tidak menggandakan notifikasi untuk kejadian yang sama", %{
      penerima: penerima,
      aktor: aktor
    } do
      assert {:ok, %{id: id}} = notifikasi(penerima, aktor)
      assert id

      assert {:ok, _} = notifikasi(penerima, aktor)
      assert Notifications.unread_count(penerima) == 1
    end

    test "menghormati preferensi yang dimatikan", %{penerima: penerima, aktor: aktor} do
      Notifications.update_preference(penerima, "new_follower", %{"in_app" => false})

      assert {:ok, :dilewati} = notifikasi(penerima, aktor)
      assert Notifications.unread_count(penerima) == 0
    end

    test "menyiarkan notifikasi melalui PubSub", %{penerima: penerima, aktor: aktor} do
      Notifications.subscribe(penerima)
      assert {:ok, _} = notifikasi(penerima, aktor)
      assert_receive {:notifikasi_baru, %{type: "new_follower"}}
    end
  end

  describe "preferensi" do
    test "menyediakan seluruh jenis notifikasi" do
      user = user_fixture()
      preferensi = Notifications.list_preferences(user)

      jenis = Enum.map(preferensi, & &1.type)
      assert "new_follower" in jenis
      assert "new_message" in jenis
      assert length(preferensi) == length(RuangKarya.Notifications.Notification.jenis())
    end

    test "memperbarui preferensi" do
      user = user_fixture()

      assert {:ok, preferensi} =
               Notifications.update_preference(user, "post_liked", %{"email" => true})

      assert preferensi.email
      assert preferensi.in_app
    end
  end

  describe "daftar dan penandaan" do
    setup do
      penerima = user_fixture()
      aktor = user_fixture()
      {:ok, _} = notifikasi(penerima, aktor)
      {:ok, _} = notifikasi(penerima, aktor, "new_message")
      %{penerima: penerima}
    end

    test "menampilkan notifikasi terbaru lebih dahulu", %{penerima: penerima} do
      daftar = Notifications.list(penerima)
      assert length(daftar) == 2
      assert hd(daftar).inserted_at
    end

    test "menyaring yang belum dibaca", %{penerima: penerima} do
      [pertama | _] = Notifications.list(penerima)
      {:ok, _} = Notifications.mark_read(penerima, pertama)

      assert length(Notifications.list(penerima, unread_only: true)) == 1
      assert Notifications.unread_count(penerima) == 1
    end

    test "menandai semua terbaca", %{penerima: penerima} do
      Notifications.mark_all_read(penerima)
      assert Notifications.unread_count(penerima) == 0
    end

    test "menghapus notifikasi", %{penerima: penerima} do
      [pertama | _] = Notifications.list(penerima)
      assert {:ok, _} = Notifications.delete(penerima, pertama)
      assert length(Notifications.list(penerima)) == 1
    end

    test "tidak dapat membaca notifikasi milik orang lain", %{penerima: penerima} do
      [pertama | _] = Notifications.list(penerima)
      orang_lain = user_fixture()

      assert Notifications.get_notification(orang_lain, pertama.id) == nil
    end
  end

  describe "integrasi dengan aksi sosial" do
    test "suka postingan membuat notifikasi bagi pemilik" do
      pemilik = user_fixture()
      penyuka = user_fixture()
      post = post_fixture(pemilik)

      {:ok, _} = RuangKarya.Posts.like(penyuka, post)

      assert Notifications.unread_count(pemilik) == 1
      [notifikasi] = Notifications.list(pemilik)
      assert notifikasi.type == "post_liked"
      assert notifikasi.subject_id == post.id
    end

    test "komentar membuat notifikasi bagi pemilik postingan" do
      pemilik = user_fixture()
      pengomentar = user_fixture()
      post = post_fixture(pemilik)

      {:ok, _} =
        RuangKarya.Posts.create_comment(pengomentar, post, %{body: "Masukan untuk Anda."})

      assert Notifications.unread_count(pemilik) == 1
    end
  end
end
