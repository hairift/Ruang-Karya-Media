defmodule RuangKaryaWeb.KeamananTest do
  @moduledoc """
  Pengujian lapis keamanan yang terlihat dari luar: header keamanan, pembatasan
  percobaan masuk, pencegahan enumerasi akun, escaping keluaran, dan proteksi
  akses langsung ke sumber daya milik pengguna lain.
  """

  use RuangKaryaWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  alias RuangKarya.RateLimiter
  alias RuangKarya.AccountsFixtures
  alias RuangKarya.PostsFixtures
  alias RuangKarya.ProjectsFixtures

  describe "header keamanan" do
    test "halaman publik mengirim Content Security Policy", %{conn: conn} do
      conn = get(conn, ~p"/")

      assert [kebijakan] = get_resp_header(conn, "content-security-policy")
      assert kebijakan =~ "default-src 'self'"
      assert kebijakan =~ "script-src 'self' 'nonce-"
      assert kebijakan =~ "object-src 'none'"
      assert kebijakan =~ "frame-ancestors 'none'"
      assert kebijakan =~ "form-action 'self'"
    end

    test "nonce pada header sama dengan nonce skrip sebaris", %{conn: conn} do
      conn = get(conn, ~p"/")

      [kebijakan] = get_resp_header(conn, "content-security-policy")
      [_, nonce] = Regex.run(~r/'nonce-([^']+)'/, kebijakan)

      assert conn.resp_body =~ ~s(nonce="#{nonce}")
    end

    test "nonce berbeda pada setiap permintaan", %{conn: conn} do
      [kebijakan_a] = get(conn, ~p"/") |> get_resp_header("content-security-policy")
      [kebijakan_b] = get(build_conn(), ~p"/") |> get_resp_header("content-security-policy")

      assert kebijakan_a != kebijakan_b
    end

    test "header perlindungan umum tersedia", %{conn: conn} do
      conn = get(conn, ~p"/")

      # Pembingkaian dicegah lewat `frame-ancestors` pada CSP, bukan X-Frame-Options.
      assert get_resp_header(conn, "x-content-type-options") == ["nosniff"]
      assert get_resp_header(conn, "referrer-policy") != []
    end
  end

  describe "pembatasan percobaan masuk" do
    test "percobaan gagal berulang dibatasi", %{conn: conn} do
      user = AccountsFixtures.user_fixture()
      RateLimiter.reset("masuk:127.0.0.1:#{String.downcase(user.email)}")

      hasil =
        for _ <- 1..6 do
          conn
          |> post(~p"/users/log-in", %{"user" => %{"email" => user.email, "password" => "salah"}})
          |> flash(:error)
        end

      assert Enum.take(hasil, 5) |> Enum.all?(&(&1 == "Email atau kata sandi tidak cocok."))
      assert List.last(hasil) =~ "Terlalu banyak percobaan masuk"
    end

    test "masuk berhasil menghapus hitungan percobaan", %{conn: conn} do
      user = AccountsFixtures.user_fixture()
      kunci = "masuk:127.0.0.1:#{String.downcase(user.email)}"
      RateLimiter.reset(kunci)

      for _ <- 1..4 do
        post(conn, ~p"/users/log-in", %{
          "user" => %{"email" => user.email, "password" => "salah"}
        })
      end

      conn =
        post(build_conn(), ~p"/users/log-in", %{
          "user" => %{"email" => user.email, "password" => AccountsFixtures.valid_user_password()}
        })

      assert flash(conn, :info) =~ "Berhasil masuk"
      assert RateLimiter.sisa(kunci, 5) == 5
    end
  end

  describe "pencegahan enumerasi akun" do
    test "email tidak dikenal dan kata sandi salah memberi pesan sama", %{conn: conn} do
      user = AccountsFixtures.user_fixture()

      pesan_tidak_dikenal =
        conn
        |> post(~p"/users/log-in", %{
          "user" => %{"email" => "tidak-ada@contoh.test", "password" => "apa-saja-123"}
        })
        |> flash(:error)

      pesan_salah_sandi =
        build_conn()
        |> post(~p"/users/log-in", %{"user" => %{"email" => user.email, "password" => "salah"}})
        |> flash(:error)

      assert pesan_tidak_dikenal == pesan_salah_sandi
    end
  end

  describe "escaping keluaran" do
    setup :register_and_log_in_user

    test "skrip pada isi postingan tidak dieksekusi", %{conn: conn, user: user} do
      PostsFixtures.post_fixture(user, %{
        body: "<script>alert('xss')</script> percobaan penyisipan"
      })

      {:ok, _view, html} = live(conn, "/feed?tab=terbaru")

      refute html =~ "<script>alert('xss')</script>"
      assert html =~ "&lt;script&gt;"
    end

    test "nama tampilan yang berisi markup tetap di-escape", %{conn: conn} do
      kreator = AccountsFixtures.user_fixture(%{display_name: "<img src=x onerror=alert(1)>"})

      {:ok, _view, html} = live(conn, "/u/#{kreator.username}")

      refute html =~ "<img src=x onerror=alert(1)>"
      assert html =~ "&lt;img"
    end
  end

  describe "proteksi akses sumber daya" do
    setup :register_and_log_in_user

    test "pengguna lain tidak dapat menyunting postingan orang lain", %{conn: conn} do
      penulis = AccountsFixtures.user_fixture()
      post = PostsFixtures.post_fixture(penulis, %{body: "Milik orang lain."})

      assert {:error, {:live_redirect, %{to: "/feed"}}} = live(conn, "/posts/#{post.id}/edit")
    end

    test "pemilik dapat membuka formulir sunting proyek", %{conn: conn, user: user} do
      proyek = ProjectsFixtures.project_fixture(user)

      assert {:ok, _view, html} = live(conn, "/projects/#{proyek.slug}/edit")
      assert html =~ "proyek_form"
    end

    test "pengguna lain tidak dapat menyunting proyek orang lain", %{conn: conn} do
      pemilik = AccountsFixtures.user_fixture()
      proyek = ProjectsFixtures.project_fixture(pemilik)

      assert {:error, {:live_redirect, %{to: "/projects"}}} =
               live(conn, "/projects/#{proyek.slug}/edit")
    end

    test "aksi hapus lewat event tetap ditolak server", %{conn: conn} do
      penulis = AccountsFixtures.user_fixture()
      post = PostsFixtures.post_fixture(penulis, %{body: "Tidak boleh terhapus."})

      {:ok, view, _html} = live(conn, "/feed?tab=terbaru")

      # Event dikirim langsung tanpa lewat tombol, meniru permintaan yang dimanipulasi.
      render_click(view, "delete_post", %{"id" => post.id})

      assert RuangKarya.Posts.get_post(post.id)
    end

    test "halaman pengaturan menolak tamu", %{conn: _conn} do
      tamu = build_conn()

      assert {:error, {:redirect, %{to: "/users/log-in"}}} = live(tamu, "/settings")
    end
  end

  describe "sesi" do
    setup :register_and_log_in_user

    test "keluar menghapus sesi dan mengalihkan ke beranda", %{conn: conn} do
      conn = delete(conn, ~p"/users/log-out")

      assert redirected_to(conn) == ~p"/"
      assert flash(conn, :info) =~ "keluar"
    end
  end

  defp flash(conn, kunci), do: Phoenix.Flash.get(conn.assigns.flash, kunci)
end
