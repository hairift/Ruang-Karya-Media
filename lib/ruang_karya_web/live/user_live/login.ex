defmodule RuangKaryaWeb.UserLive.Login do
  @moduledoc """
  Halaman masuk.

  Menyediakan dua cara: kata sandi dan tautan sekali pakai ke email. Keduanya
  memakai pesan yang sama ketika gagal agar keberadaan akun tidak dapat ditebak
  dari perbedaan respons.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.Accounts

  @impl true
  def mount(_params, _session, socket) do
    email =
      Phoenix.Flash.get(socket.assigns.flash, :email) ||
        get_in(socket.assigns, [:current_scope, Access.key(:user), Access.key(:email)])

    {:ok,
     socket
     |> assign(:form, to_form(%{"email" => email}, as: "user"))
     |> assign(:trigger_submit, false)
     |> assign(:mode, if(socket.assigns.current_scope.user, do: :sudo, else: :masuk))}
  end

  @impl true
  def handle_event("submit_password", _params, socket) do
    {:noreply, assign(socket, :trigger_submit, true)}
  end

  def handle_event("submit_magic", %{"user" => %{"email" => email}}, socket) do
    if user = Accounts.get_user_by_email(email) do
      Accounts.deliver_login_instructions(user, &url(~p"/users/log-in/#{&1}"))
    end

    {:noreply,
     put_flash(
       socket,
       :info,
       "Bila alamat email tersebut terdaftar, kami sudah mengirim tautan masuk. " <>
         "Periksa kotak masuk dan folder spam Anda."
     )}
  end

  defp adaptor_surel_lokal? do
    Application.get_env(:ruang_karya, RuangKarya.Mailer)[:adapter] == Swoosh.Adapters.Local
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.publik flash={@flash} current_scope={@current_scope}>
      <div class="mx-auto w-full max-w-md px-5 py-12 lg:py-20">
        <div class="rk-card p-6 sm:p-8">
          <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">
            {if @mode == :sudo, do: "Konfirmasi identitas", else: "Masuk ke RUANGKARYA"}
          </h1>

          <p class="mt-2 text-sm leading-relaxed text-ink-muted">
            <%= if @mode == :sudo do %>
              Anda perlu mengautentikasi ulang untuk mengubah pengaturan sensitif.
            <% else %>
              Belum punya akun?
              <.link navigate={~p"/users/register"} class="font-medium text-accent hover:underline">
                Daftar sekarang
              </.link>
            <% end %>
          </p>

          <div
            :if={adaptor_surel_lokal?()}
            class="mt-5 rounded-[var(--radius-field)] border border-line bg-surface-2 px-3.5 py-3 text-xs leading-relaxed text-ink-soft"
          >
            Lingkungan pengembangan memakai kotak surat lokal. Tautan yang dikirim dapat
            dibuka di <.link href="/dev/mailbox" class="font-medium text-accent underline">/dev/mailbox</.link>.
          </div>
          <hr class="my-6 rk-rule" />
          <h2 class="text-sm font-semibold text-ink">Masuk dengan kata sandi</h2>

          <.form
            for={@form}
            id="login_form_password"
            action={~p"/users/log-in"}
            phx-submit="submit_password"
            phx-trigger-action={@trigger_submit}
            class="mt-3 space-y-4"
          >
            <.input
              id="login_email"
              field={@form[:email]}
              type="email"
              label="Email"
              autocomplete="username"
              spellcheck="false"
              readonly={@mode == :sudo}
              required
              phx-mounted={JS.focus()}
            />
            <.input
              id="login_password"
              field={@form[:password]}
              type="password"
              label="Kata sandi"
              autocomplete="current-password"
              spellcheck="false"
              required
            />
            <div class="flex flex-wrap items-center justify-between gap-3">
              <.input
                id="login_remember_me"
                field={@form[:remember_me]}
                type="checkbox"
                label="Tetap masuk di perangkat ini"
              />
              <.link
                navigate={~p"/users/reset-password"}
                class="text-sm font-medium text-accent hover:underline"
              >
                Lupa kata sandi?
              </.link>
            </div>

            <.button type="submit" variant="primary" class="w-full" phx-disable-with="Memeriksa...">
              Masuk
            </.button>
          </.form>

          <div class="my-6 flex items-center gap-3 text-xs uppercase tracking-wider text-ink-muted">
            <span class="h-px flex-1 bg-line"></span> atau <span class="h-px flex-1 bg-line"></span>
          </div>

          <h2 class="text-sm font-semibold text-ink">Masuk dengan tautan email</h2>

          <p class="mt-1 text-xs leading-relaxed text-ink-muted">
            Kami kirim tautan sekali pakai. Tidak perlu mengingat kata sandi.
          </p>

          <.form
            for={@form}
            id="login_form_magic"
            action={~p"/users/log-in"}
            phx-submit="submit_magic"
            class="mt-3 space-y-3"
          >
            <.input
              id="magic_email"
              field={@form[:email]}
              type="email"
              label="Email"
              autocomplete="username"
              spellcheck="false"
              readonly={@mode == :sudo}
              required
            />
            <.button type="submit" variant="secondary" class="w-full" phx-disable-with="Mengirim...">
              <RuangKaryaWeb.Components.Icon.icon name="mail" class="size-4" /> Kirim tautan masuk
            </.button>
          </.form>
        </div>

        <p class="mt-6 text-center text-xs leading-relaxed text-ink-muted">
          Dengan masuk, Anda menyetujui penggunaan cookie sesi yang diperlukan agar
          tetap berada dalam akun Anda.
        </p>
      </div>
    </Layouts.publik>
    """
  end
end
