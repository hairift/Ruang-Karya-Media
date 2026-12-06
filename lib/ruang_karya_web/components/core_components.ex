defmodule RuangKaryaWeb.CoreComponents do
  @moduledoc """
  Komponen antarmuka dasar RUANGKARYA.

  Komponen di modul ini dipakai lintas halaman: tombol, kolom formulir, dialog,
  pesan kilat, dan penanda status. Semuanya mengutamakan HTML semantik, label
  yang terhubung ke kolom input, serta indikator fokus yang terlihat.
  """

  use Phoenix.Component
  import RuangKaryaWeb.Components.Icon

  alias Phoenix.LiveView.JS

  ## Pesan kilat

  attr :id, :string, default: nil
  attr :kind, :atom, values: [:info, :error, :success], default: :info
  attr :title, :string, default: nil
  slot :inner_block, required: true
  attr :rest, :global

  @doc "Menampilkan satu pesan kilat."
  def flash(assigns) do
    ~H"""
    <div
      id={@id}
      role={if @kind == :error, do: "alert", else: "status"}
      class={[
        "flex items-start gap-3 rounded-[var(--radius-card)] border px-4 py-3 text-sm",
        @kind == :info && "border-line bg-surface text-ink-soft",
        @kind == :success && "border-transparent bg-[var(--rk-success-soft)] text-[var(--rk-success)]",
        @kind == :error && "border-transparent bg-[var(--rk-danger-soft)] text-[var(--rk-danger)]"
      ]}
      {@rest}
    >
      <.icon
        name={
          if @kind == :error,
            do: "circle-alert",
            else: if(@kind == :success, do: "circle-check", else: "info")
        }
        class="mt-0.5 size-4 shrink-0"
      />
      <div class="min-w-0 flex-1">
        <p :if={@title} class="font-semibold">{@title}</p>
        <p class="leading-relaxed">{render_slot(@inner_block)}</p>
      </div>
    </div>
    """
  end

  attr :flash, :map, required: true
  attr :id, :string, default: "flash-group"

  @doc "Menampilkan seluruh pesan kilat yang aktif."
  def flash_group(assigns) do
    ~H"""
    <div
      id={@id}
      class="pointer-events-none fixed inset-x-0 bottom-4 z-50 flex flex-col items-center gap-2 px-4 sm:bottom-6"
      aria-live="polite"
    >
      <div class="pointer-events-auto flex w-full max-w-md flex-col gap-2">
        <.flash :if={msg = Phoenix.Flash.get(@flash, :info)} id="flash-info" kind={:info}>
          {msg}
        </.flash>
        <.flash :if={msg = Phoenix.Flash.get(@flash, :error)} id="flash-error" kind={:error}>
          {msg}
        </.flash>
      </div>
    </div>
    """
  end

  ## Tombol

  attr :variant, :string, values: ~w(primary secondary ghost danger), default: "secondary"
  attr :size, :string, values: ~w(sm md lg icon), default: "md"
  attr :type, :string, default: "button"

  attr :rest, :global,
    include: ~w(href navigate patch disabled form name value method download target rel)

  slot :inner_block, required: true

  @doc """
  Tombol serbaguna.

  Bila atribut `href` diisi, komponen dirender sebagai tautan sehingga tetap
  dapat dibuka di tab baru dan dikenali sebagai navigasi oleh pembaca layar.
  """
  def button(%{rest: rest} = assigns) do
    # Nama tag diberikan sebagai string karena `dynamic_tag` menerima HTML aman.
    tag = if rest[:href], do: "a", else: "button"

    # `type` hanya berlaku untuk elemen tombol. Nilainya digabung ke peta atribut
    # agar diteruskan sebagai atribut global, bukan sebagai atribut komponen.
    atribut = if tag == "button", do: Map.put(rest, :type, assigns.type), else: rest

    assigns = assign(assigns, tag: tag, atribut: atribut)

    ~H"""
    <.dynamic_tag
      tag_name={@tag}
      class={[
        "rk-btn",
        @variant == "primary" && "rk-btn-primary",
        @variant == "secondary" && "rk-btn-secondary",
        @variant == "ghost" && "rk-btn-ghost",
        @variant == "danger" && "rk-btn-danger",
        @size == "sm" && "rk-btn-sm",
        @size == "lg" && "rk-btn-lg",
        @size == "icon" && "rk-btn-icon"
      ]}
      {@atribut}
    >
      {render_slot(@inner_block)}
    </.dynamic_tag>
    """
  end

  ## Kolom formulir

  attr :id, :string, default: nil
  attr :name, :string, default: nil
  attr :label, :string, default: nil
  attr :value, :any, default: nil
  attr :type, :string, default: "text"
  attr :field, Phoenix.HTML.FormField, default: nil
  attr :errors, :list, default: []
  attr :hint, :string, default: nil
  attr :required, :boolean, default: false
  attr :rows, :string, default: "4"
  attr :options, :list, default: []

  attr :rest, :global,
    include: ~w(autocomplete placeholder disabled readonly min max step accept multiple inputmode
         phx-debounce phx-change phx-blur phx-keydown maxlength pattern)

  @doc """
  Kolom formulir dengan label, petunjuk, dan pesan kesalahan.

  Mendukung `field` dari `Phoenix.HTML.FormField` maupun atribut `name` dan
  `value` biasa. Setiap pesan kesalahan terhubung ke kolom melalui
  `aria-describedby`.
  """
  def input(%{field: %Phoenix.HTML.FormField{} = field} = assigns) do
    errors = if Phoenix.Component.used_input?(field), do: field.errors, else: []

    assigns
    |> assign(:field, nil)
    |> assign(:id, assigns.id || field.id)
    |> assign(:name, field.name)
    |> assign(:value, field.value)
    |> assign(:errors, Enum.map(errors, &pesan_error/1))
    |> input_control()
  end

  def input(assigns) do
    assigns = assign(assigns, :errors, Enum.map(List.wrap(assigns.errors), &pesan_error/1))
    input_control(assigns)
  end

  defp input_control(%{type: "hidden"} = assigns) do
    ~H"""
    <input type="hidden" id={@id} name={@name} value={@value} />
    """
  end

  defp input_control(assigns) do
    ~H"""
    <div class="w-full">
      <label :if={@label && @type != "checkbox"} for={@id} class="rk-label">
        {@label}<span :if={@required} class="text-[var(--rk-danger)]" aria-hidden="true"> *</span>
        <span :if={@required} class="rk-sr-only">(wajib diisi)</span>
      </label>

      <textarea
        :if={@type == "textarea"}
        id={@id}
        name={@name}
        rows={@rows}
        class={["rk-textarea", @errors != [] && "border-[var(--rk-danger)]"]}
        aria-invalid={@errors != [] && "true"}
        aria-describedby={deskripsi_id(assigns)}
        required={@required}
        {@rest}
      >{Phoenix.HTML.Form.normalize_value("textarea", @value)}</textarea>

      <select
        :if={@type == "select"}
        id={@id}
        name={@name}
        class={["rk-select", @errors != [] && "border-[var(--rk-danger)]"]}
        aria-invalid={@errors != [] && "true"}
        aria-describedby={deskripsi_id(assigns)}
        required={@required}
        {@rest}
      >
        <option :if={@hint} value="">{@hint}</option>
        {Phoenix.HTML.Form.options_for_select(@options, @value)}
      </select>

      <div :if={@type == "checkbox"} class="flex items-start gap-3">
        <input
          type="checkbox"
          id={@id}
          name={@name}
          value="true"
          checked={@value in [true, "true"]}
          class="mt-1 size-4 rounded border-line-strong accent-[var(--rk-accent)]"
          aria-describedby={deskripsi_id(assigns)}
          {@rest}
        />
        <input type="hidden" name={@name} value="false" />
        <div class="min-w-0">
          <label for={@id} class="text-sm font-medium text-ink">{@label}</label>
          <p :if={@hint} id={"#{@id}-hint"} class="rk-hint mt-0.5">{@hint}</p>
        </div>
      </div>

      <input
        :if={@type not in ["textarea", "select", "checkbox"]}
        type={@type}
        id={@id}
        name={@name}
        value={Phoenix.HTML.Form.normalize_value(@type, @value)}
        class={["rk-input", @errors != [] && "border-[var(--rk-danger)]"]}
        aria-invalid={@errors != [] && "true"}
        aria-describedby={deskripsi_id(assigns)}
        required={@required}
        {@rest}
      />

      <p :if={@hint && @type != "checkbox"} id={"#{@id}-hint"} class="rk-hint">{@hint}</p>

      <p :for={msg <- @errors} id={"#{@id}-error"} class="rk-error" role="alert">
        <.icon name="circle-alert" class="mt-0.5 size-3.5 shrink-0" />
        <span>{msg}</span>
      </p>
    </div>
    """
  end

  defp deskripsi_id(assigns) do
    [
      assigns.hint && assigns.type != "checkbox" && "#{assigns.id}-hint",
      assigns.errors != [] && "#{assigns.id}-error"
    ]
    |> Enum.filter(& &1)
    |> case do
      [] -> nil
      daftar -> Enum.join(daftar, " ")
    end
  end

  @doc "Mengambil pesan dari tuple kesalahan Ecto."
  def pesan_error(%{message: pesan}), do: pesan_error(pesan)
  def pesan_error({pesan, _opts}) when is_binary(pesan), do: pesan
  def pesan_error(pesan) when is_binary(pesan), do: pesan
  def pesan_error(_), do: "nilai tidak valid"

  @doc "Menerjemahkan pesan kesalahan bawaan Ecto ke Bahasa Indonesia."
  def translate_error({pesan, opts}) do
    teks =
      case pesan do
        "can't be blank" -> "wajib diisi"
        "has already been taken" -> "sudah dipakai"
        "is invalid" -> "tidak valid"
        lain -> lain
      end

    if opts[:count] do
      String.replace(teks, "%{count}", to_string(opts[:count]))
    else
      teks
    end
  end

  def translate_error(pesan) when is_binary(pesan), do: pesan

  @doc "Menerjemahkan daftar kesalahan."
  def translate_errors(errors) when is_list(errors) do
    Enum.map(errors, &translate_error/1)
  end

  ## Dialog

  attr :id, :string, required: true
  attr :title, :string, required: true
  attr :description, :string, default: nil
  attr :show, :boolean, default: false
  attr :on_cancel, :any, default: nil
  slot :inner_block, required: true
  slot :footer

  @doc """
  Dialog modal yang dapat ditutup dengan tombol Escape.

  Fokus dipindahkan ke panel dialog saat dibuka. Perubahan tampilan memakai
  `JS.show`/`JS.hide` sehingga tidak memerlukan JavaScript tambahan.
  """
  def modal(assigns) do
    ~H"""
    <div
      id={@id}
      class="fixed inset-0 z-50 hidden items-center justify-center p-4"
      role="dialog"
      aria-modal="true"
      aria-labelledby={"#{@id}-judul"}
      aria-describedby={@description && "#{@id}-deskripsi"}
      phx-window-keydown={@show && @on_cancel}
      phx-key="escape"
      phx-mounted={
        @show &&
          JS.show(to: "##{@id}", transition: {"", "", ""}, time: 0)
          |> JS.focus_first(to: "##{@id}-panel")
      }
    >
      <div
        class="absolute inset-0 bg-[rgb(18_24_38_/_0.55)]"
        phx-click={@on_cancel}
        aria-hidden="true"
      >
      </div>

      <div
        id={"#{@id}-panel"}
        class="relative z-10 w-full max-w-lg overflow-y-auto rounded-[var(--radius-card)] border border-line bg-surface p-6 shadow-[var(--rk-shadow-md)]"
        style="max-height: min(85vh, 40rem)"
        tabindex="-1"
      >
        <div class="flex items-start justify-between gap-4">
          <div>
            <h2 id={"#{@id}-judul"} class="text-lg font-semibold text-ink">{@title}</h2>
            <p :if={@description} id={"#{@id}-deskripsi"} class="mt-1 text-sm text-ink-muted">
              {@description}
            </p>
          </div>
          <button
            :if={@on_cancel}
            type="button"
            class="rk-btn rk-btn-ghost rk-btn-icon"
            phx-click={@on_cancel}
            aria-label="Tutup dialog"
          >
            <.icon name="x" class="size-4" />
          </button>
        </div>

        <div class="mt-4 text-sm text-ink-soft">{render_slot(@inner_block)}</div>

        <div :if={@footer != []} class="mt-6 flex flex-wrap justify-end gap-2">
          {render_slot(@footer)}
        </div>
      </div>
    </div>
    """
  end

  @doc "Menampilkan dialog berdasarkan id."
  def show_modal(id) do
    JS.show(to: "##{id}", display: "flex", transition: {"", "", ""}, time: 0)
  end

  @doc "Menyembunyikan dialog berdasarkan id."
  def hide_modal(id) do
    JS.hide(to: "##{id}", transition: {"", "", ""}, time: 0)
  end

  ## Keadaan kosong

  attr :icon, :string, default: "sparkles"
  attr :title, :string, required: true
  attr :description, :string, default: nil
  slot :action

  @doc "Menampilkan keadaan kosong dengan penjelasan dan aksi lanjutan."
  def empty_state(assigns) do
    ~H"""
    <div class="flex flex-col items-center justify-center rounded-[var(--radius-card)] border border-dashed border-line-strong bg-surface/60 px-6 py-12 text-center">
      <span class="mb-4 flex size-11 items-center justify-center rounded-full bg-accent-soft text-accent">
        <.icon name={@icon} class="size-5" />
      </span>
      <h3 class="text-base font-semibold text-ink">{@title}</h3>
      <p :if={@description} class="mt-1.5 max-w-sm text-sm text-ink-muted">{@description}</p>
      <div :if={@action != []} class="mt-5">{render_slot(@action)}</div>
    </div>
    """
  end

  ## Navigasi halaman

  attr :page, :integer, required: true
  attr :total_pages, :integer, required: true
  attr :path, :string, required: true
  attr :params, :map, default: %{}

  @doc "Navigasi halaman berbasis tautan agar dapat di-bookmark."
  def pagination(assigns) do
    ~H"""
    <nav
      :if={@total_pages > 1}
      class="mt-6 flex items-center justify-between gap-3"
      aria-label="Navigasi halaman"
    >
      <.link
        :if={@page > 1}
        patch={halaman_path(@path, @params, @page - 1)}
        class="rk-btn rk-btn-secondary rk-btn-sm"
        rel="prev"
      >
        <.icon name="chevron-left" class="size-4" /> Sebelumnya
      </.link>
      <span :if={@page <= 1}></span>

      <p class="text-xs text-ink-muted">Halaman {@page} dari {@total_pages}</p>

      <.link
        :if={@page < @total_pages}
        patch={halaman_path(@path, @params, @page + 1)}
        class="rk-btn rk-btn-secondary rk-btn-sm"
        rel="next"
      >
        Berikutnya <.icon name="chevron-right" class="size-4" />
      </.link>
      <span :if={@page >= @total_pages}></span>
    </nav>
    """
  end

  defp halaman_path(path, params, page) do
    query =
      params
      |> Map.new(fn {k, v} -> {to_string(k), v} end)
      |> Map.put("page", page)
      |> Enum.reject(fn {_k, v} -> v in [nil, ""] end)
      |> URI.encode_query()

    if query == "", do: path, else: "#{path}?#{query}"
  end
end
