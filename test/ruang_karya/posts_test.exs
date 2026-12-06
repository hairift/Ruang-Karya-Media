defmodule RuangKarya.PostsTest do
  @moduledoc """
  Pengujian context postingan: pembuatan, visibilitas, interaksi sosial, dan
  komentar bertingkat.
  """

  use RuangKarya.DataCase, async: true

  import RuangKarya.AccountsFixtures
  import RuangKarya.PostsFixtures

  alias RuangKarya.{Posts, Social}
  alias RuangKarya.Posts.Comment

  describe "create_post/2" do
    setup do
      %{user: user_fixture()}
    end

    test "membuat postingan terbit dengan waktu terbit", %{user: user} do
      post = post_fixture(user)

      assert post.user_id == user.id
      assert post.status == "published"
      assert post.published_at
      assert post.visibility == "public"
    end

    test "draf tidak memiliki waktu terbit", %{user: user} do
      post = draft_fixture(user)
      assert post.status == "draft"
      assert is_nil(post.published_at)
    end

    test "mengekstrak tagar dari isi postingan", %{user: user} do
      post = post_fixture(user, %{body: "Belajar #elixir dan #phoenix hari ini."})

      tagar = post.hashtags |> Enum.map(& &1.name) |> Enum.sort()
      assert tagar == ["elixir", "phoenix"]
    end

    test "menolak isi kosong", %{user: user} do
      assert {:error, changeset} = Posts.create_post(user, %{body: "", kind: "text"})
      assert errors_on(changeset).body
    end

    test "menolak jenis permintaan umpan balik tanpa jenis umpan balik", %{user: user} do
      assert {:error, changeset} =
               Posts.create_post(user, %{body: "Mohon masukan.", kind: "feedback"})

      assert errors_on(changeset).feedback_type
    end
  end

  describe "visibilitas" do
    setup do
      %{pemilik: user_fixture(), pengunjung: user_fixture()}
    end

    test "postingan publik dapat dilihat siapa pun", %{pemilik: pemilik, pengunjung: tamu} do
      post = post_fixture(pemilik)
      assert Posts.can_view?(post, tamu)
      assert Posts.can_view?(post, nil)
    end

    test "postingan khusus pengikut hanya untuk pengikut", %{pemilik: pemilik, pengunjung: tamu} do
      post = post_fixture(pemilik, %{visibility: "followers"})

      refute Posts.can_view?(post, tamu)

      {:ok, _} = Social.follow(tamu, pemilik)
      assert Posts.can_view?(post, tamu)
    end

    test "postingan privat hanya untuk pemilik", %{pemilik: pemilik, pengunjung: tamu} do
      post = post_fixture(pemilik, %{visibility: "private"})

      refute Posts.can_view?(post, tamu)
      assert Posts.can_view?(post, pemilik)
    end

    test "draf tidak tampil pada umpan publik", %{pemilik: pemilik} do
      _draf = draft_fixture(pemilik, %{body: "Rahasia #draf"})
      umpan = Posts.feed_latest(viewer: pemilik)

      refute Enum.any?(umpan, &(&1.status == "draft"))
    end
  end

  describe "interaksi sosial" do
    setup do
      %{user: user_fixture(), post: nil}
    end

    test "suka dan batal suka memperbarui penghitung", %{user: user} do
      post = post_fixture(user_fixture())

      assert {:ok, :diberi} = Posts.like(user, post)
      assert Posts.liked?(user, post)
      assert Posts.get_post!(post.id).likes_count == 1

      # Menekan suka dua kali tidak menggandakan penghitung.
      assert {:ok, _} = Posts.like(user, post)
      assert Posts.get_post!(post.id).likes_count == 1

      assert {:ok, :dihapus} = Posts.unlike(user, post)
      refute Posts.liked?(user, post)
      assert Posts.get_post!(post.id).likes_count == 0
    end

    test "menyimpan dan melepas simpanan", %{user: user} do
      post = post_fixture(user_fixture())

      assert {:ok, :disimpan} = Posts.bookmark(user, post)
      assert Posts.bookmarked?(user, post)
      assert [%{id: id}] = Posts.list_bookmarks(user, [])
      assert id == post.id

      assert {:ok, :dihapus} = Posts.unbookmark(user, post)
      refute Posts.bookmarked?(user, post)
      assert Posts.list_bookmarks(user, []) == []
    end

    test "membagikan ulang membuat postingan baru yang merujuk asal", %{user: user} do
      asal = post_fixture(user_fixture())

      assert {:ok, repost} = Posts.repost(user, asal)
      assert repost.repost_of_id == asal.id
      assert Posts.reposted?(user, asal)
      assert MapSet.member?(Posts.reposted_post_ids(user, [asal.id]), asal.id)
    end
  end

  describe "komentar" do
    setup do
      %{user: user_fixture(), post: nil}
    end

    test "membuat komentar dan menaikkan penghitung", %{user: user} do
      post = post_fixture(user_fixture())
      komentar = comment_fixture(user, post, %{body: "Bagian atasnya kuat."})

      assert komentar.post_id == post.id
      assert komentar.depth == 0
      assert Posts.get_post!(post.id).comments_count == 1
    end

    test "membatasi kedalaman balasan", %{user: user} do
      post = post_fixture(user_fixture())
      akar = comment_fixture(user, post)
      balasan = comment_fixture(user, post, %{body: "Balasan pertama.", parent_id: akar.id})
      assert balasan.depth == 1

      cucu = comment_fixture(user, post, %{body: "Balasan kedua.", parent_id: balasan.id})
      assert cucu.depth == Comment.kedalaman_maksimal()

      assert {:error, :kedalaman_maksimal} =
               Posts.create_comment(user, post, %{body: "Terlalu dalam.", parent_id: cucu.id})
    end

    test "menolak komentar bila kolom komentar ditutup", %{user: user} do
      post = post_fixture(user_fixture())
      {:ok, post} = Posts.toggle_comments(post)

      assert {:error, :komentar_ditutup} =
               Posts.create_comment(user, post, %{body: "Masih boleh?"})
    end

    test "tanda bantuan hanya dari pengguna lain", %{user: user} do
      pemilik = user_fixture()
      post = post_fixture(pemilik)
      komentar = comment_fixture(pemilik, post)

      assert {:error, :komentar_sendiri} = Posts.mark_helpful(pemilik, komentar)
      assert {:ok, :ditandai} = Posts.mark_helpful(user, komentar)
      assert Posts.helpful_marked?(user, komentar)
      assert Posts.get_comment(komentar.id).helpful_count == 1
    end

    test "menghapus komentar ikut menurunkan penghitung", %{user: user} do
      post = post_fixture(user_fixture())
      komentar = comment_fixture(user, post)

      assert {:ok, _} = Posts.delete_comment(user, komentar)
      assert Posts.get_post!(post.id).comments_count == 0
    end
  end

  describe "umpan" do
    setup do
      %{user: user_fixture()}
    end

    test "umpan mengikuti hanya menampilkan penulis yang diikuti", %{user: user} do
      diikuti = user_fixture()
      lain = user_fixture()

      {:ok, _} = Social.follow(user, diikuti)
      post_diikuti = post_fixture(diikuti)
      _post_lain = post_fixture(lain)

      ids = Posts.feed_following(user, []) |> Enum.map(& &1.id)
      assert post_diikuti.id in ids
      refute Enum.any?(ids, &(&1 not in [post_diikuti.id]))
    end

    test "pencarian postingan mencocokkan isi", %{user: user} do
      post = post_fixture(user, %{body: "Menulis catatan tentang tipografi klasik."})

      hasil = Posts.search_posts("tipografi", viewer: user)
      assert Enum.any?(hasil, &(&1.id == post.id))
    end

    test "tagar populer dihitung dari postingan terbit", %{user: user} do
      _ = post_fixture(user, %{body: "Belajar #tipografi bersama"})
      _ = post_fixture(user, %{body: "Latihan #tipografi lagi"})

      populer = Posts.list_popular_hashtags(5)
      assert Enum.any?(populer, &(&1.name == "tipografi"))
    end

    test "umpan umpan balik hanya memuat permintaan yang masih terbuka", %{user: user} do
      terbuka = feedback_fixture(user)
      selesai = feedback_fixture(user)
      {:ok, _} = Posts.resolve_feedback(selesai)

      ids = Posts.list_open_feedback(viewer: user) |> Enum.map(& &1.id)
      assert terbuka.id in ids
      refute selesai.id in ids
    end
  end

  describe "otorisasi" do
    test "hanya pemilik atau moderator yang dapat mengelola" do
      pemilik = user_fixture()
      lain = user_fixture()
      post = post_fixture(pemilik)

      assert Posts.can_manage?(post, pemilik)
      refute Posts.can_manage?(post, lain)
      assert Posts.can_manage?(post, moderator_fixture())
    end

    test "menyematkan postingan menandai pin" do
      post = post_fixture(user_fixture())
      {:ok, post} = Posts.toggle_pin(post)
      assert post.pinned
      {:ok, post} = Posts.toggle_pin(post)
      refute post.pinned
    end
  end
end
