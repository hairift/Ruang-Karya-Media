defmodule RuangKaryaWeb.Components.UI do
  @moduledoc """
  Komponen antarmuka khusus RUANGKARYA.

  Berisi elemen yang berulang pada banyak halaman: avatar, kartu postingan,
  kartu proyek, penanda status, dan penyaji teks kaya.
  """

  use Phoenix.Component
  use RuangKaryaWeb, :verified_routes

  import RuangKaryaWeb.Components.Icon

  alias RuangKarya.Kategori
  alias RuangKarya.Projects.Project
  alias RuangKarya.Text

  @bulan ~w(Januari Februari Maret April Mei Juni Juli Agustus September Oktober November Desember)

  ## Avatar

  attr :user, :map, required: true, doc: "struct pengguna dengan profil ter-prelaod"
  attr :size, :string, values: ~w(xs sm md lg xl), default: "md"
  attr :class, :string, default: ""

  @doc """
  Avatar pengguna.

  Bila pengguna belum mengunggah avatar, inisial nama ditampilkan dengan warna
  latar yang ditentukan dari id pengguna agar konsisten antar halaman.
  """
  def avatar(assigns) do
    assigns =
      assigns
      |> assign(:ukuran, kelas_ukuran(assigns.size))
      |> assign(:inisial, inisial(assigns.user))
      |> assign(:warna, warna_latar(assigns.user.id))
      |> assign(:path, avatar_path(assigns.user))

    ~H"""
    <span class={[
      "inline-flex shrink-0 items-center justify-center overflow-hidden rounded-full border border-line",
      @ukuran,
      @class
    ]}>
      <img
        :if={@path}
        src={@path}
        alt={"Avatar #{@user.display_name}"}
        class="size-full object-cover"
        loading="lazy"
        decoding="async"
      />
      <span
        :if={!@path}
        class="flex size-full items-center justify-center font-semibold uppercase"
        style={"background-color: #{@warna.bg}; color: #{@warna.fg}"}
        aria-hidden="true"
      >
        {@inisial}
      </span>
      <span :if={!@path} class="rk-sr-only">{"Avatar #{@user.display_name}"}</span>
    </span>
    """
  end

  defp avatar_path(%{profile: %{avatar_path: path}}) when is_binary(path) do
    RuangKarya.Storage.url(path)
  end

  defp avatar_path(_), do: nil

  defp kelas_ukuran("xs"), do: "size-7 text-[0.625rem]"
  defp kelas_ukuran("sm"), do: "size-9 text-xs"
  defp kelas_ukuran("md"), do: "size-11 text-sm"
  defp kelas_ukuran("lg"), do: "size-16 text-lg"
  defp kelas_ukuran("xl"), do: "size-24 text-2xl"

  defp inisial(%{display_name: nama}) when is_binary(nama) do
    nama
    |> String.split(~r/\s+/, trim: true)
    |> Enum.take(2)
    |> Enum.map_join("", fn kata -> String.first(kata) end)
    |> String.upcase()
    |> case do
      "" -> "RK"
      teks -> teks
    end
  end

  defp inisial(_), do: "RK"

  @warna_avatar [
    {"#E8DFF7", "#4A3589"},
    {"#F6E6D6", "#8A5423"},
    {"#E0EAE4", "#35564A"},
    {"#E3E7F0", "#2C3A56"},
    {"#F4E3E1", "#8B3A32"},
    {"#EDE7D8", "#6B5A2E"}
  ]

  defp warna_latar(nil), do: elem(Enum.at(@warna_avatar, 0), 0) |> then(&%{bg: &1, fg: "#4A3589"})

  defp warna_latar(id) do
    {bg, fg} = Enum.at(@warna_avatar, rem(id, length(@warna_avatar)))
    %{bg: bg, fg: fg}
  end

  ## Identitas pengguna

  attr :user, :map, required: true
  attr :size, :string, default: "sm"
  attr :subtitle, :string, default: nil
  attr :class, :string, default: ""

  @doc "Nama pengguna dengan tautan ke profil dan avatar."
  def identitas(assigns) do
    ~H"""
    <div class={["flex items-center gap-2.5", @class]}>
      <.avatar user={@user} size={@size} />
      <div class="min-w-0">
        <.link
          navigate={~p"/u/#{@user.username}"}
          class="block truncate text-sm font-semibold text-ink hover:text-accent"
        >
          {@user.display_name}
        </.link>

        <p class="truncate text-xs text-ink-muted">
          {@subtitle || "@" <> @user.username}
        </p>
      </div>
    </div>
    """
  end

  ## Waktu

  attr :at, :any, required: true
  attr :class, :string, default: "text-xs text-ink-muted"

  @doc "Waktu relatif dalam Bahasa Indonesia, dibungkus elemen `time`."
  def waktu(assigns) do
    assigns =
      assigns
      |> assign(:label, waktu_relatif(assigns.at))
      |> assign(:iso, format_iso(assigns.at))

    ~H"""
    <time datetime={@iso} class={@class} title={format_lengkap(@at)}>{@label}</time>
    """
  end

  @doc "Mengubah waktu menjadi frasa relatif berbahasa Indonesia."
  def waktu_relatif(nil), do: ""

  def waktu_relatif(%DateTime{} = waktu) do
    selisih = DateTime.diff(DateTime.utc_now(), waktu, :second)

    cond do
      selisih < 0 -> "baru saja"
      selisih < 60 -> "baru saja"
      selisih < 3600 -> "#{div(selisih, 60)} menit lalu"
      selisih < 86_400 -> "#{div(selisih, 3600)} jam lalu"
      selisih < 604_800 -> "#{div(selisih, 86_400)} hari lalu"
      true -> format_tanggal(waktu)
    end
  end

  def waktu_relatif(_), do: ""

  defp format_tanggal(%DateTime{} = waktu) do
    "#{waktu.day} #{Enum.at(@bulan, waktu.month - 1)} #{waktu.year}"
  end

  defp format_iso(%DateTime{} = waktu), do: DateTime.to_iso8601(waktu)
  defp format_iso(%NaiveDateTime{} = waktu), do: NaiveDateTime.to_iso8601(waktu)
  defp format_iso(_), do: nil

  defp format_lengkap(%DateTime{} = waktu) do
    "#{waktu.day} #{Enum.at(@bulan, waktu.month - 1)} #{waktu.year}, " <>
      String.pad_leading(to_string(waktu.hour), 2, "0") <>
      ":" <> String.pad_leading(to_string(waktu.minute), 2, "0") <> " UTC"
  end

  defp format_lengkap(_), do: nil

  @doc "Format tanggal panjang untuk ditampilkan pada metadata."
  def tanggal(%Date{} = tanggal) do
    "#{tanggal.day} #{Enum.at(@bulan, tanggal.month - 1)} #{tanggal.year}"
  end

  def tanggal(nil), do: nil

  ## Teks kaya

  attr :body, :string, default: nil
  attr :class, :string, default: "rk-prose"

  @doc """
  Menyajikan teks postingan dengan tautan, tagar, dan sebutan yang dapat diklik.

  Seluruh isi dirender sebagai teks di dalam elemen HEEx sehingga otomatis
  lolos escaping dan aman terhadap penyisipan HTML.
  """
  def teks_kaya(assigns) do
    assigns = assign(assigns, :segmen, Text.segmen(assigns.body))

    ~H"""
    <div class={@class}>
      <%= for segmen <- @segmen do %>
        <.segmen s={segmen} />
      <% end %>
    </div>
    """
  end

  attr :s, :any, required: true

  @doc false
  def segmen(%{s: {:teks, teks}} = assigns) do
    assigns = assign(assigns, :teks, teks)
    ~H"{@teks}"
  end

  def segmen(%{s: {:tautan, url}} = assigns) do
    assigns = assign(assigns, :url, url)

    ~H"""
    <a href={@url} target="_blank" rel="noopener noreferrer nofollow">{@url}</a>
    """
  end

  def segmen(%{s: {:tagar, tag}} = assigns) do
    assigns = assign(assigns, :tag, tag)

    ~H"""
    <.link navigate={~p"/tags/#{@tag}"} class="font-medium text-accent hover:underline">
      {"#" <> @tag}
    </.link>
    """
  end

  def segmen(%{s: {:sebutan, nama}} = assigns) do
    assigns = assign(assigns, :nama, nama)

    ~H"""
    <.link navigate={~p"/u/#{@nama}"} class="font-medium text-accent hover:underline">
      {"@" <> @nama}
    </.link>
    """
  end

  ## Lencana dan chip

  attr :status, :string, required: true

  @doc "Lencana status proyek."
  def lencana_proyek(assigns) do
    ~H"""
    <span class={["rk-badge", Project.kelas_status(@status)]}>
      {Project.label_status(@status)}
    </span>
    """
  end

  attr :category, :string, default: nil

  @doc "Chip kategori konten."
  def chip_kategori(assigns) do
    ~H"""
    <span :if={@category} class="rk-chip">{Kategori.label(@category)}</span>
    """
  end

  attr :jenis, :string, required: true
  attr :status, :string, default: nil

  @doc "Lencana jenis permintaan umpan balik."
  def lencana_umpan_balik(assigns) do
    ~H"""
    <span class="inline-flex items-center gap-1.5">
      <span class="rk-badge rk-badge-clay">
        <.icon name="message-circle" class="size-3" /> {RuangKarya.Posts.Post.label_umpan_balik(
          @jenis
        )}
      </span>
      <span :if={@status == "resolved"} class="rk-badge rk-badge-sage">Selesai</span>
      <span :if={@status == "open"} class="rk-badge rk-badge-accent">Terbuka</span>
    </span>
    """
  end

  ## Media

  attr :media, :list, required: true
  attr :judul, :string, default: "Gambar postingan"

  @doc "Grid gambar postingan dengan tata letak adaptif."
  def galeri_media(assigns) do
    jumlah = length(assigns.media)
    assigns = assign(assigns, :jumlah, jumlah)

    ~H"""
    <div
      :if={@jumlah > 0}
      class={[
        "mt-3 grid gap-1.5 overflow-hidden rounded-[var(--radius-card)]",
        @jumlah == 1 && "grid-cols-1",
        @jumlah == 2 && "grid-cols-2",
        @jumlah >= 3 && "grid-cols-2"
      ]}
    >
      <%= for {media, index} <- Enum.with_index(@media) do %>
        <figure
          :if={index < 4}
          class={[
            "relative bg-surface-2",
            @jumlah == 1 && "aspect-[16/10]",
            @jumlah > 1 && "aspect-square"
          ]}
        >
          <img
            src={RuangKarya.Storage.url(media.thumb_path || media.path)}
            alt={media.alt_text || media.caption || "#{@judul} #{index + 1}"}
            class="size-full object-cover"
            loading="lazy"
            decoding="async"
          />
          <span
            :if={index == 3 && @jumlah > 4}
            class="absolute inset-0 flex items-center justify-center bg-[rgb(18_24_38_/_0.6)] text-lg font-semibold text-white"
          >
            +{@jumlah - 4}
          </span>
        </figure>
      <% end %>
    </div>
    """
  end

  ## Kartu postingan

  attr :post, :map, required: true
  attr :viewer, :map, default: nil
  attr :liked, :boolean, default: false
  attr :bookmarked, :boolean, default: false
  attr :reposted, :boolean, default: false
  attr :ringkas, :boolean, default: true
  attr :tampilkan_aksi, :boolean, default: true

  @doc """
  Kartu postingan pada feed dan halaman detail.

  Aksi memakai nama event standar (`like`, `bookmark`, `repost`, `pin_post`,
  `delete_post`) sehingga dapat ditangani oleh LiveView mana pun yang
  menampilkan kartu ini.
  """
  def kartu_postingan(assigns) do
    ~H"""
    <article
      class="rk-card p-4 sm:p-5"
      aria-label={"Postingan #{@post.user.display_name} pada #{waktu_relatif(@post.published_at || @post.inserted_at)}"}
    >
      <header class="flex items-start justify-between gap-3">
        <div class="flex min-w-0 items-center gap-2.5">
          <.avatar user={@post.user} size="sm" />
          <div class="min-w-0">
            <div class="flex flex-wrap items-center gap-x-1.5 text-sm">
              <.link
                navigate={~p"/u/#{@post.user.username}"}
                class="font-semibold text-ink hover:text-accent"
              >
                {@post.user.display_name}
              </.link>
              <span class="text-ink-muted" aria-hidden="true">·</span>
              <.waktu at={@post.published_at || @post.inserted_at} />
            </div>

            <p class="truncate text-xs text-ink-muted">
              <span class="sr-only">Username: </span>@{@post.user.username}
            </p>
          </div>
        </div>

        <div class="flex shrink-0 items-center gap-1">
          <span :if={@post.pinned} class="rk-badge rk-badge-accent">
            <.icon name="pin" class="size-3" /> Disematkan
          </span>
          <span :if={@post.status == "draft"} class="rk-badge rk-badge-warning">Draf</span>
          <span :if={@post.visibility == "followers"} class="rk-badge rk-badge-neutral">Pengikut</span>
          <span :if={@post.visibility == "private"} class="rk-badge rk-badge-neutral">Privat</span>
          <div :if={@tampilkan_aksi && @viewer && @viewer.id == @post.user_id} class="relative">
            <details class="group">
              <summary
                class="rk-btn rk-btn-ghost rk-btn-icon list-none cursor-pointer"
                aria-label="Menu postingan"
              >
                <.icon name="more-horizontal" class="size-4" />
              </summary>

              <div class="absolute right-0 z-20 mt-1 w-48 rounded-[var(--radius-field)] border border-line bg-surface p-1 shadow-[var(--rk-shadow-md)]">
                <.link
                  :if={@post.status == "published"}
                  patch={~p"/posts/#{@post.id}/edit"}
                  class="rk-nav-link text-sm"
                >
                  <.icon name="pencil" class="size-4" /> Ubah postingan
                </.link>

                <button
                  type="button"
                  phx-click="pin_post"
                  phx-value-id={@post.id}
                  class="rk-nav-link w-full text-left text-sm"
                >
                  <.icon name="pin" class="size-4" /> {if @post.pinned,
                    do: "Lepas pin",
                    else: "Sematkan"}
                </button>

                <button
                  type="button"
                  phx-click="delete_post"
                  phx-value-id={@post.id}
                  data-confirm="Hapus postingan ini secara permanen?"
                  class="rk-nav-link w-full text-left text-sm text-[var(--rk-danger)]"
                >
                  <.icon name="trash-2" class="size-4" /> Hapus
                </button>
              </div>
            </details>
          </div>
        </div>
      </header>

      <div :if={@post.kind == "feedback"} class="mt-3 flex flex-wrap items-center gap-2">
        <.lencana_umpan_balik jenis={@post.feedback_type} status={@post.feedback_status} />
      </div>

      <div :if={@post.repost_of} class="mt-3 rounded-[var(--radius-field)] border border-line p-3">
        <p class="text-xs text-ink-muted">
          Membagikan ulang postingan
          <.link navigate={~p"/u/#{@post.repost_of.user.username}"} class="font-medium text-accent">
            @{@post.repost_of.user.username}
          </.link>
        </p>

        <div class="mt-2">
          <.teks_kaya :if={@post.repost_of.body} body={@post.repost_of.body} />
          <.galeri_media media={@post.repost_of.media || []} />
        </div>
      </div>

      <div :if={!@post.repost_of}>
        <div :if={@post.body} class="mt-3">
          <.teks_kaya body={if @ringkas and not @post.pinned, do: @post.body, else: @post.body} />
        </div>

        <.galeri_media
          media={@post.media || []}
          judul={"Gambar postingan #{@post.user.display_name}"}
        />
      </div>

      <div :if={@post.category} class="mt-3">
        <.chip_kategori category={@post.category} />
      </div>

      <footer :if={@tampilkan_aksi} class="mt-3 flex items-center gap-1 border-t border-line pt-2">
        <button
          type="button"
          phx-click="like"
          phx-value-id={@post.id}
          data-bunyi={if @liked, do: "batal", else: "suka"}
          aria-pressed={to_string(@liked)}
          class={[
            "rk-btn rk-btn-ghost rk-btn-sm gap-1.5",
            @liked && "text-[var(--rk-danger)]"
          ]}
        >
          <.icon name="heart" class={if @liked, do: "size-4 fill-current", else: "size-4"} />
          <span>{@post.likes_count}</span>
          <span class="rk-sr-only">{if @liked, do: "Batalkan suka", else: "Suka"}</span>
        </button>

        <.link
          navigate={~p"/posts/#{@post.id}"}
          class="rk-btn rk-btn-ghost rk-btn-sm gap-1.5"
        >
          <.icon name="message-circle" class="size-4" /> <span>{@post.comments_count}</span>
          <span class="rk-sr-only">Lihat komentar</span>
        </.link>

        <button
          type="button"
          phx-click="repost"
          phx-value-id={@post.id}
          data-bunyi="kirim"
          aria-pressed={to_string(@reposted)}
          class={["rk-btn rk-btn-ghost rk-btn-sm gap-1.5", @reposted && "text-[var(--rk-success)]"]}
        >
          <.icon name="repeat-2" class="size-4" /> <span>{@post.reposts_count}</span>
          <span class="rk-sr-only">{if @reposted, do: "Batalkan bagikan ulang", else: "Bagikan ulang"}</span>
        </button>

        <button
          type="button"
          phx-click="bookmark"
          phx-value-id={@post.id}
          data-bunyi={if @bookmarked, do: "batal", else: "simpan"}
          aria-pressed={to_string(@bookmarked)}
          class={["rk-btn rk-btn-ghost rk-btn-sm gap-1.5", @bookmarked && "text-accent"]}
        >
          <.icon name="bookmark" class={if @bookmarked, do: "size-4 fill-current", else: "size-4"} />
          <span class="rk-sr-only">{if @bookmarked, do: "Hapus dari simpanan", else: "Simpan"}</span>
        </button>

        <button
          type="button"
          phx-click="share"
          phx-value-id={@post.id}
          data-bunyi="klik"
          class="rk-btn rk-btn-ghost rk-btn-sm gap-1.5 ml-auto"
          aria-label="Bagikan atau salin tautan postingan"
        >
          <.icon name="share-2" class="size-4" />
        </button>
      </footer>
    </article>
    """
  end

  ## Kartu proyek

  attr :project, :map, required: true

  @doc "Kartu ringkas proyek untuk daftar portofolio dan hasil pencarian."
  def kartu_proyek(assigns) do
    ~H"""
    <article class="rk-card group overflow-hidden">
      <.link navigate={~p"/projects/#{@project.slug}"} class="block">
        <div class="aspect-[16/9] overflow-hidden bg-surface-2">
          <img
            :if={@project.thumb_path || @project.cover_path}
            src={RuangKarya.Storage.url(@project.thumb_path || @project.cover_path)}
            alt={"Sampul proyek #{@project.title}"}
            class="size-full object-cover transition-transform duration-300 group-hover:scale-[1.02]"
            loading="lazy"
            decoding="async"
          />
          <div
            :if={!@project.thumb_path && !@project.cover_path}
            class="flex size-full items-center justify-center text-ink-muted"
          >
            <.icon name="frame" class="size-8" />
          </div>
        </div>
      </.link>

      <div class="p-4">
        <div class="flex items-center justify-between gap-2">
          <.lencana_proyek status={@project.status} />
          <span :if={@project.category} class="text-xs text-ink-muted">
            {Kategori.label(@project.category)}
          </span>
        </div>

        <h3 class="mt-2 text-base font-semibold leading-snug">
          <.link navigate={~p"/projects/#{@project.slug}"} class="hover:text-accent">
            {@project.title}
          </.link>
        </h3>

        <p :if={@project.summary} class="mt-1.5 line-clamp-2 text-sm text-ink-muted">
          {@project.summary}
        </p>

        <div class="mt-3 flex items-center gap-2">
          <.avatar user={@project.user} size="xs" />
          <span class="truncate text-xs text-ink-muted">{@project.user.display_name}</span>
        </div>
      </div>
    </article>
    """
  end

  ## Statistik

  attr :label, :string, required: true
  attr :nilai, :any, required: true
  attr :ikon, :string, default: nil

  @doc "Kotak statistik ringkas."
  def statistik(assigns) do
    ~H"""
    <div class="rk-card px-4 py-3">
      <p class="flex items-center gap-1.5 text-xs text-ink-muted">
        <.icon :if={@ikon} name={@ikon} class="size-3.5" /> {@label}
      </p>

      <p class="mt-1 text-xl font-semibold text-ink">{@nilai}</p>
    </div>
    """
  end

  ## Tab

  attr :items, :list, required: true, doc: "daftar {label, path, aktif?}"
  attr :label, :string, default: "Navigasi bagian"

  @doc "Deretan tab berbasis tautan."
  def tabs(assigns) do
    ~H"""
    <nav class="flex gap-5 overflow-x-auto border-b border-line rk-scroll-thin" aria-label={@label}>
      <%= for {teks, path, aktif?} <- @items do %>
        <.link navigate={path} class="rk-tab" aria-current={aktif? && "page"}>
          {teks}
        </.link>
      <% end %>
    </nav>
    """
  end
end
