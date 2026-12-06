defmodule RuangKaryaWeb.SettingsLive do
  @moduledoc """
  Halaman pengaturan akun.

  Terbagi menjadi empat bagian: identitas akun, keamanan, notifikasi, dan
  tampilan. Setiap bagian memakai formulir sendiri agar satu kesalahan validasi
  tidak menggagalkan perubahan lain yang sudah benar.

  Perubahan email memakai konfirmasi ganda: tautan dikirim ke alamat baru, dan
  alamat lama tetap berlaku sampai tautan tersebut dibuka. Perubahan kata sandi
  menghapus seluruh token sehingga semua perangkat harus masuk ulang.

  Penghapusan akun memerlukan mode sudo dan penulisan username sebagai
  konfirmasi, karena tindakan ini tidak dapat dibatalkan.
  """

  use RuangKaryaWeb, :live_view

  alias RuangKarya.{Accounts, Notifications, Profiles}
  alias RuangKaryaWeb.UserAuth

  @tab [
    {"akun", "Identitas akun", "user"},
    {"keamanan", "Keamanan", "shield"},
    {"notifikasi", "Notifikasi", "bell"},
    {"tampilan", "Tampilan", "palette"}
  ]

  @impl true
  def mount(params, _session, socket) do
    socket = assign(socket, :page_title, "Pengaturan")

    user = socket.assigns.current_scope.user

    socket =
      socket
      |> assign(:tab, tab_valid(params["tab"]))
      |> assign(:tab_daftar, @tab)
      |> assign(:user, user)
      |> assign(:email_form, to_form(%{"email" => ""}, as: "user"))
      |> assign(:username_form, to_form(Accounts.change_username(user), as: "user"))
      |> assign(:nama_form, to_form(Accounts.change_display_name(user), as: "user"))
      |> assign(
        :sandi_form,
        to_form(Accounts.change_user_password(user, %{}, hash_password: false), as: "user")
      )
      |> assign(:setelan, Profiles.get_settings(user.id) || Profiles.ensure_settings(user))
      |> assign(:preferensi, Notifications.list_preferences(user))
      |> assign(:konfirmasi_hapus, "")

    socket =
      assign(
        socket,
        :setelan_form,
        to_form(Profiles.change_settings(socket.assigns.setelan), as: "setting")
      )

    {:ok, socket}
  end

  defp tab_valid(nil), do: "akun"
  defp tab_valid(tab), do: if(tab in Enum.map(@tab, &elem(&1, 0)), do: tab, else: "akun")

  @impl true
  def handle_params(%{"token" => token}, _uri, socket) do
    user = socket.assigns.current_scope.user

    case Accounts.update_user_email(user, token) do
      {:ok, user} ->
        {:noreply,
         socket
         |> assign(:user, user)
         |> put_flash(:info, "Alamat email berhasil diperbarui menjadi #{user.email}.")}

      {:error, _} ->
        {:noreply,
         put_flash(
           socket,
           :error,
           "Tautan konfirmasi email tidak berlaku atau sudah kedaluwarsa."
         )}
    end
  end

  def handle_params(_params, _uri, socket), do: {:noreply, socket}

  ## Identitas akun

  @impl true
  def handle_event("ubah_email", %{"user" => %{"email" => email}}, socket) do
    user = socket.assigns.current_scope.user
    changeset = Accounts.change_user_email(user, %{email: email})

    cond do
      not Accounts.sudo_mode?(user, -10) ->
        {:noreply, minta_sudo(socket)}

      changeset.valid? ->
        calon = Ecto.Changeset.apply_action!(changeset, :insert)

        {:ok, _} =
          Accounts.deliver_user_update_email_instructions(
            calon,
            user.email,
            &url(~p"/settings/confirm-email/#{&1}")
          )

        {:noreply,
         put_flash(
           socket,
           :info,
           "Tautan konfirmasi dikirim ke #{calon.email}. Alamat lama tetap berlaku " <>
             "sampai tautan tersebut dibuka."
         )}

      true ->
        {:noreply, put_flash(socket, :error, pesan_pertama(changeset))}
    end
  end

  def handle_event("simpan_username", %{"user" => params}, socket) do
    user = socket.assigns.current_scope.user

    case Accounts.update_username(user, params) do
      {:ok, user} ->
        {:noreply,
         socket
         |> assign(:user, user)
         |> assign(:username_form, to_form(Accounts.change_username(user), as: "user"))
         |> put_flash(:info, "Username diperbarui menjadi @#{user.username}.")}

      {:error, changeset} ->
        {:noreply, assign(socket, :username_form, to_form(changeset, as: "user"))}
    end
  end

  def handle_event("simpan_nama", %{"user" => params}, socket) do
    user = socket.assigns.current_scope.user

    case Accounts.update_display_name(user, params) do
      {:ok, user} ->
        {:noreply,
         socket
         |> assign(:user, user)
         |> assign(:nama_form, to_form(Accounts.change_display_name(user), as: "user"))
         |> put_flash(:info, "Nama tampilan diperbarui.")}

      {:error, changeset} ->
        {:noreply, assign(socket, :nama_form, to_form(changeset, as: "user"))}
    end
  end

  ## Keamanan

  def handle_event("simpan_sandi", %{"user" => params}, socket) do
    user = socket.assigns.current_scope.user

    if Accounts.sudo_mode?(user, -10) do
      case Accounts.update_user_password(user, params) do
        {:ok, {_user, token_kedaluwarsa}} ->
          UserAuth.disconnect_sessions(token_kedaluwarsa)

          {:noreply,
           socket
           |> assign(
             :sandi_form,
             to_form(Accounts.change_user_password(user, %{}, hash_password: false), as: "user")
           )
           |> put_flash(
             :info,
             "Kata sandi diperbarui. Semua perangkat lain sudah keluar dari akun Anda."
           )}

        {:error, changeset} ->
          {:noreply, assign(socket, :sandi_form, to_form(changeset, as: "user"))}
      end
    else
      {:noreply, minta_sudo(socket)}
    end
  end

  # Perubahan kata sandi dan email termasuk tindakan sensitif, sehingga sesi
  # harus baru. Pengguna diarahkan mengautentikasi ulang terlebih dahulu.
  def handle_event("nonaktifkan_akun", _params, socket) do
    user = socket.assigns.current_scope.user

    case Accounts.deactivate_user(user) do
      {:ok, _} ->
        {:noreply,
         socket
         |> put_flash(
           :info,
           "Akun dinonaktifkan. Anda akan keluar dan dapat mengaktifkannya kembali dengan masuk."
         )
         |> redirect(to: ~p"/")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Akun gagal dinonaktifkan.")}
    end
  end

  def handle_event("ubah_konfirmasi_hapus", %{"nilai" => nilai}, socket) do
    {:noreply, assign(socket, :konfirmasi_hapus, nilai)}
  end

  def handle_event("hapus_akun", %{"konfirmasi" => konfirmasi}, socket) do
    user = socket.assigns.current_scope.user

    cond do
      konfirmasi != user.username ->
        {:noreply,
         put_flash(
           socket,
           :error,
           "Username yang diketik tidak cocok. Ketik tepat @#{user.username} tanpa tanda @."
         )}

      not Accounts.sudo_mode?(user, -10) ->
        {:noreply,
         put_flash(
           socket,
           :error,
           "Sesi Anda sudah lama. Masuk ulang sebelum menghapus akun."
         )}

      true ->
        case Accounts.delete_user(user) do
          {:ok, _} ->
            {:noreply,
             socket
             |> put_flash(:info, "Akun dan seluruh datanya telah dihapus permanen.")
             |> redirect(to: ~p"/")}

          {:error, _} ->
            {:noreply, put_flash(socket, :error, "Akun gagal dihapus. Coba lagi nanti.")}
        end
    end
  end

  ## Notifikasi

  def handle_event(
        "ubah_preferensi",
        %{"jenis" => jenis, "kolom" => kolom, "nilai" => nilai},
        socket
      ) do
    user = socket.assigns.current_scope.user
    attrs = %{kolom => nilai == "true"}

    case Notifications.update_preference(user, jenis, attrs) do
      {:ok, _} ->
        {:noreply, assign(socket, :preferensi, Notifications.list_preferences(user))}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Preferensi gagal disimpan.")}
    end
  end

  ## Tampilan

  def handle_event("simpan_tampilan", %{"setting" => params}, socket) do
    setelan = socket.assigns.setelan

    case Profiles.update_settings(setelan, params) do
      {:ok, setelan} ->
        {:noreply,
         socket
         |> assign(:setelan, setelan)
         |> assign(:setelan_form, to_form(Profiles.change_settings(setelan), as: "setting"))
         |> put_flash(:info, "Preferensi tampilan disimpan.")}

      {:error, changeset} ->
        {:noreply, assign(socket, :setelan_form, to_form(changeset, as: "setting"))}
    end
  end

  def handle_event("pilih_tema", %{"tema" => tema}, socket) do
    setelan = socket.assigns.setelan

    case Profiles.update_settings(setelan, %{theme: tema}) do
      {:ok, setelan} ->
        {:noreply,
         socket
         |> assign(:setelan, setelan)
         |> assign(:setelan_form, to_form(Profiles.change_settings(setelan), as: "setting"))
         |> push_event("tema_disimpan", %{tema: tema})}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Tema gagal disimpan.")}
    end
  end

  defp minta_sudo(socket) do
    socket
    |> put_flash(:error, "Konfirmasi kata sandi Anda terlebih dahulu untuk melanjutkan.")
    |> redirect(to: ~p"/users/log-in")
  end

  defp pesan_pertama(changeset) do
    changeset
    |> Ecto.Changeset.traverse_errors(fn {pesan, _} -> pesan end)
    |> Enum.map_join(", ", fn {kolom, daftar} -> "#{kolom}: #{Enum.join(daftar, ", ")}" end)
  end

  ## Tampilan

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app
      flash={@flash}
      current_scope={@current_scope}
      halaman_aktif={nil}
      judul_halaman="Pengaturan"
      lebar="sempit"
      jumlah_notifikasi={@jumlah_notifikasi}
      jumlah_pesan={@jumlah_pesan}
    >
      <div class="space-y-5">
        <div>
          <h1 class="font-display text-2xl font-semibold tracking-tight text-ink">Pengaturan</h1>
          
          <p class="mt-1 text-sm text-ink-muted">
            Kelola identitas, keamanan, notifikasi, dan tampilan akun Anda.
          </p>
        </div>
        
        <.tabs items={
          Enum.map(@tab_daftar, fn {kunci, label, _ikon} ->
            {label, "/settings?tab=" <> kunci, @tab == kunci}
          end)
        } /> <%!-- ================= IDENTITAS ================= --%>
        <section :if={@tab == "akun"} class="space-y-4">
          <div class="rk-card p-4 sm:p-5">
            <h2 class="text-base font-semibold text-ink">Alamat email</h2>
            
            <p class="mt-1 text-sm text-ink-muted">
              Alamat saat ini: <span class="font-medium text-ink">{@user.email}</span>
              <span :if={@user.confirmed_at} class="rk-badge rk-badge-sage ml-2">Terverifikasi</span>
              <span :if={!@user.confirmed_at} class="rk-badge rk-badge-warning ml-2">Belum terverifikasi</span>
            </p>
            
            <.form for={@email_form} id="email_form" phx-submit="ubah_email" class="mt-4 space-y-3">
              <.input
                field={@email_form[:email]}
                type="email"
                label="Alamat email baru"
                autocomplete="email"
                spellcheck="false"
                placeholder={@user.email}
                required
              />
              <p class="rk-hint">
                Tautan konfirmasi dikirim ke alamat baru. Alamat lama tetap berlaku sampai
                tautan dibuka.
              </p>
              
              <.button type="submit" variant="secondary" size="sm" phx-disable-with="Mengirim...">
                Kirim tautan konfirmasi
              </.button>
            </.form>
          </div>
          
          <div class="rk-card p-4 sm:p-5">
            <h2 class="text-base font-semibold text-ink">Username</h2>
            
            <p class="mt-1 text-sm text-ink-muted">
              Profil Anda dapat dibuka di
              <.link
                navigate={~p"/u/#{@user.username}"}
                class="font-medium text-accent hover:underline"
              >
                /u/{@user.username}
              </.link>
            </p>
            
            <.form
              for={@username_form}
              id="username_form"
              phx-submit="simpan_username"
              class="mt-4 space-y-3"
            >
              <.input
                field={@username_form[:username]}
                label="Username"
                autocomplete="username"
                spellcheck="false"
                maxlength="30"
                hint="Huruf kecil, angka, dan garis bawah. Mengubah username membuat tautan lama tidak berlaku."
                required
              />
              <.button type="submit" variant="secondary" size="sm" phx-disable-with="Menyimpan...">
                Simpan username
              </.button>
            </.form>
          </div>
          
          <div class="rk-card p-4 sm:p-5">
            <h2 class="text-base font-semibold text-ink">Nama tampilan</h2>
            
            <p class="mt-1 text-sm text-ink-muted">
              Nama ini muncul pada postingan, komentar, dan kartu proyek.
            </p>
            
            <.form for={@nama_form} id="nama_form" phx-submit="simpan_nama" class="mt-4 space-y-3">
              <.input
                field={@nama_form[:display_name]}
                label="Nama tampilan"
                autocomplete="name"
                maxlength="60"
                required
              />
              <.button type="submit" variant="secondary" size="sm" phx-disable-with="Menyimpan...">
                Simpan nama
              </.button>
            </.form>
          </div>
          
          <div class="rk-card flex flex-wrap items-center gap-3 p-4 sm:p-5">
            <div class="min-w-0">
              <h2 class="text-base font-semibold text-ink">Profil publik</h2>
              
              <p class="mt-1 text-sm text-ink-muted">
                Bio, tautan, keahlian, dan ketersediaan diatur pada halaman profil.
              </p>
            </div>
            
            <.link navigate={~p"/profile/edit"} class="rk-btn rk-btn-secondary rk-btn-sm ml-auto">
              Sunting profil
            </.link>
          </div>
        </section>
         <%!-- ================= KEAMANAN ================= --%>
        <section :if={@tab == "keamanan"} class="space-y-4">
          <div class="rk-card p-4 sm:p-5">
            <h2 class="text-base font-semibold text-ink">Kata sandi</h2>
            
            <p class="mt-1 text-sm text-ink-muted">
              Setelah kata sandi diganti, semua sesi di perangkat lain otomatis berakhir.
            </p>
            
            <.form for={@sandi_form} id="sandi_form" phx-submit="simpan_sandi" class="mt-4 space-y-3">
              <.input
                field={@sandi_form[:password]}
                type="password"
                label="Kata sandi baru"
                autocomplete="new-password"
                spellcheck="false"
                hint="Minimal 12 karakter."
                required
              />
              <.input
                field={@sandi_form[:password_confirmation]}
                type="password"
                label="Ulangi kata sandi baru"
                autocomplete="new-password"
                spellcheck="false"
                required
              />
              <.button type="submit" variant="primary" size="sm" phx-disable-with="Menyimpan...">
                Perbarui kata sandi
              </.button>
            </.form>
          </div>
          
          <div class="rk-card p-4 sm:p-5">
            <h2 class="text-base font-semibold text-ink">Nonaktifkan akun</h2>
            
            <p class="mt-1 text-sm text-ink-muted">
              Akun tidak dapat dipakai masuk, tetapi datanya tetap tersimpan. Anda dapat
              mengaktifkannya kembali kapan saja dengan masuk memakai kata sandi.
            </p>
            
            <button
              type="button"
              phx-click="nonaktifkan_akun"
              data-confirm="Nonaktifkan akun Anda sekarang?"
              class="rk-btn rk-btn-secondary rk-btn-sm mt-4"
            >
              Nonaktifkan akun
            </button>
          </div>
          
          <div class="rk-card border-[var(--rk-danger)]/40 p-4 sm:p-5">
            <h2 class="text-base font-semibold text-[var(--rk-danger)]">Hapus akun permanen</h2>
            
            <p class="mt-1 text-sm leading-relaxed text-ink-muted">
              Seluruh postingan, komentar, pesan, proyek, dan relasi sosial Anda akan
              dihapus dan tidak dapat dipulihkan. Tindakan ini memerlukan sesi yang baru
              diautentikasi.
            </p>
            
            <form phx-submit="hapus_akun" class="mt-4 space-y-3">
              <div>
                <label for="konfirmasi-hapus" class="rk-label">
                  Ketik <span class="font-mono font-semibold text-ink">{@user.username}</span>
                  untuk mengonfirmasi
                </label>
                
                <input
                  id="konfirmasi-hapus"
                  name="konfirmasi"
                  type="text"
                  class="rk-input"
                  autocomplete="off"
                  spellcheck="false"
                  phx-change="ubah_konfirmasi_hapus"
                  value={@konfirmasi_hapus}
                />
              </div>
              
              <button
                type="submit"
                class="rk-btn rk-btn-danger rk-btn-sm"
                disabled={@konfirmasi_hapus != @user.username}
              >
                Hapus akun saya
              </button>
            </form>
          </div>
        </section>
         <%!-- ================= NOTIFIKASI ================= --%>
        <section :if={@tab == "notifikasi"} class="space-y-4">
          <div class="rk-card p-4 sm:p-5">
            <h2 class="text-base font-semibold text-ink">Jenis notifikasi</h2>
            
            <p class="mt-1 text-sm text-ink-muted">
              Matikan jenis yang tidak ingin Anda terima. Notifikasi dalam aplikasi tetap
              tersimpan pada daftar, hanya tidak dihitung sebagai belum dibaca.
            </p>
            
            <div class="mt-4 overflow-x-auto">
              <table class="w-full text-left text-sm">
                <caption class="sr-only">Preferensi notifikasi per jenis</caption>
                
                <thead class="border-b border-line text-xs uppercase tracking-wider text-ink-muted">
                  <tr>
                    <th scope="col" class="py-2 pr-4 font-semibold">Jenis</th>
                    
                    <th scope="col" class="py-2 pr-4 font-semibold">Dalam aplikasi</th>
                    
                    <th scope="col" class="py-2 font-semibold">Email</th>
                  </tr>
                </thead>
                
                <tbody class="divide-y divide-line">
                  <tr :for={preferensi <- @preferensi}>
                    <th scope="row" class="py-2.5 pr-4 text-left font-medium text-ink">
                      {RuangKarya.Notifications.Notification.label_jenis(preferensi.type)}
                    </th>
                    
                    <td class="py-2.5 pr-4">
                      <input
                        type="checkbox"
                        class="size-4 rounded border-line-strong accent-[var(--rk-accent)]"
                        checked={preferensi.in_app}
                        phx-click="ubah_preferensi"
                        phx-value-jenis={preferensi.type}
                        phx-value-kolom="in_app"
                        phx-value-nilai={to_string(!preferensi.in_app)}
                        aria-label={"Notifikasi dalam aplikasi untuk " <> RuangKarya.Notifications.Notification.label_jenis(preferensi.type)}
                      />
                    </td>
                    
                    <td class="py-2.5">
                      <input
                        type="checkbox"
                        class="size-4 rounded border-line-strong accent-[var(--rk-accent)]"
                        checked={preferensi.email}
                        phx-click="ubah_preferensi"
                        phx-value-jenis={preferensi.type}
                        phx-value-kolom="email"
                        phx-value-nilai={to_string(!preferensi.email)}
                        aria-label={"Notifikasi email untuk " <> RuangKarya.Notifications.Notification.label_jenis(preferensi.type)}
                      />
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
          </div>
          
          <div class="rk-card flex flex-wrap items-center gap-3 p-4">
            <p class="text-sm text-ink-muted">Lihat seluruh notifikasi yang pernah masuk.</p>
            
            <.link navigate={~p"/notifications"} class="rk-btn rk-btn-secondary rk-btn-sm ml-auto">
              Buka notifikasi
            </.link>
          </div>
        </section>
         <%!-- ================= TAMPILAN ================= --%>
        <section :if={@tab == "tampilan"} class="space-y-4">
          <div class="rk-card p-4 sm:p-5">
            <h2 class="text-base font-semibold text-ink">Tema</h2>
            
            <p class="mt-1 text-sm text-ink-muted">
              Pilihan tersimpan di peramban ini dan di akun Anda.
            </p>
            
            <div class="mt-4 grid gap-2 sm:grid-cols-3" role="group" aria-label="Pilih tema">
              <button
                :for={
                  {nilai, label, ikon} <- [
                    {"light", "Terang", "sun"},
                    {"dark", "Gelap", "moon"},
                    {"system", "Ikuti sistem", "monitor"}
                  ]
                }
                type="button"
                phx-click={JS.dispatch("phx:set-theme") |> JS.push("pilih_tema")}
                phx-value-tema={nilai}
                data-phx-theme={nilai}
                class={[
                  "flex items-center gap-2.5 rounded-[var(--radius-field)] border p-3 text-sm",
                  if(@setelan.theme == nilai,
                    do: "border-accent bg-accent-soft text-accent",
                    else: "border-line text-ink-soft hover:border-line-strong"
                  )
                ]}
                aria-pressed={to_string(@setelan.theme == nilai)}
              >
                <.icon name={ikon} class="size-4" /> {label}
              </button>
            </div>
          </div>
          
          <.form
            for={@setelan_form}
            id="setelan_form"
            phx-submit="simpan_tampilan"
            class="rk-card space-y-4 p-4 sm:p-5"
          >
            <h2 class="text-base font-semibold text-ink">Kenyamanan dan privasi</h2>
            
            <.input
              field={@setelan_form[:reduced_motion]}
              type="checkbox"
              label="Kurangi gerakan"
              hint="Mematikan animasi transisi agar tampilan terasa lebih tenang."
            />
            <.input
              field={@setelan_form[:show_activity]}
              type="checkbox"
              label="Tampilkan status aktivitas"
              hint="Bila dimatikan, pengguna lain tidak melihat kapan Anda terakhir aktif."
            />
            <.input
              field={@setelan_form[:email_notifications]}
              type="checkbox"
              label="Kirim ringkasan melalui email"
              hint="Hanya untuk notifikasi yang jenisnya juga Anda aktifkan pada bagian notifikasi."
            />
            <.input
              field={@setelan_form[:allow_messages_from]}
              type="select"
              label="Siapa yang boleh mengirim pesan"
              options={[
                {"Semua orang", "everyone"},
                {"Hanya yang saya ikuti", "followers"},
                {"Tidak ada", "nobody"}
              ]}
            />
            <div class="flex justify-end border-t border-line pt-4">
              <.button type="submit" variant="primary" size="sm" phx-disable-with="Menyimpan...">
                Simpan preferensi
              </.button>
            </div>
          </.form>
        </section>
      </div>
    </Layouts.app>
    """
  end
end
