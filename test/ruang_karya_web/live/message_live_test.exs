defmodule RuangKaryaWeb.MessageLiveTest do
  @moduledoc """
  Pengujian pesan langsung dan grup: daftar percakapan, pengiriman, reaksi,
  serta pembatasan akses.
  """

  use RuangKaryaWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias RuangKarya.{Messaging, AccountsFixtures}

  setup :register_and_log_in_user

  defp percakapan_langsung(user, lawan) do
    {:ok, percakapan} = Messaging.find_or_create_direct(user, lawan)
    percakapan
  end

  describe "daftar percakapan" do
    test "menampilkan percakapan yang sudah ada", %{conn: conn, user: user} do
      lawan = AccountsFixtures.user_fixture(%{display_name: "Sinta Larasati"})
      _percakapan = percakapan_langsung(user, lawan)

      {:ok, _view, html} = live(conn, "/messages")

      assert html =~ "Sinta Larasati"
    end

    test "daftar kosong menampilkan ajakan memulai", %{conn: conn} do
      {:ok, _view, html} = live(conn, "/messages")

      assert html =~ "Belum ada"
    end
  end

  describe "ruang percakapan" do
    test "menampilkan pesan yang sudah dikirim", %{conn: conn, user: user} do
      lawan = AccountsFixtures.user_fixture()
      percakapan = percakapan_langsung(user, lawan)

      {:ok, _} =
        Messaging.send_message(lawan, percakapan, %{"body" => "Halo, bagaimana proyeknya?"})

      {:ok, _view, html} = live(conn, "/messages/#{percakapan.id}")

      assert html =~ "Halo, bagaimana proyeknya?"
    end

    test "mengirim pesan baru", %{conn: conn, user: user} do
      lawan = AccountsFixtures.user_fixture()
      percakapan = percakapan_langsung(user, lawan)

      {:ok, view, _html} = live(conn, "/messages/#{percakapan.id}")

      view
      |> form("#pesan_form", message: %{body: "Saya tertarik berkolaborasi."})
      |> render_submit()

      pesan = Messaging.list_messages(percakapan.id)
      assert Enum.any?(pesan, &(&1.body == "Saya tertarik berkolaborasi."))
    end

    test "pesan kosong tidak dikirim", %{conn: conn, user: user} do
      lawan = AccountsFixtures.user_fixture()
      percakapan = percakapan_langsung(user, lawan)

      {:ok, view, _html} = live(conn, "/messages/#{percakapan.id}")

      view
      |> form("#pesan_form", message: %{body: ""})
      |> render_submit()

      assert Messaging.list_messages(percakapan.id) == []
    end

    test "menambahkan reaksi pada pesan", %{conn: conn, user: user} do
      lawan = AccountsFixtures.user_fixture()
      percakapan = percakapan_langsung(user, lawan)
      {:ok, pesan} = Messaging.send_message(lawan, percakapan, %{"body" => "Terima kasih."})

      {:ok, view, _html} = live(conn, "/messages/#{percakapan.id}")

      view
      |> element("button[phx-click='reaksi'][phx-value-id='#{pesan.id}'][phx-value-emoji='👍']")
      |> render_click()

      assert Messaging.get_message(pesan.id, user).reactions != []
    end

    test "menghapus pesan milik sendiri", %{conn: conn, user: user} do
      lawan = AccountsFixtures.user_fixture()
      percakapan = percakapan_langsung(user, lawan)
      {:ok, pesan} = Messaging.send_message(user, percakapan, %{"body" => "Pesan sementara."})

      {:ok, view, _html} = live(conn, "/messages/#{percakapan.id}")

      view
      |> element("button[phx-click='hapus'][phx-value-id='#{pesan.id}']")
      |> render_click()

      assert Messaging.get_message(pesan.id, user).deleted_at
    end

    test "percakapan milik orang lain tidak dapat dibuka", %{conn: conn} do
      lain = AccountsFixtures.user_fixture()
      lawan = AccountsFixtures.user_fixture()
      percakapan = percakapan_langsung(lain, lawan)

      assert {:error, {:live_redirect, %{to: "/messages"}}} =
               live(conn, "/messages/#{percakapan.id}")
    end

    test "percakapan yang tidak ada dialihkan ke daftar", %{conn: conn} do
      assert {:error, {:live_redirect, %{to: "/messages"}}} = live(conn, "/messages/999999")
    end
  end

  describe "grup" do
    test "membuat grup baru dari dialog", %{conn: conn, user: user} do
      anggota = AccountsFixtures.user_fixture()

      {:ok, view, _html} = live(conn, "/messages")

      view
      |> element("button[phx-click='buka_dialog'][phx-value-dialog='grup']")
      |> render_click()

      view
      |> element("input[phx-click='pilih_anggota'][phx-value-id='#{anggota.id}']")
      |> render_click()

      view
      |> form("#form-buat-grup", group: %{judul: "Tim Editorial"})
      |> render_submit()

      assert Enum.any?(
               Messaging.list_conversations(user),
               &(&1.conversation.is_group and &1.conversation.title == "Tim Editorial")
             )
    end

    test "mengganti nama grup oleh anggotanya", %{conn: conn, user: user} do
      anggota = AccountsFixtures.user_fixture()
      {:ok, grup} = Messaging.create_group(user, "Grup Awal", [anggota.id])

      {:ok, view, _html} = live(conn, "/messages/#{grup.id}")

      view
      |> form("form[phx-submit='ganti_nama_grup']", %{judul: "Grup Baru"})
      |> render_submit()

      assert Messaging.get_conversation(grup.id, user).title == "Grup Baru"
    end
  end
end
