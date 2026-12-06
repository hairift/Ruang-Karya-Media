defmodule RuangKaryaWeb.Router do
  @moduledoc """
  Peta rute RUANGKARYA.

  Rute dikelompokkan menjadi empat lapisan akses:

    1. **Publik** — dapat dibuka tanpa masuk. Data yang ditampilkan tetap
       disaring memakai aturan visibilitas di context, sehingga halaman publik
       tidak pernah membocorkan konten privat.
    2. **Autentikasi** — pendaftaran, masuk, dan pemulihan kata sandi. Bila
       pengguna sudah masuk, halaman ini langsung mengalihkan ke beranda.
    3. **Pengguna terautentikasi** — beranda, postingan, proyek, pesan, dan
       pengaturan. Dijaga plug `require_authenticated_user` untuk permintaan
       HTTP biasa dan `on_mount :require_authenticated` untuk LiveView.
    4. **Moderasi** — panel moderator dan administrator. Dijaga
       `on_mount :require_moderator` yang memeriksa peran di server.

  Setiap `live_session` menyertakan `RuangKaryaWeb.Live.Shell` agar jumlah
  notifikasi dan pesan belum dibaca selalu tersedia pada tata letak.
  """

  use RuangKaryaWeb, :router

  import RuangKaryaWeb.UserAuth

  alias RuangKaryaWeb.Live.Shell
  alias RuangKaryaWeb.UserAuth

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {RuangKaryaWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug RuangKaryaWeb.Plugs.Keamanan
    plug :fetch_current_scope_for_user
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  ## Halaman publik berbasis kontroler

  scope "/", RuangKaryaWeb do
    pipe_through :browser

    get "/", PageController, :home
    get "/about", PageController, :about
  end

  ## Formulir pengguna terautentikasi
  #
  # Rute statis di bawah ini harus dideklarasikan sebelum rute dinamis
  # (`/posts/:id`, `/projects/:slug`, `/collaborations/:id`) karena Phoenix
  # mencocokkan rute sesuai urutan deklarasi. Tanpa urutan ini, `/projects/new`
  # akan tertangkap sebagai `:slug` bernilai `"new"`.

  scope "/", RuangKaryaWeb do
    pipe_through [:browser, :require_authenticated_user]

    live_session :pengguna_formulir,
      on_mount: [{UserAuth, :require_authenticated}, {Shell, :assign_shell}] do
      live "/posts/new", PostLive.Form, :new
      live "/posts/:id/edit", PostLive.Form, :edit

      live "/projects/new", ProjectLive.Form, :new
      live "/projects/:slug/edit", ProjectLive.Form, :edit

      live "/collaborations/new", CollaborationLive.Form, :new
      live "/collaborations/:id/edit", CollaborationLive.Form, :edit
    end
  end

  ## Halaman publik berbasis LiveView

  scope "/", RuangKaryaWeb do
    pipe_through :browser

    live_session :publik,
      on_mount: [{UserAuth, :mount_current_scope}, {Shell, :assign_shell}] do
      live "/explore", ExploreLive.Index, :index
      live "/search", SearchLive.Index, :index

      live "/u/:username", ProfileLive.Show, :show
      live "/u/:username/followers", ProfileLive.Followers, :followers
      live "/u/:username/following", ProfileLive.Following, :following

      live "/projects", ProjectLive.Index, :index
      live "/projects/:slug", ProjectLive.Show, :show

      live "/collaborations", CollaborationLive.Index, :index
      live "/collaborations/:id", CollaborationLive.Show, :show

      live "/feedback", FeedbackLive.Index, :index

      live "/tags/:tag", FeedLive.Index, :tag

      live "/posts/:id", PostLive.Show, :show
    end
  end

  ## Autentikasi

  scope "/", RuangKaryaWeb do
    pipe_through :browser

    live_session :autentikasi,
      on_mount: [{UserAuth, :mount_current_scope}, {Shell, :assign_shell}] do
      live "/users/register", UserLive.Registration, :new
      live "/users/log-in", UserLive.Login, :new
      live "/users/log-in/:token", UserLive.Confirmation, :new
      live "/users/reset-password", UserLive.ForgotPassword, :new
      live "/users/reset-password/:token", UserLive.ResetPassword, :edit
    end

    post "/users/log-in", UserSessionController, :create
    delete "/users/log-out", UserSessionController, :delete
  end

  ## Area pengguna terautentikasi

  scope "/", RuangKaryaWeb do
    pipe_through [:browser, :require_authenticated_user]

    live_session :terautentikasi,
      on_mount: [
        {UserAuth, :require_authenticated},
        {UserAuth, :require_sudo_mode},
        {Shell, :assign_shell}
      ] do
      live "/settings/confirm-email/:token", SettingsLive, :confirm_email
    end

    live_session :pengguna,
      on_mount: [{UserAuth, :require_authenticated}, {Shell, :assign_shell}] do
      live "/feed", FeedLive.Index, :index

      live "/bookmarks", BookmarkLive.Index, :index
      live "/notifications", NotificationLive.Index, :index

      live "/messages", MessageLive.Index, :index
      live "/messages/:id", MessageLive.Show, :show

      live "/profile/edit", ProfileLive.Edit, :edit

      live "/settings", SettingsLive, :edit
    end

    post "/users/update-password", UserSessionController, :update_password
  end

  ## Panel moderasi dan administrasi

  scope "/admin", RuangKaryaWeb do
    pipe_through [:browser, :require_authenticated_user]

    live_session :moderasi,
      on_mount: [{UserAuth, :require_moderator}, {Shell, :assign_shell}] do
      live "/", AdminLive.Dashboard, :index
      live "/reports", AdminLive.Reports, :index
      live "/reports/:id", AdminLive.ReportShow, :show
      live "/users", AdminLive.Users, :index
      live "/users/:username", AdminLive.UserShow, :show
      live "/content", AdminLive.Content, :index
      live "/audit", AdminLive.Audit, :index
    end
  end

  # Aktifkan LiveDashboard dan kotak surat Swoosh pada lingkungan pengembangan
  if Application.compile_env(:ruang_karya, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: RuangKaryaWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
