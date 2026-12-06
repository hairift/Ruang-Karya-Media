defmodule RuangKarya.Accounts.UserNotifier do
  @moduledoc """
  Penyusun dan pengirim surel transaksional untuk alur akun.

  Setiap fungsi publik di sini menerima pengguna dan URL yang sudah ditandatangani
  oleh pemanggil (`RuangKarya.Accounts`), sehingga modul ini tidak pernah membuat
  token sendiri. Isi surel ditulis dalam Bahasa Indonesia dan menyertakan tautan
  cadangan dalam bentuk teks biasa agar tetap terbaca pada klien surel yang
  memblokir HTML.

  Pengiriman dilakukan melalui `RuangKarya.Mailer`. Pada lingkungan pengembangan
  surel hanya masuk ke kotak surat lokal di `/dev/mailbox`.
  """

  import Swoosh.Email

  alias RuangKarya.Accounts.User
  alias RuangKarya.Mailer

  @pengirim {"RuangKarya", "no-reply@ruangkarya.id"}

  defp deliver(recipient, subject, body) do
    email =
      new()
      |> to(recipient)
      |> from(@pengirim)
      |> subject(subject)
      |> text_body(body)

    with {:ok, _metadata} <- Mailer.deliver(email) do
      {:ok, email}
    end
  end

  @doc """
  Mengirim instruksi konfirmasi alamat surel untuk akun yang baru mendaftar.

  Tautan berlaku selama tujuh hari sejak surel dikirim.
  """
  def deliver_confirmation_instructions(%User{} = user, url) do
    deliver(user.email, "Konfirmasi alamat surel RuangKarya", """

    ==============================

    Halo #{nama_panggilan(user)},

    Terima kasih sudah mendaftar di RuangKarya. Satu langkah lagi: konfirmasi
    alamat surel Anda dengan membuka tautan berikut.

    #{url}

    Tautan ini berlaku selama tujuh hari. Jika Anda tidak membuat akun di
    RuangKarya, abaikan saja surel ini tanpa tindakan apa pun.

    ==============================
    """)
  end

  @doc """
  Mengirim instruksi pengaturan ulang kata sandi.

  Tautan hanya dapat dipakai sekali dan berlaku selama satu hari.
  """
  def deliver_reset_password_instructions(%User{} = user, url) do
    deliver(user.email, "Atur ulang kata sandi RuangKarya", """

    ==============================

    Halo #{nama_panggilan(user)},

    Kami menerima permintaan untuk mengatur ulang kata sandi akun RuangKarya
    yang terhubung dengan alamat surel ini.

    Buka tautan berikut untuk membuat kata sandi baru:

    #{url}

    Tautan ini hanya dapat dipakai sekali dan berlaku selama satu hari. Setelah
    kata sandi diganti, semua sesi aktif di perangkat lain akan otomatis keluar.

    Jika Anda tidak meminta pengaturan ulang kata sandi, abaikan surel ini.
    Kata sandi lama Anda tetap berlaku dan akun Anda tidak berubah.

    ==============================
    """)
  end

  @doc """
  Mengirim instruksi perubahan alamat surel.

  Surel dikirim ke alamat **baru** agar pemilik alamat tersebut dapat menolak
  perubahan bila merasa tidak pernah memintanya.
  """
  def deliver_update_email_instructions(%User{} = user, url) do
    deliver(user.email, "Konfirmasi perubahan alamat surel RuangKarya", """

    ==============================

    Halo #{nama_panggilan(user)},

    Kami menerima permintaan untuk mengubah alamat surel akun RuangKarya Anda
    menjadi alamat yang menerima pesan ini.

    Konfirmasi perubahan dengan membuka tautan berikut:

    #{url}

    Tautan ini berlaku selama tujuh hari dan hanya dapat dipakai sekali.

    Jika Anda tidak meminta perubahan ini, abaikan surel ini. Alamat surel akun
    Anda tidak akan berubah sampai tautan di atas dibuka.

    ==============================
    """)
  end

  @doc """
  Mengirim tautan masuk tanpa kata sandi.

  Akun yang belum terverifikasi akan menerima instruksi konfirmasi terlebih
  dahulu, karena tautan masuk sekaligus memverifikasi kepemilikan surel.
  """
  def deliver_login_instructions(%User{confirmed_at: nil} = user, url) do
    deliver_confirmation_instructions(user, url)
  end

  def deliver_login_instructions(%User{} = user, url) do
    deliver(user.email, "Tautan masuk RuangKarya", """

    ==============================

    Halo #{nama_panggilan(user)},

    Buka tautan berikut untuk masuk ke akun RuangKarya Anda tanpa mengetik
    kata sandi:

    #{url}

    Tautan ini hanya dapat dipakai sekali dan berlaku selama sepuluh menit.

    Jika Anda tidak meminta tautan masuk, abaikan surel ini. Tidak ada yang
    berubah pada akun Anda.

    ==============================
    """)
  end

  # Nama panggilan dipakai agar sapaan terasa personal, tetapi tetap aman bila
  # pengguna belum mengisi nama tampilan.
  defp nama_panggilan(%User{display_name: nama}) when is_binary(nama) and nama != "" do
    nama |> String.split() |> List.first()
  end

  defp nama_panggilan(%User{username: username}) when is_binary(username), do: username
  defp nama_panggilan(%User{}), do: "Kreator"
end
