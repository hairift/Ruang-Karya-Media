defmodule RuangKaryaWeb.UserLive.Confirmation do
  @moduledoc """
  Halaman konfirmasi akun dan masuk melalui tautan email.

  Tautan yang dibuka pertama kali akan memverifikasi kepemilikan email. Setelah
  itu pengguna diminta menekan tombol untuk benar-benar masuk, sehingga pemindai
  tautan pada klien surel tidak dapat memicu sesi tanpa sepengetahuan pemilik
  akun.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.Accounts

  @impl true
  def mount(%{"token" => token}, _session, socket) do
    if user = Accounts.get_user_by_magic_link_token(token) do
      form = to_form(%{"token" => token}, as: "user")

      {:ok, assign(socket, user: user, form: form, trigger_submit: false),
       temporary_assigns: [form: nil]}
    else
      {:ok,
       socket
       |> put_flash(
         :error,
         "Tautan tidak berlaku atau sudah kedaluwarsa. Silakan minta tautan baru."
       )
       |> push_navigate(to: ~p"/users/log-in")}
    end
  end

  @impl true
  def handle_event("submit", %{"user" => params}, socket) do
    {:noreply, assign(socket, form: to_form(params, as: "user"), trigger_submit: true)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.publik flash={@flash} current_scope={@current_scope}>
      <div class="mx-auto w-full max-w-md px-5 py-12 lg:py-20">
        <div class="rk-card p-6 sm:p-8">
          <span class="flex size-11 items-center justify-center rounded-full bg-accent-soft text-accent">
            <RuangKaryaWeb.Components.Icon.icon
              name={if @user.confirmed_at, do: "log-in", else: "mail-check"}
              class="size-5"
            />
          </span>

          <h1 class="mt-4 font-display text-2xl font-semibold tracking-tight text-ink">
            {if @user.confirmed_at, do: "Tautan masuk siap dipakai", else: "Konfirmasi akun Anda"}
          </h1>

          <p class="mt-2 text-sm leading-relaxed text-ink-soft">
            Akun <span class="font-medium text-ink">{@user.email}</span>
            <%= if @user.confirmed_at do %>
              sudah terverifikasi. Tekan tombol di bawah untuk melanjutkan.
            <% else %>
              belum terverifikasi. Konfirmasi sekarang agar dapat masuk dari perangkat lain.
            <% end %>
          </p>

          <.form
            :if={!@user.confirmed_at}
            for={@form}
            id="confirmation_form"
            phx-mounted={JS.focus_first()}
            phx-submit="submit"
            action={~p"/users/log-in?_action=confirmed"}
            phx-trigger-action={@trigger_submit}
            class="mt-6 space-y-3"
          >
            <input type="hidden" name={@form[:token].name} value={@form[:token].value} />

            <.button
              type="submit"
              name={@form[:remember_me].name}
              value="true"
              variant="primary"
              class="w-full"
              phx-disable-with="Mengonfirmasi..."
            >
              Konfirmasi dan tetap masuk
            </.button>

            <.button
              type="submit"
              variant="secondary"
              class="w-full"
              phx-disable-with="Mengonfirmasi..."
            >
              Konfirmasi saja
            </.button>
          </.form>

          <.form
            :if={@user.confirmed_at}
            for={@form}
            id="login_form"
            phx-submit="submit"
            phx-mounted={JS.focus_first()}
            action={~p"/users/log-in"}
            phx-trigger-action={@trigger_submit}
            class="mt-6 space-y-3"
          >
            <input type="hidden" name={@form[:token].name} value={@form[:token].value} />

            <%= if @current_scope.user do %>
              <.button type="submit" variant="primary" class="w-full" phx-disable-with="Memproses...">
                Masuk
              </.button>
            <% else %>
              <.button
                type="submit"
                name={@form[:remember_me].name}
                value="true"
                variant="primary"
                class="w-full"
                phx-disable-with="Memproses..."
              >
                Masuk dan tetap masuk di perangkat ini
              </.button>
              <.button
                type="submit"
                variant="secondary"
                class="w-full"
                phx-disable-with="Memproses..."
              >
                Masuk sekali ini saja
              </.button>
            <% end %>
          </.form>

          <p class="mt-6 text-xs leading-relaxed text-ink-muted">
            Tautan ini hanya dapat dipakai sekali. Setelah masuk, Anda dapat mengatur
            kata sandi di halaman pengaturan.
          </p>
        </div>
      </div>
    </Layouts.publik>
    """
  end
end
