defmodule RuangKaryaWeb.UserLive.ResetPassword do
  @moduledoc """
  Halaman pengaturan ulang kata sandi.

  Token diperiksa saat mount. Setelah kata sandi tersimpan, seluruh token milik
  pengguna dihapus sehingga sesi di perangkat lain otomatis berakhir. Pengguna
  diarahkan ke halaman masuk untuk membuat sesi baru dengan kata sandi tersebut.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.Accounts

  @impl true
  def mount(%{"token" => token}, _session, socket) do
    if user = Accounts.get_user_by_reset_password_token(token) do
      changeset = Accounts.change_user_password(user, %{}, hash_password: false)

      {:ok,
       socket
       |> assign(:token, token)
       |> assign(:user, user)
       |> assign(:form, to_form(changeset, as: "user"))}
    else
      {:ok,
       socket
       |> put_flash(
         :error,
         "Tautan pengaturan ulang tidak berlaku atau sudah kedaluwarsa. Silakan minta tautan baru."
       )
       |> push_navigate(to: ~p"/users/reset-password")}
    end
  end

  @impl true
  def handle_event("validate", %{"user" => params}, socket) do
    changeset =
      socket.assigns.user
      |> Accounts.change_user_password(params, hash_password: false)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :form, to_form(changeset, as: "user"))}
  end

  def handle_event("save", %{"user" => params}, socket) do
    case Accounts.reset_user_password(socket.assigns.user, params) do
      {:ok, {_user, _token_dihapus}} ->
        {:noreply,
         socket
         |> put_flash(
           :info,
           "Kata sandi berhasil diperbarui. Silakan masuk dengan kata sandi baru Anda."
         )
         |> push_navigate(to: ~p"/users/log-in")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset, as: "user"))}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.publik flash={@flash} current_scope={@current_scope}>
      <div class="mx-auto w-full max-w-md px-5 py-12 lg:py-20">
        <div class="rk-card p-6 sm:p-8">
          <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">
            Buat kata sandi baru
          </h1>
          <p class="mt-2 text-sm leading-relaxed text-ink-muted">
            Untuk akun <span class="font-medium text-ink">{@user.email}</span>.
            Setelah disimpan, semua sesi di perangkat lain akan keluar.
          </p>

          <.form
            for={@form}
            id="reset_password_form"
            phx-submit="save"
            phx-change="validate"
            class="mt-6 space-y-4"
          >
            <.input
              field={@form[:password]}
              type="password"
              label="Kata sandi baru"
              autocomplete="new-password"
              spellcheck="false"
              hint="Minimal 12 karakter. Hindari memakai ulang kata sandi lama."
              required
              phx-mounted={JS.focus()}
            />

            <.input
              field={@form[:password_confirmation]}
              type="password"
              label="Ulangi kata sandi baru"
              autocomplete="new-password"
              spellcheck="false"
              required
            />

            <.button type="submit" variant="primary" class="w-full" phx-disable-with="Menyimpan...">
              Simpan kata sandi
            </.button>
          </.form>

          <p class="mt-4 text-center text-sm text-ink-muted">
            <.link navigate={~p"/users/log-in"} class="font-medium text-accent hover:underline">
              Kembali ke halaman masuk
            </.link>
          </p>
        </div>
      </div>
    </Layouts.publik>
    """
  end
end
