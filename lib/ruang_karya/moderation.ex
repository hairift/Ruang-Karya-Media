defmodule RuangKarya.Moderation do
  @moduledoc """
  Context untuk pelaporan konten, tindakan moderasi, dan jejak audit.

  Seluruh tindakan administratif dicatat pada `audit_logs` agar dapat ditelusuri
  kembali oleh administrator lain.
  """

  import Ecto.Query, warn: false

  alias RuangKarya.Repo
  alias RuangKarya.Accounts.User
  alias RuangKarya.Moderation.{Report, ModerationAction, AuditLog}

  @page_size 20

  ## Laporan

  @doc """
  Mengirim laporan baru.

  Laporan ganda dari pelapor yang sama untuk sasaran yang sama diabaikan agar
  antrean moderasi tidak dipenuhi duplikasi.
  """
  def report(%User{} = pelapor, subject_type, subject_id, attrs) do
    sudah_ada =
      Repo.exists?(
        from r in Report,
          where:
            r.reporter_id == ^pelapor.id and r.subject_type == ^subject_type and
              r.subject_id == ^subject_id and r.status in ["open", "reviewing"]
      )

    if sudah_ada do
      {:error, :sudah_dilaporkan}
    else
      %Report{reporter_id: pelapor.id, subject_type: subject_type, subject_id: subject_id}
      |> Report.changeset(attrs)
      |> Repo.insert()
    end
  end

  @doc """
  Daftar laporan untuk antrean moderasi.

  Opsi: `:status`, `:status_in`, `:subject_type`, `:page`, `:page_size`.
  """
  def list_reports(opts \\ []) do
    page = max(Keyword.get(opts, :page, 1), 1)
    page_size = Keyword.get(opts, :page_size, @page_size)

    from(r in Report, order_by: [desc: r.inserted_at])
    |> filter_eq(:status, Keyword.get(opts, :status))
    |> filter_in(:status, Keyword.get(opts, :status_in))
    |> filter_eq(:subject_type, Keyword.get(opts, :subject_type))
    |> limit(^page_size)
    |> offset(^((page - 1) * page_size))
    |> preload([:reporter, :resolved_by])
    |> Repo.all()
  end

  @doc "Menghitung laporan dengan filter yang sama seperti `list_reports/1`."
  def count_reports(opts \\ []) do
    from(r in Report)
    |> filter_eq(:status, Keyword.get(opts, :status))
    |> filter_in(:status, Keyword.get(opts, :status_in))
    |> filter_eq(:subject_type, Keyword.get(opts, :subject_type))
    |> Repo.aggregate(:count)
  end

  defp filter_eq(query, _field, nil), do: query
  defp filter_eq(query, _field, ""), do: query
  defp filter_eq(query, field, value), do: from(r in query, where: field(r, ^field) == ^value)

  defp filter_in(query, _field, nil), do: query
  defp filter_in(query, _field, []), do: query
  defp filter_in(query, field, nilai), do: from(r in query, where: field(r, ^field) in ^nilai)

  @doc "Mengambil laporan berdasarkan id."
  def get_report!(id), do: Repo.get!(Report, id) |> Repo.preload([:reporter, :resolved_by])

  @doc "Menandai laporan sedang ditinjau."
  def mark_reviewing(%Report{} = report) do
    report |> Ecto.Changeset.change(status: "reviewing") |> Repo.update()
  end

  @doc "Menyelesaikan laporan dengan catatan resolusi."
  def resolve_report(%Report{} = report, %User{} = moderator, attrs) do
    attrs = Map.new(attrs, fn {k, v} -> {to_string(k), v} end)

    report
    |> Report.resolusi_changeset(%{
      status: Map.get(attrs, "status", "resolved"),
      resolution_note: Map.get(attrs, "resolution_note")
    })
    |> Ecto.Changeset.put_change(:resolved_by_id, moderator.id)
    |> Ecto.Changeset.put_change(:resolved_at, DateTime.utc_now(:second))
    |> Repo.update()
    |> case do
      {:ok, report} ->
        log(moderator, "report.resolved", "report", report.id, %{"status" => report.status})
        {:ok, report}

      error ->
        error
    end
  end

  @doc "Menghitung laporan yang belum selesai."
  def count_open_reports do
    Repo.aggregate(from(r in Report, where: r.status in ["open", "reviewing"]), :count)
  end

  ## Tindakan moderasi

  @doc """
  Menjatuhkan tindakan moderasi pada pengguna.

  Tindakan `suspend` membutuhkan `expires_at`. Tindakan `ban` mengubah status
  akun menjadi `banned`, sedangkan `reinstate` mengembalikannya ke `active`.
  """
  def take_action(%User{} = moderator, %User{} = sasaran, attrs) do
    attrs = Map.new(attrs, fn {k, v} -> {to_string(k), v} end)
    aksi = Map.get(attrs, "action")

    if aksi == "suspend" and blank?(Map.get(attrs, "expires_at")) do
      {:error, :butuh_tanggal_berakhir}
    else
      Repo.transact(fn ->
        with {:ok, action} <-
               %ModerationAction{moderator_id: moderator.id, target_user_id: sasaran.id}
               |> ModerationAction.changeset(%{
                 action: aksi,
                 reason: Map.get(attrs, "reason"),
                 expires_at: parse_datetime(Map.get(attrs, "expires_at"))
               })
               |> Repo.insert(),
             {:ok, sasaran} <- terapkan_status(sasaran, aksi, action) do
          log(moderator, "moderation.#{aksi}", "user", sasaran.id, %{"alasan" => action.reason})

          RuangKarya.Notifications.notify(sasaran.id, %{
            type: "moderation_action",
            actor_id: moderator.id,
            subject_type: "moderation_action",
            subject_id: action.id,
            data: %{
              "aksi" => ModerationAction.label_aksi(aksi),
              "alasan" => action.reason
            }
          })

          {:ok, action}
        end
      end)
    end
  end

  defp terapkan_status(sasaran, aksi, action) do
    perubahan =
      case aksi do
        "ban" -> %{status: "banned", suspended_until: nil}
        "suspend" -> %{status: "suspended", suspended_until: action.expires_at}
        "restrict" -> %{status: "restricted", suspended_until: action.expires_at}
        "reinstate" -> %{status: "active", suspended_until: nil}
        _ -> %{}
      end

    if perubahan == %{} do
      {:ok, sasaran}
    else
      sasaran |> Ecto.Changeset.change(perubahan) |> Repo.update()
    end
  end

  defp parse_datetime(nil), do: nil
  defp parse_datetime(""), do: nil

  defp parse_datetime(nilai) when is_binary(nilai) do
    case NaiveDateTime.from_iso8601(nilai <> ":00") do
      {:ok, naive} -> DateTime.from_naive!(naive, "Etc/UTC")
      _ -> nil
    end
  end

  defp parse_datetime(%DateTime{} = nilai), do: nilai

  defp blank?(nil), do: true
  defp blank?(""), do: true
  defp blank?(_), do: false

  @doc "Riwayat tindakan moderasi pada seorang pengguna."
  def list_actions_for_user(user_id) do
    Repo.all(
      from(a in ModerationAction,
        where: a.target_user_id == ^user_id,
        order_by: [desc: a.inserted_at],
        preload: [[moderator: :profile]]
      )
    )
  end

  @doc "Riwayat tindakan moderasi terbaru secara keseluruhan."
  def list_recent_actions(limit \\ 20) do
    Repo.all(
      from(a in ModerationAction,
        order_by: [desc: a.inserted_at],
        limit: ^limit,
        preload: [[moderator: :profile], [target_user: :profile]]
      )
    )
  end

  ## Audit

  @doc "Mencatat entri audit. Kegagalan pencatatan tidak menggagalkan aksi utama."
  def log(actor, action, target_type, target_id, metadata \\ %{})

  def log(%User{} = actor, action, target_type, target_id, metadata) do
    %AuditLog{actor_id: actor.id}
    |> AuditLog.changeset(%{
      action: action,
      target_type: target_type,
      target_id: target_id,
      metadata: metadata
    })
    |> Repo.insert()
  end

  def log(_actor, _action, _target_type, _target_id, _metadata), do: {:error, :tanpa_aktor}

  @doc "Daftar jejak audit terbaru."
  def list_audit_logs(opts \\ []) do
    page = max(Keyword.get(opts, :page, 1), 1)
    page_size = Keyword.get(opts, :page_size, 30)
    aksi = Keyword.get(opts, :action)

    from(a in AuditLog, order_by: [desc: a.inserted_at])
    |> then(fn query ->
      if aksi, do: from(a in query, where: like(a.action, ^"#{aksi}%")), else: query
    end)
    |> limit(^page_size)
    |> offset(^((page - 1) * page_size))
    |> preload([:actor])
    |> Repo.all()
  end

  @doc "Jumlah entri audit."
  def count_audit_logs do
    Repo.aggregate(AuditLog, :count)
  end
end
