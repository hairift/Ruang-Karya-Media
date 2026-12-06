defmodule RuangKarya.Release do
  @moduledoc """
  Tugas-tugas yang dijalankan terhadap rilis OTP di lingkungan produksi.

  Rilis tidak memuat `Mix`, sehingga perintah seperti `mix ecto.migrate` tidak
  tersedia. Modul ini menyediakan penggantinya agar operator dapat menjalankan
  migrasi lewat `bin/ruang_karya eval`.

  Contoh pemakaian:

      bin/ruang_karya eval "RuangKarya.Release.migrate()"
      bin/ruang_karya eval "RuangKarya.Release.rollback(RuangKarya.Repo, 20260101000000)"
  """

  @app :ruang_karya

  @doc """
  Menjalankan seluruh migrasi yang belum diterapkan pada semua repositori.

  Mengembalikan `:ok` bila berhasil atau `{:error, term()}` bila gagal.
  """
  def migrate do
    load_app()

    for repo <- repos() do
      with {:ok, _, _} <- Ecto.Migrator.with_repo(repo, &Ecto.Migrator.run(&1, :up, all: true)) do
        :ok
      else
        {:error, alasan} -> {:error, alasan}
      end
    end
  end

  @doc """
  Mengembalikan migrasi sampai versi tertentu.

  Versi `0` mengembalikan seluruh migrasi. Gunakan dengan hati-hati: rollback
  yang menghapus kolom akan menghilangkan data pada kolom tersebut.
  """
  def rollback(repo, versi) do
    load_app()

    with {:ok, _, _} <- Ecto.Migrator.with_repo(repo, &Ecto.Migrator.run(&1, :down, to: versi)) do
      :ok
    else
      {:error, alasan} -> {:error, alasan}
    end
  end

  @doc """
  Menampilkan versi migrasi yang sudah diterapkan. Membantu memastikan rilis
  dan basis data berada pada tingkat yang sama.
  """
  def status do
    load_app()

    for repo <- repos() do
      {:ok, _, _} =
        Ecto.Migrator.with_repo(repo, fn repo ->
          terpasang = Ecto.Migrator.migrations(repo)

          IO.puts("Repo #{inspect(repo)}")

          Enum.each(terpasang, fn
            {:up, versi, nama} -> IO.puts("  [terpasang] #{versi} #{nama}")
            {:down, versi, nama} -> IO.puts("  [tertunda]  #{versi} #{nama}")
          end)
        end)
    end

    :ok
  end

  defp repos do
    Application.fetch_env!(@app, :ecto_repos)
  end

  defp load_app do
    Application.load(@app)
  end
end
