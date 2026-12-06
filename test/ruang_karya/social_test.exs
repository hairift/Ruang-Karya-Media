defmodule RuangKarya.SocialTest do
  @moduledoc """
  Pengujian relasi sosial: mengikuti, memblokir, dan membisukan.
  """

  use RuangKarya.DataCase, async: true

  import RuangKarya.AccountsFixtures
  import RuangKarya.PostsFixtures

  alias RuangKarya.{Posts, Social}

  describe "mengikuti" do
    setup do
      %{pengguna: user_fixture(), sasaran: user_fixture()}
    end

    test "menambah dan menghapus relasi mengikuti", %{pengguna: pengguna, sasaran: sasaran} do
      refute Social.following?(pengguna, sasaran)

      assert {:ok, _} = Social.follow(pengguna, sasaran)
      assert Social.following?(pengguna, sasaran)
      assert Social.count_followers(sasaran.id) == 1
      assert Social.count_following(pengguna.id) == 1

      assert {:ok, _} = Social.unfollow(pengguna, sasaran)
      refute Social.following?(pengguna, sasaran)
      assert Social.count_followers(sasaran.id) == 0
    end

    test "mengikuti dua kali tidak menggandakan relasi", %{pengguna: pengguna, sasaran: sasaran} do
      assert {:ok, _} = Social.follow(pengguna, sasaran)
      assert {:ok, _} = Social.follow(pengguna, sasaran)
      assert Social.count_followers(sasaran.id) == 1
    end

    test "tidak dapat mengikuti diri sendiri", %{pengguna: pengguna} do
      assert {:error, :diri_sendiri} = Social.follow(pengguna, pengguna)
    end

    test "daftar pengikut dan diikuti memuat profil", %{pengguna: pengguna, sasaran: sasaran} do
      {:ok, _} = Social.follow(pengguna, sasaran)

      assert [%{follower: %{id: id}}] = Social.list_followers(sasaran.id, [])
      assert id == pengguna.id

      assert [%{following: %{id: id2}}] = Social.list_following(pengguna.id, [])
      assert id2 == sasaran.id
    end

    test "pengikut bersama dihitung benar", %{pengguna: pengguna, sasaran: sasaran} do
      lain = user_fixture()
      {:ok, _} = Social.follow(lain, pengguna)
      {:ok, _} = Social.follow(lain, sasaran)

      bersama = Social.mutual_followers(pengguna.id, sasaran.id, 10)
      assert Enum.any?(bersama, &(&1.id == lain.id))
    end
  end

  describe "memblokir" do
    setup do
      %{pengguna: user_fixture(), sasaran: user_fixture()}
    end

    test "memblokir menghapus relasi mengikuti dua arah", %{
      pengguna: pengguna,
      sasaran: sasaran
    } do
      {:ok, _} = Social.follow(pengguna, sasaran)
      {:ok, _} = Social.follow(sasaran, pengguna)

      assert {:ok, _} = Social.block(pengguna, sasaran)
      assert Social.blocked?(pengguna, sasaran)
      refute Social.following?(pengguna, sasaran)
      refute Social.following?(sasaran, pengguna)
    end

    test "postingan pengguna yang diblokir tidak muncul di umpan", %{
      pengguna: pengguna,
      sasaran: sasaran
    } do
      post = post_fixture(sasaran)
      {:ok, _} = Social.block(pengguna, sasaran)

      ids = Posts.feed_latest(viewer: pengguna) |> Enum.map(& &1.id)
      refute post.id in ids
    end

    test "membuka blokir", %{pengguna: pengguna, sasaran: sasaran} do
      {:ok, _} = Social.block(pengguna, sasaran)
      assert {:ok, _} = Social.unblock(pengguna, sasaran)
      refute Social.blocked?(pengguna, sasaran)
    end

    test "tidak dapat memblokir diri sendiri", %{pengguna: pengguna} do
      assert {:error, :diri_sendiri} = Social.block(pengguna, pengguna)
    end
  end

  describe "membisukan" do
    setup do
      %{pengguna: user_fixture(), sasaran: user_fixture()}
    end

    test "postingan yang dibisukan disembunyikan dari umpan", %{
      pengguna: pengguna,
      sasaran: sasaran
    } do
      post = post_fixture(sasaran)
      assert {:ok, _} = Social.mute(pengguna, sasaran)
      assert Social.muted?(pengguna, sasaran)

      ids = Posts.feed_latest(viewer: pengguna) |> Enum.map(& &1.id)
      refute post.id in ids
    end

    test "membatalkan bisu", %{pengguna: pengguna, sasaran: sasaran} do
      {:ok, _} = Social.mute(pengguna, sasaran)
      assert {:ok, _} = Social.unmute(pengguna, sasaran)
      refute Social.muted?(pengguna, sasaran)
    end
  end

  describe "ringkasan hubungan" do
    test "melaporkan status mengikuti dan memblokir" do
      pengguna = user_fixture()
      sasaran = user_fixture()
      {:ok, _} = Social.follow(pengguna, sasaran)

      assert Social.relationship(pengguna, sasaran) == :mengikuti
      assert Social.relationship(sasaran, pengguna) == :belum
      assert Social.relationship(pengguna, pengguna) == :diri_sendiri
    end
  end
end
