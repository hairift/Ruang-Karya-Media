defmodule RuangKarya.Posts do
  @moduledoc """
  Context untuk postingan, feed, dan interaksi sosial.

  Feed disusun dari query terindeks dan dibatasi per halaman. Penghitung like,
  komentar, repost, dan bookmark disimpan pada tabel `posts` agar feed tidak
  perlu menjalankan agregasi berulang.

  Algoritma "Untuk Anda" bersifat heuristik dan transparan: postingan publik
  dalam tujuh hari terakhir diprioritaskan, lalu diurutkan berdasarkan skor
  interaksi sederhana (`like + komentar x 2 + repost x 3`). Tidak ada model
  pembelajaran mesin di dalamnya.
  """

  import Ecto.Query, warn: false

  alias RuangKarya.Repo
  alias RuangKarya.Accounts.User

  alias RuangKarya.Posts.{
    Post,
    PostMedia,
    Comment,
    Hashtag,
    Like,
    Bookmark,
    CommentHelpful,
    PostHashtag
  }

  alias RuangKarya.{Notifications, Social}

  @page_size 12

  ## Query dasar

  defp preload_ringkas do
    [:hashtags, [user: :profile], [media: :post], [repost_of: [:user, :media]]]
  end

  defp base_query, do: from(p in Post, preload: ^preload_ringkas())

  # Umpan publik hanya memuat postingan terbit. Draf tetap dapat dibuka pemiliknya
  # melalui halaman profil, tetapi tidak boleh muncul di umpan bersama.
  defp only_published(query), do: from(p in query, where: p.status == "published")

  @doc """
  Menyaring postingan sesuai hak lihat pengunjung.

  Pengunjung anonim hanya melihat postingan publik yang sudah terbit. Pengguna
  yang masuk dapat melihat postingan khusus pengikut bila ia termasuk pengikut,
  serta seluruh postingan dan draf miliknya sendiri.
  """
  def scope_visible(query, nil) do
    from p in query, where: p.status == "published" and p.visibility == "public"
  end

  def scope_visible(query, %User{id: id}) do
    mengikuti = Social.following_ids(id)

    from p in query,
      where:
        (p.status == "published" and p.visibility == "public") or
          (p.status == "published" and p.visibility == "followers" and
             (p.user_id == ^id or p.user_id in ^mengikuti)) or
          p.user_id == ^id
  end

  defp exclude_blocked(query, nil), do: query

  defp exclude_blocked(query, %User{} = viewer) do
    case Social.blocked_ids(viewer) do
      [] -> query
      ids -> from p in query, where: p.user_id not in ^ids
    end
  end

  defp exclude_muted(query, nil), do: query

  defp exclude_muted(query, %User{} = viewer) do
    case Social.muted_ids(viewer) do
      [] -> query
      ids -> from p in query, where: p.user_id not in ^ids
    end
  end

  defp paginate(query, opts) do
    page = max(Keyword.get(opts, :page, 1), 1)
    page_size = Keyword.get(opts, :page_size, @page_size)

    from(p in query, limit: ^page_size, offset: ^((page - 1) * page_size))
  end

  ## Feed

  @doc """
  Feed "Untuk Anda". Tanpa pengunjung yang masuk, hasilnya setara feed terbaru.
  """
  def feed_for_you(viewer, opts \\ [])

  def feed_for_you(nil, opts), do: feed_latest(opts)

  def feed_for_you(%User{} = viewer, opts) do
    ambang = DateTime.add(DateTime.utc_now(), -7, :day)
    baru_saja = DateTime.add(DateTime.utc_now(), -1, :day)

    base_query()
    |> scope_visible(viewer)
    |> only_published()
    |> exclude_blocked(viewer)
    |> exclude_muted(viewer)
    |> order_by(
      [p],
      # Karya yang baru terbit selalu di atas agar penulis langsung melihat
      # hasilnya. Tanpa ini postingan baru tanpa suka dan komentar tenggelam di
      # bawah karya lama yang sudah punya interaksi.
      desc: fragment("CASE WHEN ? >= ? THEN 1 ELSE 0 END", p.published_at, ^ambang),
      desc:
        fragment(
          "CASE WHEN ? = ? AND ? >= ? THEN 1 ELSE 0 END",
          p.user_id,
          ^viewer.id,
          p.published_at,
          ^baru_saja
        ),
      desc: fragment("? + ? * 2 + ? * 3", p.likes_count, p.comments_count, p.reposts_count),
      desc: p.published_at
    )
    |> paginate(opts)
    |> Repo.all()
  end

  @doc "Feed dari akun yang diikuti beserta postingan sendiri."
  def feed_following(%User{} = viewer, opts \\ []) do
    ids = [viewer.id | Social.following_ids(viewer)]

    base_query()
    |> scope_visible(viewer)
    |> exclude_blocked(viewer)
    |> exclude_muted(viewer)
    |> where([p], p.user_id in ^ids and p.status == "published")
    |> order_by([p], desc: p.published_at)
    |> paginate(opts)
    |> Repo.all()
  end

  @doc "Feed terbaru dari seluruh postingan publik."
  def feed_latest(opts \\ []) do
    viewer = Keyword.get(opts, :viewer)

    base_query()
    |> scope_visible(viewer)
    |> only_published()
    |> exclude_blocked(viewer)
    |> exclude_muted(viewer)
    |> order_by([p], desc: p.published_at)
    |> paginate(opts)
    |> Repo.all()
  end

  @doc "Feed populer berdasarkan skor interaksi dalam 30 hari terakhir."
  def feed_trending(opts \\ []) do
    viewer = Keyword.get(opts, :viewer)
    ambang = DateTime.add(DateTime.utc_now(), -30, :day)

    base_query()
    |> scope_visible(viewer)
    |> only_published()
    |> exclude_blocked(viewer)
    |> exclude_muted(viewer)
    |> where([p], p.published_at >= ^ambang)
    |> order_by([p],
      desc: fragment("? + ? * 2 + ? * 3", p.likes_count, p.comments_count, p.reposts_count),
      desc: p.published_at
    )
    |> paginate(opts)
    |> Repo.all()
  end

  @doc "Feed berdasarkan tagar."
  def feed_by_hashtag(slug, opts \\ []) do
    viewer = Keyword.get(opts, :viewer)

    base_query()
    |> scope_visible(viewer)
    |> only_published()
    |> exclude_blocked(viewer)
    |> exclude_muted(viewer)
    |> join(:inner, [p], h in assoc(p, :hashtags))
    |> where([_p, h], h.slug == ^slug)
    |> order_by([p], desc: p.published_at)
    |> paginate(opts)
    |> Repo.all()
  end

  @doc "Feed berdasarkan kategori."
  def feed_by_category(category, opts \\ []) do
    viewer = Keyword.get(opts, :viewer)

    base_query()
    |> scope_visible(viewer)
    |> only_published()
    |> exclude_blocked(viewer)
    |> exclude_muted(viewer)
    |> where([p], p.category == ^category)
    |> order_by([p], desc: p.published_at)
    |> paginate(opts)
    |> Repo.all()
  end

  @doc """
  Postingan milik satu pengguna.

  Bila pengunjung adalah pemilik profil, draf dan postingan privat ikut
  ditampilkan.
  """
  def list_user_posts(user_id, viewer \\ nil, opts \\ []) do
    base_query()
    |> scope_visible(viewer)
    |> where([p], p.user_id == ^user_id)
    |> order_by([p], desc: p.pinned, desc: p.published_at)
    |> paginate(opts)
    |> Repo.all()
  end

  @doc "Postingan yang disematkan pada profil pengguna."
  def pinned_posts(user_id, viewer \\ nil) do
    base_query()
    |> scope_visible(viewer)
    |> where([p], p.user_id == ^user_id and p.pinned == true)
    |> order_by([p], desc: p.published_at)
    |> limit(3)
    |> Repo.all()
  end

  @doc "Daftar postingan yang disimpan pengguna."
  def list_bookmarks(%User{} = viewer, opts \\ []) do
    base_query()
    |> scope_visible(viewer)
    |> only_published()
    |> join(:inner, [p], b in Bookmark, on: b.post_id == p.id and b.user_id == ^viewer.id)
    |> order_by([p, b], desc: b.inserted_at)
    |> paginate(opts)
    |> Repo.all()
  end

  ## Pengambilan satu postingan

  defp query_komentar_terdalam do
    from c in Comment,
      order_by: [asc: c.inserted_at],
      preload: [[user: :profile]]
  end

  defp query_komentar_anak do
    from c in Comment,
      order_by: [asc: c.inserted_at],
      preload: [[user: :profile], replies: ^query_komentar_terdalam()]
  end

  defp query_komentar_akar do
    from c in Comment,
      where: is_nil(c.parent_id),
      order_by: [asc: c.inserted_at],
      preload: [[user: :profile], replies: ^query_komentar_anak()]
  end

  @doc "Mengambil postingan beserta relasi yang dibutuhkan halaman detail."
  def get_post!(id) do
    Repo.get!(Post, id)
    |> Repo.preload([
      :hashtags,
      [user: :profile],
      [media: :post],
      [repost_of: [:user, :media]],
      comments: query_komentar_akar()
    ])
  end

  @doc "Mengambil postingan tanpa melempar error."
  def get_post(id) do
    case Repo.get(Post, id) do
      nil -> nil
      post -> Repo.preload(post, preload_ringkas())
    end
  end

  @doc "Memeriksa apakah pengunjung berhak melihat sebuah postingan."
  def can_view?(%Post{} = post, nil) do
    post.status == "published" and post.visibility == "public"
  end

  def can_view?(%Post{} = post, %User{id: id}) do
    cond do
      post.user_id == id -> true
      post.status != "published" -> false
      post.visibility == "public" -> true
      post.visibility == "followers" -> Social.following?(id, post.user_id)
      true -> false
    end
  end

  @doc "Memeriksa apakah pengguna berhak mengubah postingan."
  def can_manage?(%Post{user_id: user_id}, %User{id: user_id}), do: true
  def can_manage?(%Post{}, %User{role: role}) when role in ["admin", "moderator"], do: true
  def can_manage?(_, _), do: false

  ## Pembuatan dan perubahan

  @doc """
  Membuat postingan baru.

  Postingan yang diterbitkan langsung mendapat `published_at`; draf tidak,
  sehingga tidak muncul pada feed.
  """
  def create_post(%User{} = user, attrs) do
    Repo.transact(fn ->
      with {:ok, post} <-
             %Post{user_id: user.id}
             |> Post.changeset(attrs)
             |> put_published_at()
             |> Repo.insert() do
        {:ok, post} = sync_hashtags(post)
        {:ok, Repo.preload(post, preload_ringkas(), force: true)}
      end
    end)
  end

  @doc "Memperbarui postingan milik pengguna."
  def update_post(%Post{} = post, attrs) do
    Repo.transact(fn ->
      with {:ok, post} <-
             post
             |> Post.changeset(attrs)
             |> put_published_at()
             |> Repo.update() do
        {:ok, post} = sync_hashtags(post)
        {:ok, Repo.preload(post, preload_ringkas(), force: true)}
      end
    end)
  end

  defp put_published_at(changeset) do
    if Ecto.Changeset.get_field(changeset, :status) == "published" and
         is_nil(Ecto.Changeset.get_field(changeset, :published_at)) do
      Ecto.Changeset.put_change(changeset, :published_at, DateTime.utc_now(:second))
    else
      changeset
    end
  end

  @doc "Menghapus postingan beserta media dan berkas gambarnya."
  def delete_post(%Post{} = post) do
    media = Repo.all(from m in PostMedia, where: m.post_id == ^post.id)

    with {:ok, post} <- Repo.delete(post) do
      media
      |> Enum.flat_map(&[&1.path, &1.thumb_path])
      |> Enum.reject(&is_nil/1)
      |> Enum.each(&RuangKarya.Storage.hapus/1)

      {:ok, post}
    end
  end

  @doc "Menandai atau melepas pin postingan pada profil."
  def toggle_pin(%Post{} = post) do
    post |> Post.pin_changeset(!post.pinned) |> Repo.update()
  end

  @doc "Membuka atau menutup kolom komentar."
  def toggle_comments(%Post{} = post) do
    post |> Ecto.Changeset.change(comments_locked: !post.comments_locked) |> Repo.update()
  end

  @doc "Menandai permintaan umpan balik sebagai selesai."
  def resolve_feedback(%Post{} = post) do
    post |> Ecto.Changeset.change(feedback_status: "resolved") |> Repo.update()
  end

  ## Media

  @doc "Menambahkan metadata media ke postingan secara berurutan."
  def add_media(%Post{} = post, daftar_media) do
    daftar_media
    |> Enum.with_index()
    |> Enum.reduce_while({:ok, []}, fn {media, index}, {:ok, akumulasi} ->
      attrs = Map.put(media, :position, index)

      case %PostMedia{post_id: post.id} |> PostMedia.changeset(attrs) |> Repo.insert() do
        {:ok, row} -> {:cont, {:ok, [row | akumulasi]}}
        {:error, changeset} -> {:halt, {:error, changeset}}
      end
    end)
    |> case do
      {:ok, rows} -> {:ok, Enum.reverse(rows)}
      error -> error
    end
  end

  @doc "Menghapus satu media dari postingan beserta berkasnya."
  def delete_media(%Post{} = post, media_id) do
    case Repo.get_by(PostMedia, id: media_id, post_id: post.id) do
      nil ->
        {:error, :not_found}

      media ->
        with {:ok, media} <- Repo.delete(media) do
          if media.path, do: RuangKarya.Storage.hapus(media.path)
          if media.thumb_path, do: RuangKarya.Storage.hapus(media.thumb_path)
          {:ok, media}
        end
    end
  end

  @doc """
  Menentukan jenis postingan dari jumlah media.

  Jenis eksplisit dari pengguna selalu diutamakan.
  """
  def infer_kind(attrs) do
    jumlah = attrs |> Map.get("media_count", 0) |> to_integer()
    jenis = Map.get(attrs, "kind")

    cond do
      jenis in Post.jenis() -> jenis
      jumlah >= 2 -> "gallery"
      jumlah == 1 -> "image"
      true -> "text"
    end
  end

  defp to_integer(nilai) when is_integer(nilai), do: nilai
  defp to_integer(nilai) when is_binary(nilai), do: String.to_integer(nilai)
  defp to_integer(_), do: 0

  ## Like

  @doc """
  Memberi like pada postingan.

  Operasi idempoten: like berulang tidak menambah penghitung.
  """
  def like(%User{} = user, %Post{} = post) do
    hasil =
      Repo.transact(fn ->
        # MySQL melaporkan jumlah baris yang sama untuk `INSERT IGNORE`, sehingga
        # keberadaan baris diperiksa lebih dulu agar penghitung tidak dobel.
        if liked?(user, post) do
          {:ok, :sudah_ada}
        else
          Repo.insert_all(Like, [
            %{user_id: user.id, post_id: post.id, inserted_at: DateTime.utc_now(:second)}
          ])

          naikkan_penghitung(post.id, :likes_count, 1)
          {:ok, :diberi}
        end
      end)

    with {:ok, :diberi} <- hasil do
      beritahu(post.user_id, "post_liked", user, "post", post.id, %{
        "post_id" => post.id,
        "ringkas" => ringkas(post.body)
      })
    end

    hasil
  end

  @doc "Menghapus like dari postingan."
  def unlike(%User{} = user, %Post{} = post) do
    Repo.transact(fn ->
      {jumlah, _} =
        Repo.delete_all(from l in Like, where: l.user_id == ^user.id and l.post_id == ^post.id)

      if jumlah > 0, do: naikkan_penghitung(post.id, :likes_count, -1)
      {:ok, :dihapus}
    end)
  end

  @doc "Memeriksa apakah pengguna menyukai postingan."
  def liked?(nil, _post), do: false

  def liked?(%User{} = user, %Post{} = post) do
    Repo.exists?(from l in Like, where: l.user_id == ^user.id and l.post_id == ^post.id)
  end

  @doc "Mengambil id postingan yang disukai pengguna dari kumpulan id tertentu."
  def liked_post_ids(nil, _ids), do: MapSet.new()

  def liked_post_ids(%User{} = user, ids) do
    from(l in Like, where: l.user_id == ^user.id and l.post_id in ^ids, select: l.post_id)
    |> Repo.all()
    |> MapSet.new()
  end

  ## Bookmark

  @doc "Menyimpan postingan ke daftar simpanan."
  def bookmark(%User{} = user, %Post{} = post) do
    Repo.transact(fn ->
      if bookmarked?(user, post) do
        {:ok, :sudah_ada}
      else
        Repo.insert_all(Bookmark, [
          %{user_id: user.id, post_id: post.id, inserted_at: DateTime.utc_now(:second)}
        ])

        naikkan_penghitung(post.id, :bookmarks_count, 1)
        {:ok, :disimpan}
      end
    end)
  end

  @doc "Menghapus postingan dari daftar simpanan."
  def unbookmark(%User{} = user, %Post{} = post) do
    Repo.transact(fn ->
      {jumlah, _} =
        Repo.delete_all(
          from b in Bookmark, where: b.user_id == ^user.id and b.post_id == ^post.id
        )

      if jumlah > 0, do: naikkan_penghitung(post.id, :bookmarks_count, -1)
      {:ok, :dihapus}
    end)
  end

  @doc "Memeriksa apakah postingan tersimpan."
  def bookmarked?(nil, _post), do: false

  def bookmarked?(%User{} = user, %Post{} = post) do
    Repo.exists?(from b in Bookmark, where: b.user_id == ^user.id and b.post_id == ^post.id)
  end

  @doc "Mengambil id postingan yang disimpan pengguna dari kumpulan id tertentu."
  def bookmarked_post_ids(nil, _ids), do: MapSet.new()

  def bookmarked_post_ids(%User{} = user, ids) do
    from(b in Bookmark, where: b.user_id == ^user.id and b.post_id in ^ids, select: b.post_id)
    |> Repo.all()
    |> MapSet.new()
  end

  ## Repost

  @doc """
  Membagikan ulang postingan.

  Repost disimpan sebagai postingan baru yang merujuk postingan asal sehingga
  memiliki interaksi sendiri dan tetap muncul pada feed.
  """
  def repost(%User{} = user, %Post{} = post, komentar \\ nil) do
    if post.user_id == user.id do
      {:error, :repost_sendiri}
    else
      Repo.transact(fn ->
        with {:ok, repost} <-
               %Post{
                 user_id: user.id,
                 repost_of_id: post.id,
                 kind: "text",
                 visibility: "public",
                 status: "published",
                 published_at: DateTime.utc_now(:second)
               }
               |> Post.repost_changeset(%{body: komentar})
               |> Repo.insert() do
          naikkan_penghitung(post.id, :reposts_count, 1)
          {:ok, repost}
        end
      end)
    end
  end

  @doc "Membatalkan repost milik pengguna."
  def unrepost(%User{} = user, %Post{} = post) do
    case Repo.get_by(Post, user_id: user.id, repost_of_id: post.id) do
      nil ->
        {:error, :not_found}

      repost ->
        Repo.transact(fn ->
          with {:ok, repost} <- Repo.delete(repost) do
            naikkan_penghitung(post.id, :reposts_count, -1)
            {:ok, repost}
          end
        end)
    end
  end

  @doc "Memeriksa apakah pengguna sudah membagikan ulang postingan."
  def reposted?(nil, _post), do: false

  def reposted?(%User{} = user, %Post{} = post) do
    Repo.exists?(from p in Post, where: p.user_id == ^user.id and p.repost_of_id == ^post.id)
  end

  @doc """
  Mengambil id postingan asal yang sudah dibagikan ulang pengguna.

  Dipakai untuk menandai tombol bagikan ulang pada seluruh daftar sekaligus,
  sehingga tidak perlu satu query per kartu.
  """
  def reposted_post_ids(nil, _ids), do: MapSet.new()

  def reposted_post_ids(%User{} = user, ids) do
    from(p in Post,
      where: p.user_id == ^user.id and p.repost_of_id in ^ids,
      select: p.repost_of_id
    )
    |> Repo.all()
    |> MapSet.new()
  end

  defp naikkan_penghitung(post_id, field, delta) do
    from(p in Post, where: p.id == ^post_id)
    |> Repo.update_all(inc: [{field, delta}])

    # Penghitung tidak boleh bernilai negatif.
    from(p in Post, where: p.id == ^post_id and field(p, ^field) < 0)
    |> Repo.update_all(set: [{field, 0}])
  end

  ## Komentar

  @doc "Daftar komentar akar pada sebuah postingan, termasuk dua tingkat balasan."
  def list_comments(%Post{} = post) do
    Repo.all(
      from c in Comment,
        where: c.post_id == ^post.id,
        where: is_nil(c.parent_id),
        order_by: [asc: c.inserted_at],
        preload: ^komentar_preload()
    )
  end

  @doc """
  Mengambil satu komentar berdasarkan id.

  Dipakai oleh panel moderasi untuk menampilkan konteks komentar yang dilaporkan.
  Mengembalikan `nil` bila komentar sudah dihapus.
  """
  def get_comment(id) do
    case Repo.get(Comment, id) do
      nil -> nil
      komentar -> Repo.preload(komentar, [:user, :post])
    end
  end

  defp komentar_preload, do: [[user: :profile], replies: query_komentar_anak()]

  @doc """
  Menambahkan komentar atau balasan.

  Balasan dibatasi tiga tingkat. Bila kolom komentar ditutup, operasi ditolak.
  """
  def create_comment(%User{} = user, %Post{} = post, attrs) do
    if post.comments_locked do
      {:error, :komentar_ditutup}
    else
      parent_id = Map.get(attrs, "parent_id") || Map.get(attrs, :parent_id)

      with {:ok, depth} <- hitung_kedalaman(post, parent_id) do
        hasil =
          Repo.transact(fn ->
            with {:ok, comment} <-
                   %Comment{
                     post_id: post.id,
                     user_id: user.id,
                     parent_id: parent_id,
                     depth: depth
                   }
                   |> Comment.changeset(attrs)
                   |> Repo.insert() do
              naikkan_penghitung(post.id, :comments_count, 1)
              {:ok, Repo.preload(comment, user: :profile)}
            end
          end)

        with {:ok, comment} <- hasil do
          beritahu_komentar(post, comment, user, parent_id)
        end

        hasil
      end
    end
  end

  # Pemberitahuan komentar: pemilik postingan menerima `new_comment`, sedangkan
  # penulis komentar induk menerima `comment_reply`. `Notifications.notify/2`
  # otomatis melewati penerima yang sama dengan pelaku.
  defp beritahu_komentar(post, comment, user, parent_id) do
    data = %{"post_id" => post.id, "comment_id" => comment.id, "ringkas" => ringkas(comment.body)}

    beritahu(post.user_id, "new_comment", user, "post", post.id, data)

    if parent_id do
      case Repo.get(Comment, parent_id) do
        nil -> :lewati
        induk -> beritahu(induk.user_id, "comment_reply", user, "comment", comment.id, data)
      end
    end

    :ok
  end

  defp beritahu(penerima_id, jenis, pelaku, subject_type, subject_id, data) do
    Notifications.notify(penerima_id, %{
      type: jenis,
      actor_id: pelaku.id,
      subject_type: subject_type,
      subject_id: subject_id,
      data: data
    })
  end

  defp ringkas(nil), do: nil

  defp ringkas(teks) when is_binary(teks) do
    teks |> String.slice(0, 140) |> String.trim()
  end

  defp hitung_kedalaman(_post, nil), do: {:ok, 0}

  defp hitung_kedalaman(post, parent_id) do
    case Repo.get_by(Comment, id: parent_id, post_id: post.id) do
      nil ->
        {:error, :induk_tidak_ditemukan}

      %Comment{depth: depth} ->
        if depth >= Comment.kedalaman_maksimal() do
          {:error, :kedalaman_maksimal}
        else
          {:ok, depth + 1}
        end
    end
  end

  @doc "Menghapus komentar milik pengguna atau oleh moderator."
  def delete_comment(%User{} = user, %Comment{} = comment) do
    if comment.user_id == user.id or User.moderator?(user) do
      jumlah_anak = Repo.aggregate(from(c in Comment, where: c.parent_id == ^comment.id), :count)

      Repo.transact(fn ->
        with {:ok, comment} <- Repo.delete(comment) do
          naikkan_penghitung(comment.post_id, :comments_count, -(jumlah_anak + 1))
          {:ok, comment}
        end
      end)
    else
      {:error, :tidak_diizinkan}
    end
  end

  @doc """
  Menandai komentar sebagai umpan balik yang membantu.

  Komentar milik sendiri tidak dapat ditandai.
  """
  def mark_helpful(%User{} = user, %Comment{} = comment) do
    if comment.user_id == user.id do
      {:error, :komentar_sendiri}
    else
      Repo.transact(fn ->
        if helpful_marked?(user, comment) do
          {:ok, :sudah_ditandai}
        else
          Repo.insert_all(CommentHelpful, [
            %{comment_id: comment.id, user_id: user.id, inserted_at: DateTime.utc_now(:second)}
          ])

          from(c in Comment, where: c.id == ^comment.id)
          |> Repo.update_all(inc: [helpful_count: 1])

          {:ok, :ditandai}
        end
      end)
    end
  end

  @doc "Memeriksa apakah pengguna sudah menandai komentar sebagai membantu."
  def helpful_marked?(nil, _comment), do: false

  def helpful_marked?(%User{} = user, %Comment{} = comment) do
    Repo.exists?(
      from h in CommentHelpful,
        where: h.comment_id == ^comment.id and h.user_id == ^user.id
    )
  end

  ## Tagar

  @doc """
  Menyinkronkan tagar dari isi postingan.

  Tagar yang sudah ada dipakai ulang, tagar baru dibuat, dan penghitung
  postingan pada setiap tagar diperbarui agar halaman jelajah akurat.
  """
  def sync_hashtags(%Post{} = post) do
    slug_baru = extract_hashtags(post.body)

    slug_lama =
      Repo.all(
        from h in Hashtag,
          join: ph in PostHashtag,
          on: ph.hashtag_id == h.id,
          where: ph.post_id == ^post.id,
          select: h.slug
      )

    Enum.each(slug_lama -- slug_baru, fn slug ->
      with %Hashtag{} = tag <- Repo.get_by(Hashtag, slug: slug) do
        Repo.delete_all(
          from ph in PostHashtag,
            where: ph.post_id == ^post.id and ph.hashtag_id == ^tag.id
        )

        from(h in Hashtag, where: h.id == ^tag.id) |> Repo.update_all(inc: [posts_count: -1])

        from(h in Hashtag, where: h.id == ^tag.id and h.posts_count < 0)
        |> Repo.update_all(set: [posts_count: 0])
      end
    end)

    Enum.each(slug_baru -- slug_lama, fn slug ->
      tag =
        case Repo.get_by(Hashtag, slug: slug) do
          nil ->
            {:ok, tag} =
              %Hashtag{} |> Hashtag.changeset(%{name: slug, slug: slug}) |> Repo.insert()

            tag

          tag ->
            tag
        end

      Repo.insert_all(
        PostHashtag,
        [%{post_id: post.id, hashtag_id: tag.id}],
        on_conflict: :nothing
      )

      from(h in Hashtag, where: h.id == ^tag.id) |> Repo.update_all(inc: [posts_count: 1])
    end)

    {:ok, Repo.preload(post, :hashtags, force: true)}
  end

  @doc """
  Mengambil tagar unik dari teks.

  Hanya huruf, angka, dan garis bawah yang diterima, dengan panjang 2 sampai
  60 karakter.
  """
  def extract_hashtags(nil), do: []

  def extract_hashtags(teks) when is_binary(teks) do
    ~r/(?:^|\s)#([A-Za-z0-9_]{2,60})/
    |> Regex.scan(teks)
    |> Enum.map(fn [_, tag] -> String.downcase(tag) end)
    |> Enum.uniq()
  end

  @doc "Mengambil username yang disebut pada teks."
  def extract_mentions(nil), do: []

  def extract_mentions(teks) when is_binary(teks) do
    ~r/(?:^|\s)@([a-z0-9_]{3,30})/i
    |> Regex.scan(teks)
    |> Enum.map(fn [_, nama] -> String.downcase(nama) end)
    |> Enum.uniq()
  end

  @doc "Daftar tagar populer untuk halaman jelajah."
  def list_popular_hashtags(limit \\ 10) do
    Repo.all(
      from h in Hashtag, where: h.posts_count > 0, order_by: [desc: h.posts_count], limit: ^limit
    )
  end

  @doc "Mengambil tagar berdasarkan slug."
  def get_hashtag(slug), do: Repo.get_by(Hashtag, slug: slug)

  ## Statistik dan pencarian

  @doc "Jumlah postingan publik terbit milik pengguna."
  def count_user_posts(user_id) do
    Repo.aggregate(
      from(p in Post,
        where: p.user_id == ^user_id and p.status == "published" and p.visibility == "public"
      ),
      :count
    )
  end

  @doc """
  Menghitung seluruh postingan yang dapat dilihat publik.

  Dipakai untuk angka ringkas di halaman muka. Postingan berstatus draf, privat,
  atau khusus pengikut tidak ikut dihitung.
  """
  def count_published do
    Repo.aggregate(
      from(p in Post, where: p.status == "published" and p.visibility == "public"),
      :count
    )
  end

  @doc """
  Mencari postingan berdasarkan isi.

  Pencarian memakai pencocokan substring yang tidak membedakan kapitalisasi.
  Untuk kumpulan data besar, indeks FULLTEXT MariaDB dapat ditambahkan tanpa
  mengubah antarmuka context ini.
  """
  def search_posts(term, opts \\ []) do
    viewer = Keyword.get(opts, :viewer)
    page = max(Keyword.get(opts, :page, 1), 1)
    page_size = Keyword.get(opts, :page_size, @page_size)
    pola = "%" <> String.downcase(String.trim(term)) <> "%"

    base_query()
    |> scope_visible(viewer)
    |> only_published()
    |> exclude_blocked(viewer)
    |> exclude_muted(viewer)
    |> where([p], like(fragment("LOWER(?)", p.body), ^pola))
    |> order_by([p], desc: p.published_at)
    |> limit(^page_size)
    |> offset(^((page - 1) * page_size))
    |> Repo.all()
  end

  @doc "Postingan permintaan umpan balik yang masih terbuka."
  def list_open_feedback(opts \\ []) do
    viewer = Keyword.get(opts, :viewer)
    jenis = Keyword.get(opts, :feedback_type)
    page = max(Keyword.get(opts, :page, 1), 1)
    page_size = Keyword.get(opts, :page_size, @page_size)

    base_query()
    |> scope_visible(viewer)
    |> only_published()
    |> exclude_blocked(viewer)
    |> where([p], p.kind == "feedback" and p.feedback_status == "open")
    |> then(fn query ->
      if jenis, do: where(query, [p], p.feedback_type == ^jenis), else: query
    end)
    |> order_by([p], desc: p.published_at)
    |> limit(^page_size)
    |> offset(^((page - 1) * page_size))
    |> Repo.all()
  end
end
