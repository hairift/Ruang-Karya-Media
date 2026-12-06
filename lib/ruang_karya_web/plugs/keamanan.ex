defmodule RuangKaryaWeb.Plugs.Keamanan do
  @moduledoc """
  Menambahkan nonce per permintaan dan header Content Security Policy.

  Skrip sebaris pada tata letak akar hanya diizinkan melalui nonce, sehingga
  `'unsafe-inline'` tidak diperlukan untuk JavaScript. Gaya sebaris masih
  diizinkan karena LiveView memakai atribut `style` untuk penyesuaian kecil
  (misalnya lebar bilah kemajuan), dan atribut tersebut tidak dapat diberi
  nonce.

  `connect-src` menyertakan `ws:` dan `wss:` agar kanal LiveView tetap bekerja
  pada koneksi aman maupun lokal.
  """

  import Plug.Conn

  @panjang_nonce 18

  def init(opts), do: opts

  def call(conn, _opts) do
    nonce = nonce()
    conn = assign(conn, :csp_nonce, nonce)

    put_resp_header(conn, "content-security-policy", kebijakan(nonce))
  end

  @doc "Nilai nonce yang dipakai pada permintaan ini."
  def nonce do
    Base.url_encode64(:crypto.strong_rand_bytes(@panjang_nonce), padding: false)
  end

  defp kebijakan(nonce) do
    [
      "default-src 'self'",
      "script-src 'self' 'nonce-#{nonce}'",
      "style-src 'self' 'unsafe-inline'",
      "img-src 'self' data: blob:",
      "media-src 'self'",
      "font-src 'self'",
      "connect-src 'self' ws: wss:",
      "object-src 'none'",
      "base-uri 'self'",
      "form-action 'self'",
      "frame-ancestors 'none'"
    ]
    |> Enum.join("; ")
  end
end
