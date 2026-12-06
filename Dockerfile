# Membangun rilis RuangKarya dalam dua tahap.
#
# Tahap pertama memasang dependensi, mengompilasi, dan membangun aset.
# Tahap kedua hanya memuat artefak rilis sehingga gambar akhir jauh lebih kecil
# dan tidak memuat kompilator maupun kode sumber.
#
# Tag gambar dasar menyertakan tanggal Debian. Bila tag di bawah tidak tersedia
# untuk versi Elixir/OTP yang dipakai, sesuaikan ARG saat membangun:
#
#   docker build \
#     --build-arg ELIXIR_VERSION=1.20.5 \
#     --build-arg OTP_VERSION=29.0 \
#     --build-arg DEBIAN_VERSION=bookworm-20250630-slim \
#     -t ruangkarya:1.0.0 .

ARG ELIXIR_VERSION=1.20.5
ARG OTP_VERSION=29.0
ARG DEBIAN_VERSION=bookworm-20250630-slim

ARG BUILDER_IMAGE="hexpm/elixir:${ELIXIR_VERSION}-erlang-${OTP_VERSION}-debian-${DEBIAN_VERSION}"
ARG RUNNER_IMAGE="debian:${DEBIAN_VERSION}"

# ---------------------------------------------------------------- tahap build
FROM ${BUILDER_IMAGE} AS builder

# build-essential diperlukan untuk mengompilasi NIF stb_image dan bcrypt.
RUN apt-get update -y \
  && apt-get install -y --no-install-recommends \
     build-essential git curl ca-certificates locales \
  && rm -rf /var/lib/apt/lists/*

RUN locale-gen en_US.UTF-8
ENV LANG=en_US.UTF-8 LANGUAGE=en_US:en LC_ALL=en_US.UTF-8

ENV MIX_ENV=prod

WORKDIR /app

# Pasang hex dan rebar lebih dahulu agar lapisan ini dapat di-cache.
RUN mix local.hex --force && mix local.rebar --force

# Dependensi dipisah agar perubahan kode tidak membatalkan cache unduhan.
COPY mix.exs mix.lock ./
RUN mix deps.get --only prod
RUN mkdir config

# Berkas konfigurasi dikompilasi lebih dahulu.
COPY config/config.exs config/prod.exs config/runtime.exs config/
RUN mix deps.compile

# Kode aplikasi.
COPY priv priv
COPY lib lib
COPY assets assets

# Binari Tailwind dan Esbuild diunduh pada tahap ini, bukan saat berjalan.
RUN mix assets.setup
RUN mix compile

# Aset: Tailwind, Esbuild, lalu digest.
RUN mix assets.deploy

# Rilis OTP.
COPY config/runtime.exs config/
RUN mix release

# -------------------------------------------------------------- tahap berjalan
FROM ${RUNNER_IMAGE} AS runner

RUN apt-get update -y \
  && apt-get install -y --no-install-recommends \
     libstdc++6 openssl libncurses6 ca-certificates locales tini curl \
  && rm -rf /var/lib/apt/lists/*

RUN locale-gen en_US.UTF-8
ENV LANG=en_US.UTF-8 LANGUAGE=en_US:en LC_ALL=en_US.UTF-8

# Jalankan sebagai pengguna biasa, bukan root.
RUN groupadd --system --gid 1000 ruangkarya \
  && useradd --system --uid 1000 --gid ruangkarya --create-home ruangkarya

ENV HOME=/home/ruangkarya
ENV MIX_ENV=prod
ENV PHX_SERVER=true

WORKDIR /app

COPY --from=builder --chown=ruangkarya:ruangkarya /app/_build/prod/rel/ruang_karya ./

# Direktori unggahan harus berada pada volume persisten saat kontainer berjalan.
RUN mkdir -p /app/priv/static/uploads \
  && chown -R ruangkarya:ruangkarya /app/priv/static/uploads

USER ruangkarya

EXPOSE 4000

ENTRYPOINT ["/usr/bin/tini", "--"]

# Migrasi dijalankan sebelum server dinyalakan. Pada penyebaran multi-node,
# jalankan migrasi pada satu wadah khusus agar tidak berjalan bersamaan.
CMD ["/bin/sh", "-c", "bin/ruang_karya eval 'RuangKarya.Release.migrate()' && bin/ruang_karya start"]
