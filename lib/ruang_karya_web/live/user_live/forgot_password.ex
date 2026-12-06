defmodule RuangKaryaWeb.UserLive.ForgotPassword do
  @moduledoc """
  Halaman permintaan pengaturan ulang kata sandi.

  Respons selalu sama, baik alamat email terdaftar maupun tidak. Perilaku ini
  mencegah penyerang memakai formulir untuk memeriksa keberadaan akun. Setiap
  alamat email dibatasi lima permintaan per jam berdasarkan alamat IP dan email.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.Accounts
  alias RuangKarya.RateLimiter

  @batas 5
  @jendela 3600

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:form, to_form(%{"email" => ""}, as: "user"))
     |> assign(:terkirim, false)}
  end

  @impl true
  def handle_event("save", %{"user" => %{"email" => email}}, socket) do
    kunci = "reset:" <> kunci_ip(socket) <> ":" <> String.downcase(String.trim(email))

    case RateLimiter.cek(kunci, @batas, @jendela) do
      {:error, :dibatasi} ->
        {:noreply,
         put_flash(
           socket,
           :error,
           "Terlalu banyak permintaan dari alamat ini. Coba lagi dalam satu jam."
         )}

      {:ok, _sisa} ->
        kirim(email)
        {:noreply, assign(socket, :terkirim, true)}
    end
  end

  @impl true
  def handle_event("ulangi", _params, socket) do
    {:noreply, assign(socket, :terkirim, false)}
  end

  defp kirim(email) do
    if user = Accounts.get_user_by_email(email) do
      Accounts.deliver_reset_password_instructions(user, &url(~p"/users/reset-password/#{&1}"))
    end

    :ok
  end

  defp kunci_ip(socket) do
    case get_connect_info(socket, :peer_data) do
      %{address: alamat} -> alamat |> :inet.ntoa() |> to_string()
      _ -> "lokal"
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.publik flash={@flash} current_scope={@current_scope}>
      <div class="mx-auto w-full max-w-md px-5 py-12 lg:py-20">
        <div class="rk-card p-6 sm:p-8">
          <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">
            Lupa kata sandi
          </h1>

          <%= if @terkirim do %>
            <div class="mt-4 rounded-[var(--radius-field)] border border-line bg-surface-2 p-4">
              <p class="flex items-start gap-2.5 text-sm leading-relaxed text-ink-soft">
                <RuangKaryaWeb.Components.Icon.icon
                  name="mail-check"
                  class="mt-0.5 size-4 shrink-0 text-sage"
                />
                <span>
                  Bila alamat tersebut terdaftar, kami sudah mengirim tautan pengaturan
                  ulang. Tautan berlaku satu hari dan hanya dapat dipakai sekali.
                </span>
              </p>
            </div>

            <p class="mt-4 text-sm leading-relaxed text-ink-muted">
              Tidak menerima email? Periksa folder spam, lalu
              <button
                type="button"
                phx-click="ulangi"
                class="font-medium text-accent hover:underline"
              >
                coba lagi
              </button>
              dengan alamat yang berbeda.
            </p>

            <.link navigate={~p"/users/log-in"} class="rk-btn rk-btn-secondary mt-6 w-full">
              Kembali ke halaman masuk
            </.link>
          <% else %>
            <p class="mt-2 text-sm leading-relaxed text-ink-muted">
              Masukkan alamat email yang terhubung dengan akun Anda. Kami akan mengirim
              tautan untuk membuat kata sandi baru.
            </p>

            <.form for={@form} id="reset_password_form" phx-submit="save" class="mt-6 space-y-4">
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
              <.button type="submit" variant="primary" class="w-full" phx-disable-with="Mengirim...">
                Kirim tautan pengaturan
              </.button>
            </.form>

            <p class="mt-4 text-center text-sm text-ink-muted">
              Ingat kata sandi Anda?
              <.link navigate={~p"/users/log-in"} class="font-medium text-accent hover:underline">
                Masuk
              </.link>
            </p>
          <% end %>
        </div>
      </div>
    </Layouts.publik>
    """
  end
end
