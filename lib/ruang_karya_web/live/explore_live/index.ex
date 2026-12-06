defmodule RuangKaryaWeb.ExploreLive.Index do
  @moduledoc """
  Halaman jelajah untuk pengunjung yang belum masuk maupun yang sudah masuk.

  Tanpa kata kunci, halaman menampilkan karya populer, kreator baru, proyek
  pilihan, dan tagar yang sedang ramai. Dengan kata kunci, hasil dikelompokkan
  per entitas agar mudah dipindai.

  Pencarian memakai parameter `q` pada alamat sehingga hasil dapat dibagikan dan
  tombol kembali peramban tetap bekerja.
  """

  use RuangKaryaWeb, :live_view

  import RuangKaryaWeb.Live.Shell

  alias RuangKarya.{Accounts, Posts, Projects, Search}

  @impl true
  def handle_params(params, _uri, socket) do
    viewer = socket.assigns.current_scope.user
    q = String.trim(params["q"] || "")

    if q == "" do
      populer = Posts.feed_trending(viewer: viewer, page_size: 6)

      {:noreply,
       assign(socket,
         q: "",
         hasil: nil,
         populer: populer,
         penanda: muat_penanda(populer, viewer),
         kreator: Accounts.list_users(status: "active", page_size: 5),
         proyek: Projects.list_featured(3),
         tagar: Posts.list_popular_hashtags(12)
       )}
    else
      {:noreply,
       assign(socket,
         q: q,
         hasil: Search.semua(q, viewer, batas: 8),
         populer: [],
         penanda: muat_penanda([], viewer),
         kreator: [],
         proyek: [],
         tagar: []
       )}
    end
  end

  @impl true
  def mount(_params, _session, socket), do: {:ok, assign(socket, :page_title, "Jelajah")}

  @impl true
  def handle_event("cari", %{"q" => q}, socket) do
    q = String.trim(q)

    alamat = if q == "", do: "/explore", else: "/explore?q=" <> URI.encode_www_form(q)
    {:noreply, push_patch(socket, to: alamat)}
  end

  def handle_event(aksi, params, socket)
      when aksi in ~w(like bookmark repost pin_post delete_post share) do
    {:noreply, socket} = tangani_aksi_postingan(aksi, params, socket)
    {:noreply, socket}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={:jelajah}
      judul_halaman="Jelajah"
      lebar="penuh"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="mx-auto w-full max-w-5xl py-6 lg:py-8">
        <div class="max-w-2xl">
          <p class="text-xs font-semibold uppercase tracking-[0.18em] text-clay">Jelajah</p>

          <h1 class="mt-3 font-display text-3xl font-semibold leading-tight tracking-tight text-ink sm:text-4xl">
            Temukan karya, kreator, dan rekan kolaborasi.
          </h1>
        </div>

        <form
          id="form-pencarian-jelajah"
          phx-change="cari"
          phx-submit="cari"
          class="mt-6 max-w-2xl"
          role="search"
        >
          <label for="pencarian-jelajah" class="rk-sr-only">Cari karya, kreator, atau tagar</label>
          <div class="relative">
            <span class="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-ink-muted">
              <.icon name="search" class="size-4" />
            </span>

            <input
              id="pencarian-jelajah"
              type="search"
              name="q"
              value={@q}
              class="rk-input pl-9"
              placeholder="Cari nama kreator, judul proyek, atau #tagar"
              autocomplete="off"
              phx-debounce="350"
            />
          </div>
        </form>

        <%= if @hasil do %>
          <%!-- ================= HASIL PENCARIAN ================= --%>
          <div class="mt-8 space-y-8">
            <p class="text-sm text-ink-muted">
              Hasil untuk <span class="font-medium text-ink">“{@q}”</span>
            </p>

            <section :if={@hasil.pengguna != []} aria-labelledby="hasil-kreator">
              <h2
                id="hasil-kreator"
                class="text-sm font-semibold uppercase tracking-wider text-ink-muted"
              >
                Kreator
              </h2>

              <ul
                class="mt-3 divide-y divide-line rounded-[var(--radius-card)] border border-line bg-surface"
                role="list"
              >
                <li :for={pengguna <- @hasil.pengguna} class="flex items-center gap-3 p-3.5">
                  <.avatar user={pengguna} size="sm" />
                  <div class="min-w-0">
                    <.link
                      navigate={~p"/u/#{pengguna.username}"}
                      class="block truncate text-sm font-semibold text-ink hover:text-accent"
                    >
                      {pengguna.display_name}
                    </.link>

                    <p class="truncate text-xs text-ink-muted">@{pengguna.username}</p>
                  </div>
                </li>
              </ul>
            </section>

            <section :if={@hasil.proyek != []} aria-labelledby="hasil-proyek">
              <h2
                id="hasil-proyek"
                class="text-sm font-semibold uppercase tracking-wider text-ink-muted"
              >
                Proyek
              </h2>

              <div class="mt-3 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
                <.kartu_proyek :for={proyek <- @hasil.proyek} project={proyek} />
              </div>
            </section>

            <section :if={@hasil.postingan != []} aria-labelledby="hasil-postingan">
              <h2
                id="hasil-postingan"
                class="text-sm font-semibold uppercase tracking-wider text-ink-muted"
              >
                Postingan
              </h2>

              <div class="mt-3 space-y-4">
                <.kartu_postingan
                  :for={post <- @hasil.postingan}
                  post={post}
                  viewer={@current_scope.user}
                  liked={MapSet.member?(@penanda.liked_ids, post.id)}
                  bookmarked={MapSet.member?(@penanda.bookmarked_ids, post.id)}
                  reposted={MapSet.member?(@penanda.reposted_ids, post.id)}
                />
              </div>
            </section>

            <section :if={@hasil.tagar != [] or @hasil.keahlian != []} aria-labelledby="hasil-topik">
              <h2
                id="hasil-topik"
                class="text-sm font-semibold uppercase tracking-wider text-ink-muted"
              >
                Tagar dan keahlian
              </h2>

              <div class="mt-3 flex flex-wrap gap-2">
                <.link
                  :for={tagar <- @hasil.tagar}
                  navigate={~p"/tags/#{tagar.name}"}
                  class="rk-chip hover:border-accent hover:text-accent"
                >
                  #{tagar.name}
                </.link>

                <span :for={keahlian <- @hasil.keahlian} class="rk-chip">
                  {keahlian.nama} <span class="ml-1.5 text-ink-muted">{keahlian.jumlah}</span>
                </span>
              </div>
            </section>

            <div :if={
              @hasil.pengguna == [] and @hasil.proyek == [] and @hasil.postingan == [] and
                @hasil.tagar == [] and @hasil.keahlian == []
            }>
              <.empty_state
                icon="search-x"
                title="Tidak ada hasil"
                description="Coba kata kunci yang lebih pendek, atau telusuri tagar populer di bawah."
              >
                <:action>
                  <.link navigate={~p"/explore"} class="rk-btn rk-btn-secondary rk-btn-sm">
                    Kembali ke jelajah
                  </.link>
                </:action>
              </.empty_state>
            </div>
          </div>
        <% else %>
          <%!-- ================= TANPA KATA KUNCI ================= --%>
          <div class="mt-8 space-y-10">
            <section aria-labelledby="judul-populer">
              <div class="flex items-end justify-between gap-3">
                <h2 id="judul-populer" class="font-display text-xl font-semibold text-ink">
                  Sedang ramai
                </h2>

                <.link
                  navigate={~p"/projects"}
                  class="text-sm font-medium text-accent hover:underline"
                >
                  Semua proyek
                </.link>
              </div>

              <div :if={@populer == []} class="mt-4">
                <.empty_state
                  icon="compass"
                  title="Belum ada karya untuk dijelajahi"
                  description="Begitu ada karya yang diterbitkan, bagian ini akan terisi sendiri."
                />
              </div>

              <div :if={@populer != []} class="mt-4 space-y-4">
                <.kartu_postingan
                  :for={post <- @populer}
                  post={post}
                  viewer={@current_scope.user}
                  liked={MapSet.member?(@penanda.liked_ids, post.id)}
                  bookmarked={MapSet.member?(@penanda.bookmarked_ids, post.id)}
                  reposted={MapSet.member?(@penanda.reposted_ids, post.id)}
                />
              </div>
            </section>

            <section :if={@proyek != []} aria-labelledby="judul-proyek">
              <h2 id="judul-proyek" class="font-display text-xl font-semibold text-ink">
                Proyek pilihan
              </h2>

              <div class="mt-4 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
                <.kartu_proyek :for={proyek <- @proyek} project={proyek} />
              </div>
            </section>

            <section :if={@kreator != []} aria-labelledby="judul-kreator">
              <h2 id="judul-kreator" class="font-display text-xl font-semibold text-ink">
                Kreator yang baru bergabung
              </h2>

              <ul class="mt-4 grid gap-3 sm:grid-cols-2" role="list">
                <li
                  :for={pengguna <- @kreator}
                  class="rk-card flex items-center gap-3 p-3.5"
                >
                  <.avatar user={pengguna} size="sm" />
                  <div class="min-w-0">
                    <.link
                      navigate={~p"/u/#{pengguna.username}"}
                      class="block truncate text-sm font-semibold text-ink hover:text-accent"
                    >
                      {pengguna.display_name}
                    </.link>

                    <p class="truncate text-xs text-ink-muted">
                      {bio_singkat(pengguna)}
                    </p>
                  </div>
                </li>
              </ul>
            </section>

            <section :if={@tagar != []} aria-labelledby="judul-tagar">
              <h2 id="judul-tagar" class="font-display text-xl font-semibold text-ink">
                Tagar populer
              </h2>

              <div class="mt-4 flex flex-wrap gap-2">
                <.link
                  :for={tagar <- @tagar}
                  navigate={~p"/tags/#{tagar.name}"}
                  class="rk-chip hover:border-accent hover:text-accent"
                >
                  #{tagar.name} <span class="ml-1.5 text-ink-muted">{tagar.posts_count}</span>
                </.link>
              </div>
            </section>

            <section class="rk-card flex flex-wrap items-center gap-3 p-5">
              <div class="min-w-0">
                <h2 class="text-base font-semibold text-ink">Ingin ikut berkarya?</h2>

                <p class="mt-1 text-sm text-ink-muted">
                  Buat akun untuk menerbitkan karya, menyusun portofolio, dan berkolaborasi.
                </p>
              </div>

              <.link navigate={~p"/users/register"} class="rk-btn rk-btn-primary rk-btn-sm ml-auto">
                Buat akun
              </.link>
            </section>
          </div>
        <% end %>
      </div>
    </Layouts.app>
    """
  end

  defp bio_singkat(%{profile: %{bio: bio}}) when is_binary(bio) and bio != "" do
    RuangKarya.Text.ringkas(bio, 60)
  end

  defp bio_singkat(%{username: username}), do: "@" <> username
end
