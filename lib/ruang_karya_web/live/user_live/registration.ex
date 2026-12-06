defmodule RuangKaryaWeb.UserLive.Registration do
  @moduledoc """
  Halaman pendaftaran akun.

  Formulir meminta email, username, nama tampilan, dan kata sandi dalam satu
  langkah. Setelah berhasil, tautan konfirmasi dikirim ke email pengguna. Akun
  yang belum dikonfirmasi tetap dapat masuk melalui tautan tersebut, sehingga
  tidak ada data yang hilang bila pengguna berpindah perangkat.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.Accounts
  alias RuangKarya.Accounts.User

  @impl true
  def mount(_params, _session, %{assigns: %{current_scope: %{user: user}}} = socket)
      when not is_nil(user) do
    {:ok, redirect(socket, to: ~p"/feed")}
  end

  def mount(_params, _session, socket) do
    changeset = Accounts.change_user_registration(%User{}, %{}, validate_unique: false)

    {:ok, assign_form(socket, changeset), temporary_assigns: [form: nil]}
  end

  @impl true
  def handle_event("validate", %{"user" => params}, socket) do
    changeset =
      Accounts.change_user_registration(%User{}, params, validate_unique: false)

    {:noreply, assign_form(socket, Map.put(changeset, :action, :validate))}
  end

  def handle_event("save", %{"user" => params}, socket) do
    case Accounts.register_user(params) do
      {:ok, user} ->
        {:ok, _} = Accounts.deliver_login_instructions(user, &url(~p"/users/log-in/#{&1}"))

        {:noreply,
         socket
         |> put_flash(
           :info,
           "Akun dibuat. Kami mengirim tautan konfirmasi ke #{user.email}. " <>
             "Buka tautan tersebut untuk mengaktifkan akun Anda."
         )
         |> push_navigate(to: ~p"/users/log-in")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign_form(socket, changeset)}
    end
  end

  defp assign_form(socket, %Ecto.Changeset{} = changeset) do
    assign(socket, :form, to_form(changeset, as: "user"))
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.publik flash={@flash} current_scope={@current_scope}>
      <div class="mx-auto grid w-full max-w-5xl gap-10 px-5 py-12 lg:grid-cols-[minmax(0,0.85fr)_minmax(0,1fr)] lg:gap-16 lg:py-20">
        <div class="hidden lg:block">
          <p class="text-xs font-semibold uppercase tracking-[0.18em] text-clay">Bergabung</p>
          <h1 class="mt-4 font-display text-3xl font-semibold leading-tight tracking-tight text-ink">
            Satu akun untuk karya, portofolio, dan percakapan.
          </h1>
          <ul class="mt-8 space-y-4 text-sm leading-relaxed text-ink-soft">
            <li class="flex gap-3">
              <RuangKaryaWeb.Components.Icon.icon
                name="check"
                class="mt-0.5 size-4 shrink-0 text-sage"
              />
              <span>Unggah gambar, tulis proses, dan simpan sebagai draf sebelum terbit.</span>
            </li>
            <li class="flex gap-3">
              <RuangKaryaWeb.Components.Icon.icon
                name="check"
                class="mt-0.5 size-4 shrink-0 text-sage"
              />
              <span>Susun proyek dengan galeri, tonggak, dan anggota tim.</span>
            </li>
            <li class="flex gap-3">
              <RuangKaryaWeb.Components.Icon.icon
                name="check"
                class="mt-0.5 size-4 shrink-0 text-sage"
              />
              <span>Minta umpan balik per jenis dan tandai masukan yang paling berguna.</span>
            </li>
            <li class="flex gap-3">
              <RuangKaryaWeb.Components.Icon.icon
                name="check"
                class="mt-0.5 size-4 shrink-0 text-sage"
              />
              <span>Berbincang lewat pesan langsung maupun grup tanpa berpindah aplikasi.</span>
            </li>
          </ul>
        </div>

        <div class="rk-card p-6 sm:p-8">
          <h2 class="font-display text-2xl font-semibold tracking-tight text-ink">Buat akun</h2>
          <p class="mt-2 text-sm text-ink-muted">
            Sudah punya akun?
            <.link navigate={~p"/users/log-in"} class="font-medium text-accent hover:underline">
              Masuk di sini
            </.link>
          </p>

          <.form
            for={@form}
            id="registration_form"
            phx-submit="save"
            phx-change="validate"
            class="mt-6 space-y-4"
          >
            <.input
              field={@form[:email]}
              type="email"
              label="Email"
              autocomplete="email"
              spellcheck="false"
              placeholder="nama@contoh.com"
              required
              phx-mounted={JS.focus()}
            />

            <.input
              field={@form[:username]}
              label="Username"
              autocomplete="username"
              spellcheck="false"
              placeholder="namakreatif"
              hint="Huruf kecil, angka, dan garis bawah. Dipakai pada alamat profil Anda."
              maxlength="30"
              required
            />

            <.input
              field={@form[:display_name]}
              label="Nama tampilan"
              autocomplete="name"
              placeholder="Nama yang terlihat di karya Anda"
              maxlength="60"
              required
            />

            <.input
              field={@form[:password]}
              type="password"
              label="Kata sandi"
              autocomplete="new-password"
              spellcheck="false"
              hint="Minimal 12 karakter. Gunakan frasa yang mudah Anda ingat."
              required
            />

            <p class="text-xs leading-relaxed text-ink-muted">
              Dengan mendaftar, Anda menyetujui bahwa konten yang Anda unggah adalah
              milik Anda atau Anda berhak membagikannya.
            </p>

            <.button
              type="submit"
              variant="primary"
              class="w-full"
              phx-disable-with="Membuat akun..."
            >
              Buat akun
            </.button>
          </.form>
        </div>
      </div>
    </Layouts.publik>
    """
  end
end
