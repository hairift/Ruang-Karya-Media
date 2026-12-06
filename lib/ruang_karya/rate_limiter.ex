defmodule RuangKarya.RateLimiter do
  @moduledoc """
  Pembatas laju berbasis ETS.

  Dipakai untuk melindungi proses masuk, pendaftaran, pengiriman pesan, dan
  pembuatan konten dari penyalahgunaan. Pendekatan jendela tetap dipilih karena
  sederhana dan cukup untuk satu node. Untuk penerapan pada beberapa node,
  modul ini dapat diganti dengan penyimpanan bersama tanpa mengubah pemanggil.

  Tabel dibersihkan secara berkala agar entri kedaluwarsa tidak menumpuk.
  """

  use GenServer

  @tabel :ruang_karya_rate_limit
  @interval_bersih 60_000

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @doc """
  Memeriksa dan menambah hitungan untuk sebuah kunci.

  Mengembalikan `{:ok, sisa}` bila masih di bawah batas, atau
  `{:error, :dibatasi}` bila batas terlampaui.
  """
  def cek(kunci, batas, jendela_detik) do
    sekarang = System.monotonic_time(:millisecond)
    kedaluwarsa = sekarang + jendela_detik * 1000

    case :ets.lookup(@tabel, kunci) do
      [] ->
        :ets.insert(@tabel, {kunci, 1, kedaluwarsa})
        {:ok, batas - 1}

      [{^kunci, jumlah, batas_waktu}] ->
        if sekarang >= batas_waktu do
          :ets.insert(@tabel, {kunci, 1, kedaluwarsa})
          {:ok, batas - 1}
        else
          if jumlah >= batas do
            {:error, :dibatasi}
          else
            :ets.update_element(@tabel, kunci, {2, jumlah + 1})
            {:ok, batas - jumlah - 1}
          end
        end
    end
  rescue
    ArgumentError -> {:ok, 0}
  end

  @doc "Menghapus hitungan untuk sebuah kunci, misalnya setelah login berhasil."
  def reset(kunci) do
    :ets.delete(@tabel, kunci)
    :ok
  rescue
    ArgumentError -> :ok
  end

  @doc "Sisa percobaan yang masih tersedia untuk sebuah kunci."
  def sisa(kunci, batas) do
    case :ets.lookup(@tabel, kunci) do
      [{^kunci, jumlah, batas_waktu}] ->
        if System.monotonic_time(:millisecond) >= batas_waktu do
          batas
        else
          max(batas - jumlah, 0)
        end

      [] ->
        batas
    end
  rescue
    ArgumentError -> batas
  end

  @impl true
  def init(_opts) do
    :ets.new(@tabel, [:named_table, :public, :set, read_concurrency: true])
    schedule_cleanup()
    {:ok, %{}}
  end

  @impl true
  def handle_info(:bersihkan, state) do
    sekarang = System.monotonic_time(:millisecond)

    :ets.select_delete(@tabel, [
      {{:"$1", :"$2", :"$3"}, [{:<, :"$3", sekarang}], [true]}
    ])

    schedule_cleanup()
    {:noreply, state}
  end

  defp schedule_cleanup do
    Process.send_after(self(), :bersihkan, @interval_bersih)
  end
end
