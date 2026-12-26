ARG OS_IMAGE="debian:bookworm-slim"
# Version source: https://github.com/tmux/tmux/releases/latest
ARG TMUX_VERSION="3.8"
# Version source: https://www.php.net/releases/index.php?json
ARG PHP_VERSION="8.6.0"
# Version source: https://www.ruby-lang.org/en/downloads/releases/
ARG RUBY_VERSION="4.0.10"

FROM php:${PHP_VERSION}-cli-bookworm AS php-builder

# The upstream CLI leaves mbstring disabled. Phpactor needs it to handle
# multibyte offsets, so build the extension against this exact PHP ABI.
RUN apt-get update && apt-get install --no-install-recommends --yes libonig-dev \
  && docker-php-ext-install -j "$(nproc)" mbstring \
  && rm --recursive --force /var/lib/apt/lists/*

FROM ruby:${RUBY_VERSION}-slim-bookworm AS ruby-builder

COPY --chmod=0644 images/base/rubygems/operating_system.rb /tmp/rubygems-defaults.rb

# Use the system RubyGems directory so that the runtime and Ruby LSP work
# for both users without inheriting the donor image's shared writable home.
# Version source: https://rubygems.org/gems/ruby-lsp
ARG RUBY_LSP_VERSION="0.26.11"
# Version source: https://rubygems.org/gems/language_server-protocol
ARG LANGUAGE_SERVER_PROTOCOL_VERSION="3.17.0.6"
RUN unset GEM_HOME BUNDLE_APP_CONFIG \
  && gem install --no-document --minimal-deps \
    "language_server-protocol:${LANGUAGE_SERVER_PROTOCOL_VERSION}" \
    "ruby-lsp:${RUBY_LSP_VERSION}" \
  && gem_dir="$(gem environment home)" \
  && rm --force \
    "${gem_dir}/cache/language_server-protocol-${LANGUAGE_SERVER_PROTOCOL_VERSION}.gem" \
    "${gem_dir}/cache/ruby-lsp-${RUBY_LSP_VERSION}.gem" \
  && defaults_directory="$(ruby -e 'print RbConfig::CONFIG.fetch("rubylibdir")')/rubygems/defaults" \
  && install --directory "${defaults_directory}" \
  && install --mode=0644 /tmp/rubygems-defaults.rb "${defaults_directory}/operating_system.rb"

FROM ${OS_IMAGE} AS tmux-builder

RUN apt-get update && apt-get install --yes \
  bison \
  build-essential \
  ca-certificates \
  curl \
  jq \
  libevent-dev \
  libncurses-dev \
  pkg-config \
  && rm --recursive --force /var/lib/apt/lists/*

ARG TMUX_VERSION
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,target=/downloads,sharing=locked \
  /installers/tmux "${TMUX_VERSION}"

FROM ${OS_IMAGE} AS base

# Terminal and UTF-8 defaults.
ENV TERM="xterm-256color"
ENV COLORTERM="truecolor"
ENV LANG="C.UTF-8"
ENV LC_ALL="C.UTF-8"

# Install system tools. No browser is installed from apt: the image already
# carries Playwright's own Chromium and Firefox builds, and the wrapper on
# PATH at /usr/local/bin/chromium runs the Playwright Chromium. The fonts came
# in as dependencies of those packages, and a browser with no fonts renders
# every screenshot as boxes, so they are now requested by name. Package
# post-install scripts also seed root-owned database clusters; startup is
# suppressed and those unused clusters are removed in this same layer because
# user services initialize their own XDG data directories.
# Version source: https://download.docker.com/linux/debian/dists/bookworm/stable/binary-amd64/Packages
ARG DOCKER_ENGINE_VERSION="5:29.10.1-1~debian.12~bookworm"
# Version source: https://download.docker.com/linux/debian/dists/bookworm/stable/binary-amd64/Packages
ARG DOCKER_CLI_VERSION="5:29.10.1-1~debian.12~bookworm"
# Version source: https://download.docker.com/linux/debian/dists/bookworm/stable/binary-amd64/Packages
ARG CONTAINERD_VERSION="2.4.2-4~debian.12~bookworm"
# Version source: https://download.docker.com/linux/debian/dists/bookworm/stable/binary-amd64/Packages
ARG DOCKER_BUILDX_VERSION="0.39.1-1~debian.12~bookworm"
# Version source: https://download.docker.com/linux/debian/dists/bookworm/stable/binary-amd64/Packages
ARG DOCKER_COMPOSE_VERSION="5.8.1-1~debian.12~bookworm"
RUN if [ -e /usr/sbin/policy-rc.d ]; then cp /usr/sbin/policy-rc.d /tmp/policy-rc.d; fi \
  && printf '#!/bin/sh\nexit 101\n' >/usr/sbin/policy-rc.d \
  && chmod 0755 /usr/sbin/policy-rc.d \
  && apt-get update \
  && apt-get install --yes ca-certificates curl gnupg \
  && install --mode=0755 --directory /etc/apt/keyrings \
  && curl --fail --silent --show-error --location \
    https://download.docker.com/linux/debian/gpg \
    --output /etc/apt/keyrings/docker.asc \
  && chmod a+r /etc/apt/keyrings/docker.asc \
  && printf '%s\n' \
    'Types: deb' \
    'URIs: https://download.docker.com/linux/debian' \
    'Suites: bookworm' \
    'Components: stable' \
    'Architectures: amd64 arm64' \
    'Signed-By: /etc/apt/keyrings/docker.asc' \
    >/etc/apt/sources.list.d/docker.sources \
  && apt-get update \
  && apt-get install --no-install-recommends --yes \
  bash-completion \
  bubblewrap \
  ca-certificates \
  curl \
  unzip \
  zip \
  git \
  git-lfs \
  gnupg \
  python3 \
  python3-pip \
  python3-venv \
  python3-dev \
  python3-setuptools \
  python3-wheel \
  pipx \
  make \
  cmake \
  ninja-build \
  pkg-config \
  ripgrep \
  g++ \
  build-essential \
  xz-utils \
  gosu \
  rsync \
  procps \
  vim \
  nano \
  less \
  net-tools \
  jq \
  pwgen \
  wget \
  iputils-ping \
  iproute2 \
  tmux \
  screen \
  ncurses-term \
  netcat-openbsd \
  traceroute \
  mtr \
  fzf \
  minisign \
  file \
  lsof \
  strace \
  gdb \
  psmisc \
  bind9-dnsutils \
  whois \
  tree \
  ncdu \
  bat \
  fd-find \
  htop \
  btop \
  sysstat \
  sqlite3 \
  runit \
  postgresql \
  postgresql-client \
  mariadb-server \
  mariadb-client \
  redis-server \
  redis-tools \
  openssl \
  openssh-client \
  sshpass \
  zstd \
  man-db \
  manpages \
  bsdmainutils \
  tcpdump \
  socat \
  xxd \
  pv \
  p7zip-full \
  parallel \
  containerd.io="${CONTAINERD_VERSION}" \
  docker-buildx-plugin="${DOCKER_BUILDX_VERSION}" \
  docker-ce="${DOCKER_ENGINE_VERSION}" \
  docker-ce-cli="${DOCKER_CLI_VERSION}" \
  docker-compose-plugin="${DOCKER_COMPOSE_VERSION}" \
  alsa-utils \
  libasound2-plugins \
  pulseaudio-utils \
  mpg123 \
  ffmpeg \
  sox \
  imagemagick \
  exiftool \
  poppler-utils \
  rclone \
  shellcheck \
  shfmt \
  xauth \
  xvfb \
  fonts-liberation \
  fonts-dejavu-core \
  fonts-noto-color-emoji \
  && if [ "$(dpkg --print-architecture)" = "amd64" ]; then apt-get install --yes ltrace; fi \
  && if [ -e /tmp/policy-rc.d ]; then \
    mv /tmp/policy-rc.d /usr/sbin/policy-rc.d; \
  else \
    rm --force /usr/sbin/policy-rc.d; \
  fi \
  && rm --recursive --force \
    /etc/postgresql/* \
    /var/lib/postgresql/* \
    /var/lib/mysql/* \
    /var/log/mysql/* \
  && ln --symbolic /usr/bin/fdfind /usr/local/bin/fd \
  && ln --symbolic /usr/bin/batcat /usr/local/bin/bat \
  && rm --recursive --force /var/lib/apt/lists/*

# Install complete upstream distributions for tools where Debian Bookworm is
# substantially behind. The shared installer verifies GitHub's published
# digest for the exact architecture-specific release asset.
# Version source: https://api.github.com/repos/neovim/neovim/releases/latest
ARG NEOVIM_VERSION="0.12.7"
# Version source: https://api.github.com/repos/jgm/pandoc/releases/latest
ARG PANDOC_VERSION="3.14"
# Version source: https://api.github.com/repos/tstack/lnav/releases/latest
ARG LNAV_VERSION="0.14.1"
# Version source: https://api.github.com/repos/duckdb/duckdb/releases/latest
ARG DUCKDB_VERSION="2.0.1"
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=secret,id=github_token,required=false \
  --mount=type=cache,target=/downloads,sharing=locked \
  nvim_archive="$("/installers/verified-github-asset" neovim/neovim "v${NEOVIM_VERSION}" \
    nvim-linux-x86_64.tar.gz nvim-linux-arm64.tar.gz)" \
  && mkdir --parents "/opt/neovim/${NEOVIM_VERSION}" \
  && tar --extract --gzip --strip-components=1 \
    --directory="/opt/neovim/${NEOVIM_VERSION}" --file="${nvim_archive}" \
  && ln --symbolic "/opt/neovim/${NEOVIM_VERSION}/bin/nvim" /usr/local/bin/nvim \
  && pandoc_archive="$("/installers/verified-github-asset" jgm/pandoc "${PANDOC_VERSION}" \
    "pandoc-${PANDOC_VERSION}-linux-amd64.tar.gz" \
    "pandoc-${PANDOC_VERSION}-linux-arm64.tar.gz")" \
  && mkdir --parents "/opt/pandoc/${PANDOC_VERSION}" \
  && tar --extract --gzip --strip-components=1 \
    --directory="/opt/pandoc/${PANDOC_VERSION}" --file="${pandoc_archive}" \
  && for tool in "/opt/pandoc/${PANDOC_VERSION}/bin/"*; do \
    ln --symbolic "${tool}" "/usr/local/bin/$(basename "${tool}")"; \
  done \
  && lnav_archive="$("/installers/verified-github-asset" tstack/lnav "v${LNAV_VERSION}" \
    "lnav-${LNAV_VERSION}-linux-musl-x86_64.zip" \
    "lnav-${LNAV_VERSION}-linux-musl-arm64.zip")" \
  && unzip -q "${lnav_archive}" -d /tmp/lnav \
  && install --mode=0755 "/tmp/lnav/lnav-${LNAV_VERSION}/lnav" /usr/local/bin/lnav \
  && duckdb_archive="$("/installers/verified-github-asset" duckdb/duckdb "v${DUCKDB_VERSION}" \
    duckdb-cli-linux-amd64.tar.gz duckdb-cli-linux-arm64.tar.gz)" \
  && mkdir --parents /tmp/duckdb \
  && tar --extract --gzip --directory=/tmp/duckdb --file="${duckdb_archive}" \
  && install --mode=0755 /tmp/duckdb/duckdb /usr/local/bin/duckdb \
  && rm --recursive --force /tmp/lnav /tmp/duckdb

# Installer downloads use a shared BuildKit cache.

# Install GitHub CLI.
# Version source: https://github.com/cli/cli/releases/latest
ARG GITHUB_VERSION="2.106.0"
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,target=/downloads,sharing=locked \
  /installers/github "${GITHUB_VERSION}"

# Install the official Stripe CLI behind the Clor-aware wrapper copied below.
# Version source: https://github.com/stripe/stripe-cli/releases/latest
ARG STRIPE_VERSION="1.55.17"
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=secret,id=github_token,required=false \
  --mount=type=cache,target=/downloads,sharing=locked \
  /installers/stripe "${STRIPE_VERSION}"

# Version source: https://github.com/tailscale/tailscale/releases/latest
ARG TAILSCALE_VERSION="1.104.7"
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,target=/downloads,sharing=locked \
  /installers/tailscale "${TAILSCALE_VERSION}"

# Install Node.js
# Version source: https://nodejs.org/dist/index.json (latest entry with an LTS name)
ARG NODE_VERSION="26.14.0"
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,target=/downloads,sharing=locked \
  /installers/node "${NODE_VERSION}"

# Install additional JavaScript runtimes and tooling system-wide.
# Version source: https://api.github.com/repos/oven-sh/bun/releases/latest
ARG BUN_VERSION="1.4.5"
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,target=/downloads,sharing=locked \
  /installers/bun "${BUN_VERSION}"

# Version source: https://api.github.com/repos/denoland/deno/releases/latest
ARG DENO_VERSION="2.9.8"
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,target=/downloads,sharing=locked \
  /installers/deno "${DENO_VERSION}"

# Tailwind CSS standalone CLI.
ARG TAILWINDCSS_VERSION="4.3.5"
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,target=/downloads,sharing=locked \
  /installers/tailwindcss "${TAILWINDCSS_VERSION}"

# Install Go system-wide.
# Version source: https://go.dev/VERSION?m=text
ARG GO_VERSION="1.27.5"
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,target=/downloads,sharing=locked \
  /installers/go "${GO_VERSION}"

# Install golangci-lint system-wide.
# Version source: https://github.com/golangci/golangci-lint/releases/latest
ARG GOLANGCI_LINT_VERSION="2.15.0"
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,target=/downloads,sharing=locked \
  /installers/golangci-lint "${GOLANGCI_LINT_VERSION}"

# Install uv system-wide.
# Version source: https://github.com/astral-sh/uv/releases/latest
ARG UV_VERSION="0.13.11"
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,target=/downloads,sharing=locked \
  /installers/uv "${UV_VERSION}"

# Install terminal tools.
# Version source: https://github.com/jesseduffield/lazygit/releases/latest
ARG LAZYGIT_VERSION="0.66.3"
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,target=/downloads,sharing=locked \
  /installers/lazygit "${LAZYGIT_VERSION}"

# Version source: https://github.com/charmbracelet/glow/releases/latest
ARG GLOW_VERSION="3.1.0"
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,target=/downloads,sharing=locked \
  /installers/glow "${GLOW_VERSION}"

# Install pinned terminal navigation, editing, automation, networking, quality,
# data, and content tools. cargo-binstall obtains the projects' upstream
# prebuilt releases and verifies their checksums; --no-confirm keeps image
# builds noninteractive and exact package versions prevent silent drift.
# Version source: https://api.github.com/repos/cargo-bins/cargo-binstall/releases/latest
ARG CARGO_BINSTALL_VERSION="1.29.0"
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,target=/downloads,sharing=locked \
  /installers/cargo-binstall "${CARGO_BINSTALL_VERSION}"

# Version source: https://api.github.com/repos/sxyazi/yazi/releases/latest
ARG YAZI_VERSION="26.9.1"
# Version source: https://crates.io/api/v1/crates/git-delta
ARG DELTA_VERSION="0.23.0"
# Version source: https://crates.io/api/v1/crates/difftastic
ARG DIFFTASTIC_VERSION="0.72.0"
# Version source: https://crates.io/api/v1/crates/eza
ARG EZA_VERSION="0.23.5"
# Version source: https://crates.io/api/v1/crates/zoxide
ARG ZOXIDE_VERSION="0.10.0"
# Version source: https://crates.io/api/v1/crates/just
ARG JUST_VERSION="1.59.0"
# Version source: https://crates.io/api/v1/crates/watchexec-cli
ARG WATCHEXEC_VERSION="2.8.0"
# Version source: https://crates.io/api/v1/crates/mise
ARG MISE_VERSION="2026.12.0"
# Version source: https://crates.io/api/v1/crates/ast-grep
ARG AST_GREP_VERSION="0.51.3"
# Version source: https://crates.io/api/v1/crates/xh
ARG XH_VERSION="0.26.3"
# Version source: https://api.github.com/repos/Orange-OpenSource/hurl/releases/latest
ARG HURL_VERSION="8.1.0"
# Version source: https://api.github.com/repos/hatoo/oha/releases/latest
ARG OHA_VERSION="1.17.0"
# Version source: https://github.com/vi/websocat/releases/latest
ARG WEBSOCAT_VERSION="1.14.2"
# Version source: https://crates.io/api/v1/crates/typos-cli
ARG TYPOS_VERSION="1.53.0"
# Version source: https://crates.io/api/v1/crates/lychee
ARG LYCHEE_VERSION="0.24.2"
# Version source: https://crates.io/api/v1/crates/typst-cli
ARG TYPST_VERSION="0.15.1"
# Version source: https://crates.io/api/v1/crates/presenterm
ARG PRESENTERM_VERSION="0.16.1"
RUN cargo-binstall --no-confirm --force \
  "git-delta@${DELTA_VERSION}" \
  "difftastic@${DIFFTASTIC_VERSION}" \
  "eza@${EZA_VERSION}" \
  "zoxide@${ZOXIDE_VERSION}" \
  "just@${JUST_VERSION}" \
  "watchexec-cli@${WATCHEXEC_VERSION}" \
  "mise@${MISE_VERSION}" \
  "ast-grep@${AST_GREP_VERSION}" \
  "xh@${XH_VERSION}" \
  "typos-cli@${TYPOS_VERSION}" \
  "lychee@${LYCHEE_VERSION}" \
  "typst-cli@${TYPST_VERSION}" \
  "presenterm@${PRESENTERM_VERSION}" \
  && if ! command -v ast-grep >/dev/null 2>&1; then \
    ln --symbolic "$(command -v sg)" /usr/local/bin/ast-grep; \
  fi

# Install Yazi's pinned architecture-specific upstream archive directly into
# the system path. This keeps both public commands in the production
# filesystem independently of cargo-binstall's package metadata and bin path.
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=secret,id=github_token,required=false \
  --mount=type=cache,target=/downloads,sharing=locked \
  YAZI_ARCHIVE="$("/installers/verified-github-asset" sxyazi/yazi "v${YAZI_VERSION}" \
    yazi-x86_64-unknown-linux-musl.zip \
    yazi-aarch64-unknown-linux-musl.zip)" \
  && mkdir --parents /tmp/yazi \
  && unzip -q "${YAZI_ARCHIVE}" -d /tmp/yazi \
  && YAZI_DIRECTORY="$(find /tmp/yazi \
    -mindepth 1 -maxdepth 1 -type d -name 'yazi-*' -print -quit)" \
  && test -n "${YAZI_DIRECTORY}" \
  && install --mode=0755 \
    "${YAZI_DIRECTORY}/yazi" \
    "${YAZI_DIRECTORY}/ya" \
    /usr/local/bin/ \
  && rm --recursive --force /tmp/yazi

# Install the upstream artifacts for tools whose cargo-binstall metadata
# does not find a release binary on every supported architecture.
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=secret,id=github_token,required=false \
  --mount=type=cache,target=/downloads,sharing=locked \
  hurl_archive="$("/installers/verified-github-asset" Orange-OpenSource/hurl "${HURL_VERSION}" \
    "hurl-${HURL_VERSION}-x86_64-unknown-linux-gnu.tar.gz" \
    "hurl-${HURL_VERSION}-aarch64-unknown-linux-gnu.tar.gz")" \
  && mkdir --parents /tmp/hurl \
  && tar --extract --gzip --strip-components=1 \
    --directory=/tmp/hurl --file="${hurl_archive}" \
  && install --mode=0755 /tmp/hurl/bin/hurl /tmp/hurl/bin/hurlfmt /usr/local/bin/ \
  && oha_binary="$("/installers/verified-github-asset" hatoo/oha "v${OHA_VERSION}" \
    oha-linux-amd64 oha-linux-arm64)" \
  && install --mode=0755 "${oha_binary}" /usr/local/bin/oha \
  && websocat_binary="$("/installers/verified-github-asset" vi/websocat "v${WEBSOCAT_VERSION}" \
    websocat.x86_64-unknown-linux-musl websocat.aarch64-unknown-linux-musl)" \
  && install --mode=0755 "${websocat_binary}" /usr/local/bin/websocat \
  && rm --recursive --force /tmp/hurl

# Install the browser-based VS Code server.
# Version source: https://github.com/coder/code-server/releases/latest
ARG VSCODE_VERSION="4.146.0"
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,target=/downloads,sharing=locked \
  /installers/vscode "${VSCODE_VERSION}" \
  && mermaid="/usr/local/lib/code-server/${VSCODE_VERSION}/lib/vscode/extensions/mermaid-markdown-features" \
  && if [ -d "${mermaid}" ]; then \
    hardlink --ignore-time --respect-name --respect-xattrs --minimum-size 1K "${mermaid}"; \
  fi

# Open the Source Control view after the workbench starts.
COPY images/base/vscode/review-mode \
  /usr/local/lib/code-server/${VSCODE_VERSION}/lib/vscode/extensions/clor-review-mode

# Create the space user.
RUN groupadd \
    --gid 1000 \
    user \
  && getent group docker >/dev/null \
  && useradd \
    --uid 1000 \
    --gid user \
    --groups docker,shadow,audio \
    --home-dir /home/user \
    --create-home \
    --shell /bin/bash \
    user

COPY --chmod=0644 images/base/profile.d/space-tools.sh \
  /etc/profile.d/clor-space-tools.sh

USER user
ENV HOME="/home/user"
WORKDIR /home/user
ENV PATH="/home/user/.local/bin:/home/user/go/bin:/home/user/.npm-global/bin:${PATH}"
ENV PLAYWRIGHT_BROWSERS_PATH="/home/user/.cache/ms-playwright"

# Seed the browser editor with a review-oriented global layout.
COPY --chown=user:user images/base/vscode/settings.json \
  /home/user/.local/share/code-server/User/settings.json

# Skip Lazygit's introductory prompts in newly created spaces.
COPY --chown=user:user images/base/lazygit/config.yml \
  /home/user/.config/lazygit/config.yml

# Seed terminal process monitors with unobtrusive defaults.
COPY --chown=user:user images/base/btop/btop.conf \
  /home/user/.config/btop/btop.conf
COPY --chown=user:user images/base/htop/htoprc \
  /home/user/.config/htop/htoprc

# Version source: https://open-vsx.org/api/GitHub/vscode-pull-request-github/latest
ARG GITHUB_PULL_REQUESTS_VERSION="0.174.0"
# Version source: https://open-vsx.org/api/GitHub/vscode-github-actions/latest
ARG GITHUB_ACTIONS_VERSION="0.32.3"
# Version source: https://open-vsx.org/api/GitHub/github-vscode-theme/latest
ARG GITHUB_THEME_VERSION="6.3.5"
# Version source: https://open-vsx.org/api/ms-python/python/latest
ARG PYTHON_EXTENSION_VERSION="2026.10.0"
# Version source: https://open-vsx.org/api/ms-python/debugpy/latest
ARG DEBUGPY_VERSION="2026.6.0"
# Version source: https://open-vsx.org/api/ms-python/vscode-python-envs/latest
ARG PYTHON_ENVIRONMENTS_VERSION="1.44.0"
# Version source: https://open-vsx.org/api/golang/go/latest
ARG GO_EXTENSION_VERSION="0.58.0"
# Version source: https://open-vsx.org/extension/redhat/vscode-yaml
ARG YAML_EXTENSION_VERSION="2.0.0"
RUN code-server --config /dev/null --force \
  --install-extension "github.vscode-pull-request-github@${GITHUB_PULL_REQUESTS_VERSION}" \
  --install-extension "github.vscode-github-actions@${GITHUB_ACTIONS_VERSION}" \
  --install-extension "github.github-vscode-theme@${GITHUB_THEME_VERSION}" \
  --install-extension "ms-python.python@${PYTHON_EXTENSION_VERSION}" \
  --install-extension "ms-python.debugpy@${DEBUGPY_VERSION}" \
  --install-extension "ms-python.vscode-python-envs@${PYTHON_ENVIRONMENTS_VERSION}" \
  --install-extension "golang.go@${GO_EXTENSION_VERSION}" \
  --install-extension "redhat.vscode-yaml@${YAML_EXTENSION_VERSION}" \
  && rm --recursive --force /home/user/.local/share/code-server/CachedExtensionVSIXs

# Configure per-user npm globals.
RUN mkdir --parents /home/user/.npm-global \
  && npm config set prefix /home/user/.npm-global

# Install Redocly CLI. npm keeps a second copy of every package it installs in
# ~/.npm; clear it in the same layer so the tarballs never reach the image.
# Version source: https://registry.npmjs.org/@redocly/cli/latest
ARG REDOCLY_VERSION="2.86.0"
RUN npm install --global "@redocly/cli@${REDOCLY_VERSION}" \
  && npm cache clean --force

# Posting is isolated from project Python environments while its shim stays on
# the ordinary space PATH.
# Version source: https://pypi.org/pypi/posting/json
ARG POSTING_VERSION="2.11.1"
RUN uv tool install --no-cache "posting==${POSTING_VERSION}"

# Node.js 25 and newer no longer bundle Corepack. Install its shims alongside
# the other user-scoped npm tools so projects can still select their own versions.
# Version source: https://registry.npmjs.org/corepack/latest
ARG COREPACK_VERSION="0.36.0"
# Version source: https://registry.npmjs.org/pnpm/latest
ARG PNPM_VERSION="12.25.1"
# Version source: https://registry.npmjs.org/@yarnpkg/cli-dist/latest
ARG YARN_VERSION="4.19.0"
RUN npm install --global "corepack@${COREPACK_VERSION}" \
  && corepack install --global "pnpm@${PNPM_VERSION}" "yarn@${YARN_VERSION}" \
  && npm cache clean --force

# Install TypeScript developer tooling.
# Version source: https://registry.npmjs.org/typescript/latest
ARG TYPESCRIPT_VERSION="7.0.2"
# Version source: https://registry.npmjs.org/tsx/latest
ARG TSX_VERSION="4.23.15"
# Version source: https://registry.npmjs.org/eslint/latest
ARG ESLINT_VERSION="10.16.0"
# Version source: https://registry.npmjs.org/prettier/latest
ARG PRETTIER_VERSION="3.10.1"
RUN npm install --global \
  "typescript@${TYPESCRIPT_VERSION}" \
  "tsx@${TSX_VERSION}" \
  "eslint@${ESLINT_VERSION}" \
  "prettier@${PRETTIER_VERSION}" \
  && npm cache clean --force

# Install Playwright and its browsers.
# Version source: https://registry.npmjs.org/@playwright/test/latest
ARG PLAYWRIGHT_VERSION="1.65.2"
RUN npm install --global "@playwright/test@${PLAYWRIGHT_VERSION}" \
  && npm cache clean --force

USER root
# Docker does not recalculate HOME or PATH when USER changes.
ENV HOME="/root"
ENV PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
ENV PLAYWRIGHT_BROWSERS_PATH="/root/.cache/ms-playwright"
RUN /home/user/.npm-global/bin/playwright install-deps chromium firefox \
  && rm --recursive --force /var/lib/apt/lists/*

USER user
# Restore the per-user environment before installing browser payloads.
ENV HOME="/home/user"
ENV PATH="/home/user/.local/bin:/home/user/go/bin:/home/user/.npm-global/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
ENV PLAYWRIGHT_BROWSERS_PATH="/home/user/.cache/ms-playwright"
# WebKit is not installed: it is the only browser nothing in a space reaches
# for by default, and it costs more than the other two combined. A space that
# needs it runs `playwright install webkit`.
RUN playwright install chromium firefox

ENV DISABLE_AUTOUPDATER="1"
COPY --chmod=0755 images/base/chromium /usr/local/bin/chromium
ENV CHROME_PATH="/usr/local/bin/chromium"

USER root
# The production entrypoint starts privileged, with no user-writable paths.
ENV HOME="/root"
ENV PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
ENV PLAYWRIGHT_BROWSERS_PATH="/root/.cache/ms-playwright"
# Install the Go language server, debugger, and pinned Go-native developer
# tools. GOBIN puts every binary straight into its final location, so nothing
# is left behind in a GOPATH bin directory to be copied or shadow a wrapper:
# the space PATH puts /home/user/go/bin ahead of /usr/local/bin, and a stray
# gh-dash there starts with no GH_TOKEN because it never reaches the wrapper.
# The module and build caches are BuildKit cache mounts rather than image
# content; go install writes roughly two gigabytes into them, and none of it
# is needed to run the binaries. Mount the whole of GOPATH/pkg, not just
# pkg/mod: the checksum database Go maintains lands beside it in pkg/sumdb.
# Version source: https://proxy.golang.org/golang.org/x/tools/gopls/@latest
ARG GOPLS_VERSION="0.24.0"
# Version source: https://github.com/go-delve/delve/releases/latest
ARG DELVE_VERSION="1.27.2"
# Version source: https://api.github.com/repos/dlvhdr/gh-dash/releases/latest
ARG GH_DASH_VERSION="4.27.0"
# Version source: https://api.github.com/repos/mikefarah/yq/releases/latest
ARG YQ_VERSION="4.54.3"
# Version source: https://api.github.com/repos/fullstorydev/grpcurl/releases/latest
ARG GRPCURL_VERSION="1.9.4"
# Version source: https://api.github.com/repos/fullstorydev/grpcui/releases/latest
ARG GRPCUI_VERSION="1.5.4"
# Version source: https://api.github.com/repos/rhysd/actionlint/releases/latest
ARG ACTIONLINT_VERSION="1.7.12"
# Version source: https://api.github.com/repos/gitleaks/gitleaks/releases/latest
ARG GITLEAKS_VERSION="8.30.1"
# Version source: https://api.github.com/repos/google/osv-scanner/releases/latest
ARG OSV_SCANNER_VERSION="2.7.1"
# Version source: https://github.com/vale-cli/vale/releases/latest
ARG VALE_VERSION="3.29.0"
# Version source: https://api.github.com/repos/direnv/direnv/releases/latest
ARG DIRENV_VERSION="2.38.2"
RUN --mount=type=cache,target=/root/.cache/go-build,sharing=locked \
  --mount=type=cache,target=/root/go/pkg,sharing=locked \
  export GOFLAGS="-ldflags=-w" \
  && mkdir --parents /usr/local/lib/clor \
  && GOBIN=/usr/local/lib/clor go install "github.com/dlvhdr/gh-dash/v4@v${GH_DASH_VERSION}" \
  && export GOBIN=/usr/local/bin \
  && go install "golang.org/x/tools/gopls@v${GOPLS_VERSION}" \
  && go install "github.com/go-delve/delve/cmd/dlv@v${DELVE_VERSION}" \
  && go install "github.com/mikefarah/yq/v4@v${YQ_VERSION}" \
  && go install "github.com/fullstorydev/grpcurl/cmd/grpcurl@v${GRPCURL_VERSION}" \
  && go install "github.com/fullstorydev/grpcui/cmd/grpcui@v${GRPCUI_VERSION}" \
  && go install "github.com/rhysd/actionlint/cmd/actionlint@v${ACTIONLINT_VERSION}" \
  && go install "github.com/zricethezav/gitleaks/v8@v${GITLEAKS_VERSION}" \
  && go install "github.com/google/osv-scanner/v2/cmd/osv-scanner@v${OSV_SCANNER_VERSION}" \
  && go install "github.com/vale-cli/vale/v3/cmd/vale@v${VALE_VERSION}" \
  && go install "github.com/direnv/direnv/v2@v${DIRENV_VERSION}" \
  && test ! -e /home/user/go/bin
# Resolve Playwright's Chromium once, at build time, so the wrapper on PATH
# does not have to guess at the browser revision in its directory name. The
# directory below that is architecture specific -- chrome-linux64 on amd64,
# chrome-linux on arm64 -- so match the binary by name and keep the parent a
# wildcard. chromium_headless_shell-* is excluded twice over: its directory
# does not start with "chromium-" and its binary is not named chrome. The find
# fails the build if a Playwright bump ever changes that layout again.
RUN chromium_binary="$(find /home/user/.cache/ms-playwright \
    -mindepth 3 -maxdepth 3 -type f -executable \
    -name chrome -path '*/chromium-*/*' -print -quit)" \
  && test -n "${chromium_binary}" \
  && ln --symbolic "${chromium_binary}" /usr/local/lib/clor/chromium \
  && test -x /usr/local/lib/clor/chromium
# Adapt only this exact code-server release's built-in GitHub provider. The
# original provider remains responsible for normal and GitHub Enterprise auth.
RUN test "${VSCODE_VERSION}" = "4.146.0" \
  && printf '%s  %s\n' \
    47451cffb85f58121e8a6e741b6a48bb1f3815350f9f8f1778438c2fe0641c41 \
    "/usr/local/lib/code-server/${VSCODE_VERSION}/lib/vscode/extensions/github-authentication/dist/extension.js" \
    84943ed50c5ceae42926e3d31262b721774d0d0d29a498003ace6da5adf13304 \
    "/usr/local/lib/code-server/${VSCODE_VERSION}/lib/vscode/extensions/github-authentication/package.json" \
  | sha256sum --check --strict
COPY --chmod=0644 images/base/vscode/github-authentication/*.js \
  /usr/local/lib/code-server/${VSCODE_VERSION}/lib/vscode/extensions/github-authentication/
RUN github_auth_package="/usr/local/lib/code-server/${VSCODE_VERSION}/lib/vscode/extensions/github-authentication/package.json" \
  && test "$(grep --fixed-strings --count \
    '"main":"./dist/extension.js"' "${github_auth_package}")" = 1 \
  && sed --in-place \
    's#"main":"./dist/extension.js"#"main":"./clor-adapter.js"#' \
    "${github_auth_package}" \
  && test "$(jq --raw-output .main "${github_auth_package}")" = \
    "./clor-adapter.js"
# Code only hands a session to an extension that the user has consented to, or
# that product.json pre-trusts. Spaces authenticate through Clor with no user
# to click Allow, so the GitHub extensions we ship are pre-trusted too:
# without this the Actions view sits at "Sign in to GitHub" even though the
# provider above is holding a valid session. Git, Pull Requests, and Copilot
# are already on the stock list.
RUN product_json="/usr/local/lib/code-server/${VSCODE_VERSION}/lib/vscode/product.json" \
  && test "$(jq --raw-output '.trustedExtensionAuthAccess | type' \
    "${product_json}")" = "array" \
  && jq '.trustedExtensionAuthAccess |= (if index("github.vscode-github-actions") then . else . + ["github.vscode-github-actions"] end)' \
    "${product_json}" >/tmp/product.json \
  && mv /tmp/product.json "${product_json}" \
  && chmod 0644 "${product_json}" \
  && test "$(jq --raw-output '.trustedExtensionAuthAccess | index("github.vscode-github-actions") != null' \
    "${product_json}")" = "true"
COPY --chmod=0755 images/base/gh /usr/local/bin/gh
COPY --chmod=0755 images/base/gh-dash /usr/local/bin/gh-dash
COPY --chmod=0755 images/base/stripe /usr/local/bin/stripe
COPY --chmod=0755 images/base/clor-node-app /usr/local/bin/clor-node-app
COPY --chmod=0755 images/base/clor-api-workbench /usr/local/bin/clor-api-workbench
COPY --chmod=0755 images/base/remotion-space /usr/local/bin/remotion-space
COPY --chmod=0755 images/base/start /usr/local/lib/clor/start
COPY --chmod=0755 images/base/user-services /usr/local/lib/clor/user-services
COPY --chmod=0644 images/base/services/code-server.toml /etc/clor/services/code-server.toml
COPY --chmod=0644 images/base/services/user-services.toml /etc/clor/services/user-services.toml
COPY --chown=user:user images/base/runit /home/user/.config/runit
COPY --chown=user:user images/base/databases/postgresql /home/user/.config/postgresql
COPY --chown=user:user images/base/databases/mysql /home/user/.config/mysql
COPY --chown=user:user images/base/databases/redis /home/user/.config/redis
RUN mkdir --parents \
  /etc/clor/services \
  /run/clor \
  /var/lib/clor \
  /var/log/clor \
  /var/lib/tailscale \
  /var/run/tailscale \
  && install --mode=0711 --directory /var/lib/docker

# Bookworm's tmux predates the csi-u format required for Codex to distinguish
# modified keys safely. Keep the apt package for its runtime dependencies and
# replace only the binary with the pinned upstream build. Install the matching
# agent-friendly config system-wide for both root and the space user.
COPY --from=tmux-builder /out/tmux /usr/local/bin/tmux
COPY --chmod=0644 images/base/tmux/tmux.conf /etc/tmux.conf

# Install PHP's CLI and extension development files. The CGI, phpdbg and
# embedded binaries each contain another copy of the PHP runtime.
COPY --from=php-builder /usr/local/bin/php /usr/local/bin/phpize /usr/local/bin/php-config /usr/local/bin/phar* /usr/local/bin/
COPY --from=php-builder /usr/local/include/php/ /usr/local/include/php/
COPY --from=php-builder /usr/local/lib/php/ /usr/local/lib/php/
COPY --from=php-builder /usr/local/etc/php/ /usr/local/etc/php/
COPY --from=php-builder /usr/local/php/man/ /usr/local/share/man/
COPY --from=ruby-builder /usr/local/bin/ /usr/local/bin/
COPY --from=ruby-builder /usr/local/lib/ /usr/local/lib/
COPY --from=ruby-builder /usr/local/include/ /usr/local/include/
COPY --from=ruby-builder /usr/local/share/man/ /usr/local/share/man/
COPY --from=ruby-builder /usr/local/etc/gemrc /usr/local/etc/gemrc

RUN apt-get update && apt-get install --no-install-recommends --yes \
  autoconf \
  libargon2-1 \
  libcurl4 \
  libffi8 \
  libgmp10 \
  libonig5 \
  libreadline8 \
  libsodium23 \
  libsqlite3-0 \
  libssl3 \
  libxml2 \
  libyaml-dev \
  re2c \
  zlib1g \
  && rm --recursive --force /var/lib/apt/lists/*

# Version source: https://api.github.com/repos/phpactor/phpactor/releases/latest
ARG PHPACTOR_VERSION="2026.11.22.0"
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,target=/downloads,sharing=locked \
  --mount=type=secret,id=github_token,required=false \
  archive="$(/installers/verified-github-asset phpactor/phpactor "${PHPACTOR_VERSION}" phpactor.phar phpactor.phar)" \
  && install --mode=0755 "${archive}" /usr/local/bin/phpactor

# Install Rust system-wide. Keep Cargo's per-user cache in its default home
# and direct the space user's cargo-installed binaries to the existing PATH.
# Version source: https://static.rust-lang.org/dist/channel-rust-stable.toml
ARG RUST_VERSION="1.100.1"
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,target=/downloads,sharing=locked \
  /installers/rust "${RUST_VERSION}" \
  && gosu user bash -c 'mkdir --parents /home/user/.cargo \
    && printf "%s\n" "[install]" "root = \"/home/user/.local\"" >/home/user/.cargo/config.toml'

# Keep frequently updated agent CLIs in the final filesystem layers so rebuilds
# reuse every expensive language-tooling and browser layer above.
# Version source: https://github.com/openai/codex/releases/latest
ARG CODEX_VERSION="0.180.0"
# Version source: https://downloads.claude.ai/claude-code-releases/latest
ARG CLAUDE_VERSION="2.1.358"
# Refuse to initialize over an existing Codex home: the cleanup below is safe
# only because every entry was created by this installation and initialization.
# A one-shot app server does not need Codex's command aliases, so treat HOME as
# its temp root and avoid creating a persistent tmp/arg0 tree.
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,id=base-user-downloads,target=/downloads,sharing=locked,uid=1000,gid=1000 \
  --mount=type=secret,id=github_token,required=false,uid=1000,gid=1000 \
  test ! -e /home/user/.codex \
  && gosu user env HOME=/home/user /installers/codex "${CODEX_VERSION}" \
  && gosu user env \
    --unset=OPENAI_API_KEY \
    --unset=CODEX_API_KEY \
    HOME=/home/user \
    CODEX_HOME=/home/user/.codex \
    TMPDIR=/home/user \
    /home/user/.local/bin/codex app-server </dev/null >/dev/null \
  && test ! -e /home/user/.codex/auth.json \
  && find /home/user/.codex \
    -mindepth 1 \
    -maxdepth 1 \
    \( \
      -name installation_id \
      -o -name .tmp \
      -o -name '*.sqlite*' \
    \) \
    -exec rm --recursive --force -- {} + \
  && test -d /home/user/.codex/packages \
  && test -d /home/user/.codex/skills/.system \
  && find /home/user/.codex/skills \
    -mindepth 1 \
    -maxdepth 1 \
    ! -name .system \
    -exec rm --recursive --force -- {} + \
  && test -z "$(find /home/user/.codex \
    -mindepth 1 \
    -maxdepth 1 \
    ! -name packages \
    ! -name skills \
    -print -quit)" \
  && test -f /home/user/.codex/skills/.system/.codex-system-skills.marker \
  && test -z "$(find /home/user/.codex/skills/.system \
    \( ! -user user -o ! -group user \) \
    -print -quit)" \
  && test -z "$(gosu user find /home/user/.codex/skills/.system \
    ! -writable \
    -print -quit)" \
  && gosu user env HOME=/home/user /installers/claude "${CLAUDE_VERSION}"

# Install the Claude Code plugins every space gets by default, so no space pays
# a first-run download for them. The list is the file being copied; the
# installer resolves each marketplace and asserts the plugin ends up enabled.
# This layer follows the Claude CLI it configures and precedes the Clor layer,
# whose nonce would otherwise re-push these payloads on every build.
COPY --chmod=0644 images/base/claude-plugins /usr/local/lib/clor/claude-plugins
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  gosu user env \
    HOME=/home/user \
    PATH="/home/user/.local/bin:/usr/local/bin:/usr/bin:/bin" \
    /installers/claude-plugins /usr/local/lib/clor/claude-plugins

# Antigravity has its own layer, so a bump leaves the agent layers above it alone.
# Version source: https://github.com/google-antigravity/antigravity-cli/releases/latest
ARG ANTIGRAVITY_VERSION="1.6.4"
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,id=base-user-downloads,target=/downloads,sharing=locked,uid=1000,gid=1000 \
  --mount=type=secret,id=github_token,required=false,uid=1000,gid=1000 \
  gosu user env HOME=/home/user /installers/antigravity "${ANTIGRAVITY_VERSION}"

# Setup scripts and templates for Clor's environment presets, one directory per
# preset. They are small and change often, so they sit below every tool layer.
# The scripts keep the executable bit they are committed with.
COPY images/base/environments /usr/local/share/clor/environments

# The Clor CLI is the one unpinned install in the image, and the build
# entrypoints supply a unique nonce so it runs on every build. Keep it alone in
# the last layer: the nonce invalidates whatever layer it sits in, and every
# node then re-pulls that layer on every build even when nothing else changed.
# Bundling the pinned agents above with it would make that a 200 MB download
# per build instead of the CLI's own handful of megabytes.
ARG CLOR_BUILD_NONCE
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,id=base-user-downloads,target=/downloads,sharing=locked,uid=1000,gid=1000 \
  test -n "${CLOR_BUILD_NONCE}" \
  && curl --fail --silent --show-error --location \
    --output /downloads/clor-install.sh https://clor.com/install.sh \
  && gosu user env \
    HOME=/home/user \
    PATH="/home/user/.local/bin:/home/user/go/bin:/home/user/.npm-global/bin:${PATH}" \
    CLOR_AUTOUPDATE=false \
    bash /downloads/clor-install.sh \
  && test -z "$(find /home/user \
    \( ! -user user -o ! -group user \) \
    -print -quit)" \
  && gosu user test -w /home/user

ENV CLOR_SPACE_USER="user"
ENV CLOR_SPACE_HOME="/home/user"
ENV CLOR_SPACE_DIRECTORY="/space"
ENV XDG_RUNTIME_DIR="/run/user/1000"
ENV SVDIR="/home/user/.config/runit/services"
WORKDIR /root
ENTRYPOINT ["/usr/local/lib/clor/start"]

# Exercise the completed image without copying test assets into production.
FROM base AS test
ARG PHP_VERSION
ARG RUBY_VERSION
COPY --chmod=0755 images/base/tests /usr/local/lib/clor/tests
RUN --network=none test "$(go env GOVERSION)" = "go${GO_VERSION}" \
  && test "$(rustc --version | cut --delimiter=' ' --fields=2)" = "${RUST_VERSION}" \
  && cargo fmt --version \
  && cargo clippy --version \
  && test -f "$(rustc --print sysroot)/lib/rustlib/src/rust/library/core/src/lib.rs" \
  && test -x "$(rustc --print sysroot)/libexec/rust-analyzer-proc-macro-srv" \
  && test "$(php -r 'echo PHP_VERSION;')" = "${PHP_VERSION}" \
  && test "$(ruby -e 'print RUBY_VERSION')" = "${RUBY_VERSION}" \
  && gosu user env HOME=/home/user \
    PATH="/home/user/.local/bin:/home/user/go/bin:/home/user/.npm-global/bin:${PATH}" \
    timeout 120s python3 /usr/local/lib/clor/tests/language-servers.py
# Codex owns the contents and marker format beneath skills/.system. Assert the
# retained tree is usable without coupling the image to a fixed skill layout.
RUN test -d /home/user/.codex/packages \
  && test -d /home/user/.codex/skills \
  && test -z "$(find /home/user/.codex \
    -mindepth 1 \
    -maxdepth 1 \
    ! -name packages \
    ! -name skills \
    -print -quit)" \
  && test -z "$(find /home/user/.codex/skills \
    -mindepth 1 \
    -maxdepth 1 \
    ! -name .system \
    -print -quit)" \
  && test -f /home/user/.codex/skills/.system/.codex-system-skills.marker \
  && test -s /home/user/.codex/skills/.system/.codex-system-skills.marker \
  && test -z "$(find /home/user/.codex/skills/.system \
    \( ! -user user -o ! -group user \) \
    -print -quit)" \
  && test -z "$(gosu user find /home/user/.codex/skills/.system \
    ! -writable \
    -print -quit)" \
  && test ! -e /home/user/.codex/auth.json \
  && test -z "$(find /home/user/.codex \
    -mindepth 1 \
    -maxdepth 1 \
    \( \
      -name installation_id \
      -o -name .tmp \
      -o -name '*.sqlite*' \
    \) \
    -print -quit)" \
  && test "$(readlink --canonicalize /home/user/.local/bin/codex)" \
    = "$(readlink --canonicalize /home/user/.codex/packages/standalone/current/bin/codex)" \
  && test "$(gosu user env HOME=/home/user \
    /home/user/.local/bin/codex --version)" = "codex-cli ${CODEX_VERSION}" \
  && gosu user env HOME=/home/user \
    /home/user/.local/bin/claude --version \
    | grep --fixed-strings --quiet "${CLAUDE_VERSION}" \
  && test "$(gosu user env HOME=/home/user AGY_CLI_DISABLE_AUTO_UPDATE=true \
    /home/user/.local/bin/agy --version)" = "${ANTIGRAVITY_VERSION}"
# Bash has no long spelling for -c; login mode verifies /etc/profile behavior.
# The chain is silent, so a failure reports only an exit code. To find out
# which assertion failed, prefix it with `set -x &&` and rebuild the stage.
RUN test "${HOME}" = /root \
  && test "${PWD}" = /root \
  && test "${PATH}" = /usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
  && test "${PLAYWRIGHT_BROWSERS_PATH}" = /root/.cache/ms-playwright \
  && bash --login -c 'test "${HOME}" = /root \
      && test "${PATH}" = /usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
      && test "${PLAYWRIGHT_BROWSERS_PATH}" = /root/.cache/ms-playwright' \
  && command -v \
    bun \
    bunx \
    deno \
    go \
    golangci-lint \
    actionlint \
    ast-grep \
    bat \
    delta \
    difft \
    docker \
    docker-proxy \
    dockerd \
    duckdb \
    eza \
    fd \
    gh-dash \
    gitleaks \
    grpcui \
    grpcurl \
    hurl \
    just \
    lychee \
    mise \
    nvim \
    oha \
    osv-scanner \
    posting \
    psql \
    mariadb \
    mariadbd \
    redis-cli \
    redis-server \
    runsvdir \
    sv \
    pandoc \
    presenterm \
    remotion-space \
    shellcheck \
    shfmt \
    stripe \
    tailwindcss \
    tailscale \
    tailscaled \
    typst \
    typos \
    vale \
    watchexec \
    websocat \
    xh \
    ya \
    yazi \
    yq \
    xvfb-run \
    zoxide \
    >/dev/null \
  && test "$(dpkg-query --showformat='${Version}' --show docker-ce)" = "${DOCKER_ENGINE_VERSION}" \
  && test "$(dpkg-query --showformat='${Version}' --show docker-ce-cli)" = "${DOCKER_CLI_VERSION}" \
  && test "$(dpkg-query --showformat='${Version}' --show containerd.io)" = "${CONTAINERD_VERSION}" \
  && test "$(dpkg-query --showformat='${Version}' --show docker-buildx-plugin)" = "${DOCKER_BUILDX_VERSION}" \
  && test "$(dpkg-query --showformat='${Version}' --show docker-compose-plugin)" = "${DOCKER_COMPOSE_VERSION}" \
  && docker_engine_version="${DOCKER_ENGINE_VERSION#*:}" \
  && dockerd --version | grep --fixed-strings --quiet "Docker version ${docker_engine_version%%-*}," \
  && containerd --version | grep --fixed-strings --quiet "containerd v${CONTAINERD_VERSION%%-*} " \
  && runc --version >/dev/null \
  && command -v containerd-shim-runc-v2 runc >/dev/null \
  && docker buildx version >/dev/null \
  && docker compose version >/dev/null \
  && test ! -S /var/run/docker.sock \
  && test -d /var/lib/docker \
  && test -z "$(find /var/lib/docker -mindepth 1 -print -quit)" \
  && for runtime_directory in /var/run/tailscale /var/lib/tailscale /var/log/clor /run/clor; do \
    test -d "${runtime_directory}" && test -w "${runtime_directory}" || exit 1; \
  done \
  && for tool in actionlint direnv dlv gitleaks gopls grpcui grpcurl \
    osv-scanner tailscale tailscaled vale yq; do \
    test "$(command -v "${tool}")" = "/usr/local/bin/${tool}" || exit 1; \
  done \
  && tailscale version | grep --fixed-strings --line-regexp --quiet "${TAILSCALE_VERSION}" \
  && tailscaled --version | grep --fixed-strings --quiet "${TAILSCALE_VERSION}" \
  && test -x /usr/local/lib/clor/gh-dash \
  && test -x /usr/local/lib/clor/stripe \
  && /usr/local/lib/clor/stripe version \
    | grep --fixed-strings --line-regexp --quiet "stripe version ${STRIPE_VERSION}" \
  && test -x "$(pg_config --bindir)/postgres" \
  && test "$(command -v tmux)" = /usr/local/bin/tmux \
  && test ! -e /home/user/go/bin \
  && test -z "$(find /root/go /root/.cache/go-build /home/user/go \
    /home/user/.cache/go-build -type f -print -quit 2>/dev/null)" \
  && test ! -e /usr/bin/chromium \
  && test ! -e /usr/bin/firefox-esr \
  && case "$(readlink /usr/local/lib/clor/chromium)" in \
    /home/user/.cache/ms-playwright/chromium-*/chrome-linux*/chrome) ;; \
    *) exit 1 ;; \
    esac \
  && test -x /usr/local/lib/clor/chromium \
  && gosu user env \
    HOME=/home/user \
    PATH="/home/user/.local/bin:/home/user/go/bin:/home/user/.npm-global/bin:${PATH}" \
    PLAYWRIGHT_BROWSERS_PATH=/home/user/.cache/ms-playwright \
    bash --login -c 'test "${HOME}" = /home/user \
      && cd "${HOME}" \
      && [[ "${PATH}" == *"/home/user/.local/bin"* ]] \
      && [[ "${PATH}" == *"/home/user/go/bin"* ]] \
      && [[ "${PATH}" == *"/home/user/.npm-global/bin"* ]] \
      && [[ "${PATH}" != *"/root/"* ]] \
      && test "${PLAYWRIGHT_BROWSERS_PATH}" = /home/user/.cache/ms-playwright \
      && test "${XDG_RUNTIME_DIR}" = /run/user/1000 \
      && test "${SVDIR}" = /home/user/.config/runit/services \
      && command -v agy claude clor codex containerd containerd-shim-runc-v2 docker docker-proxy dockerd dlv eslint gopls lazygit playwright prettier runc stripe tsx tsc ya yazi >/dev/null \
      && test "$(command -v pnpm)" = /home/user/.npm-global/bin/pnpm \
      && test "$(command -v yarn)" = /home/user/.npm-global/bin/yarn \
      && test "$(pnpm --version)" = "${PNPM_VERSION}" \
      && test "$(yarn --version)" = "${YARN_VERSION}" \
      && docker buildx version >/dev/null \
      && docker compose version >/dev/null \
      && id --groups --name | tr " " "\n" | grep --fixed-strings --line-regexp --quiet docker \
      && test "$(command -v ya)" = /usr/local/bin/ya \
      && test "$(command -v yazi)" = /usr/local/bin/yazi \
      && test "$(command -v gh)" = /usr/local/bin/gh \
      && test "$(command -v gh-dash)" = /usr/local/bin/gh-dash \
      && test "$(command -v ruby-lsp)" = /usr/local/bin/ruby-lsp \
      && test "$(command -v stripe)" = /usr/local/bin/stripe \
      && ya --version | grep --fixed-strings --quiet "${YAZI_VERSION}" \
      && yazi --version | grep --fixed-strings --quiet "${YAZI_VERSION}" \
      && grep --fixed-strings --line-regexp --quiet \
        "disableStartupPopups: true" \
        /home/user/.config/lazygit/config.yml \
      && test -w /home/user/.config/btop/btop.conf \
      && grep --fixed-strings --line-regexp --quiet \
        "theme_background = false" \
        /home/user/.config/btop/btop.conf \
      && test -w /home/user/.config/htop/htoprc \
      && grep --fixed-strings --line-regexp --quiet \
        "hide_kernel_threads=1" \
        /home/user/.config/htop/htoprc \
      && grep --fixed-strings --line-regexp --quiet \
        "hide_userland_threads=1" \
        /home/user/.config/htop/htoprc \
      && test -w /home/user/.config/runit/services/postgres/run \
      && test -w /home/user/.config/postgresql/postgresql.conf \
      && test -w /home/user/.config/mysql/my.cnf \
      && test -w /home/user/.config/redis/redis.conf \
      && test -x /usr/local/share/clor/environments/chat/setup \
      && test -r /usr/local/share/clor/environments/chat/service.toml \
      && test -r /usr/local/share/clor/environments/chat/template/package-lock.json \
      && test -x /usr/local/share/clor/environments/chat/template/scripts/serve' \
  && gosu user env HOME=/home/user bash --login -ic \
    'type _completion_loader >/dev/null \
      && { _completion_loader docker; test "${?}" = 124; } \
      && complete -p docker >/dev/null \
      && { _completion_loader git; test "${?}" = 124; } \
      && complete -p git >/dev/null' \
  && bash -n \
    /usr/local/bin/chromium \
    /usr/local/bin/clor-api-workbench \
    /usr/local/bin/clor-node-app \
    /usr/local/bin/gh \
    /usr/local/bin/gh-dash \
    /usr/local/bin/remotion-space \
    /usr/local/bin/stripe \
    /usr/local/lib/clor/start \
    /usr/local/lib/clor/user-services \
    /usr/local/share/clor/environments/chat/setup \
    /usr/local/share/clor/environments/chat/template/scripts/serve \
    /usr/local/lib/clor/tests/gh \
    /usr/local/lib/clor/tests/gh-dash \
    /usr/local/lib/clor/tests/claude-plugins \
    /usr/local/lib/clor/tests/clor-api-workbench \
    /usr/local/lib/clor/tests/clor-node-app \
    /usr/local/lib/clor/tests/docker-runtime \
    /usr/local/lib/clor/tests/environment-chat \
    /usr/local/lib/clor/tests/start \
    /usr/local/lib/clor/tests/user-services \
    /usr/local/lib/clor/tests/remotion-space \
    /usr/local/lib/clor/tests/stripe \
    /home/user/.config/runit/services/postgres/run \
    /home/user/.config/runit/services/postgres/log/run \
    /home/user/.config/runit/services/mysql/run \
    /home/user/.config/runit/services/mysql/log/run \
    /home/user/.config/runit/services/redis/run \
    /home/user/.config/runit/services/redis/log/run \
    /etc/profile.d/clor-space-tools.sh \
  && TERM=xterm-256color COLORTERM=truecolor script --quiet --return --command \
    "tmux -L tuicheck new-session \"tmux display -p '#{client_termfeatures}' >/tmp/termfeatures; tmux show-options -sv extended-keys >/tmp/extended-keys; tmux show-options -gv extended-keys-format >/tmp/extended-keys-format; tmux show-options -gv allow-passthrough >/tmp/allow-passthrough; tmux show-options -gv focus-events >/tmp/focus-events\"" \
    /dev/null >/dev/null \
  && grep --fixed-strings --quiet RGB /tmp/termfeatures \
  && grep --fixed-strings --quiet extkeys /tmp/termfeatures \
  && grep --fixed-strings --line-regexp --quiet on /tmp/extended-keys \
  && grep --fixed-strings --line-regexp --quiet csi-u /tmp/extended-keys-format \
  && grep --fixed-strings --line-regexp --quiet on /tmp/allow-passthrough \
  && grep --fixed-strings --line-regexp --quiet on /tmp/focus-events \
  && rm --force \
    /tmp/allow-passthrough \
    /tmp/extended-keys \
    /tmp/extended-keys-format \
    /tmp/focus-events \
    /tmp/termfeatures \
  && test "$(jq --raw-output '.trustedExtensionAuthAccess | index("github.vscode-github-actions") != null' \
    /usr/local/lib/code-server/${VSCODE_VERSION}/lib/vscode/product.json)" = "true" \
  && node --check \
    /usr/local/lib/code-server/${VSCODE_VERSION}/lib/vscode/extensions/github-authentication/clor-adapter.js \
  && node --check \
    /usr/local/lib/code-server/${VSCODE_VERSION}/lib/vscode/extensions/github-authentication/clor-github-provider.js \
  && node --check /usr/local/lib/clor/tests/github-authentication.js \
  && node --check /usr/local/lib/clor/tests/github-authentication-integration.js \
  && node --check /usr/local/lib/clor/tests/vscode-auth-probe/extension.js \
  && node --check /usr/local/lib/clor/tests/browser.js \
  && shellcheck \
    /usr/local/bin/chromium \
    /usr/local/bin/clor-api-workbench \
    /usr/local/bin/clor-node-app \
    /usr/local/bin/gh \
    /usr/local/bin/gh-dash \
    /usr/local/bin/remotion-space \
    /usr/local/bin/stripe \
    /usr/local/lib/clor/start \
    /usr/local/lib/clor/user-services \
    /usr/local/share/clor/environments/chat/setup \
    /usr/local/share/clor/environments/chat/template/scripts/serve \
    /usr/local/lib/clor/tests/gh \
    /usr/local/lib/clor/tests/gh-dash \
    /usr/local/lib/clor/tests/claude-plugins \
    /usr/local/lib/clor/tests/clor-api-workbench \
    /usr/local/lib/clor/tests/clor-node-app \
    /usr/local/lib/clor/tests/docker-runtime \
    /usr/local/lib/clor/tests/environment-chat \
    /usr/local/lib/clor/tests/start \
    /usr/local/lib/clor/tests/user-services \
    /usr/local/lib/clor/tests/remotion-space \
    /usr/local/lib/clor/tests/stripe \
    /usr/local/lib/clor/tests/bin/clor \
    /usr/local/lib/clor/tests/bin/curl \
    /usr/local/lib/clor/tests/bin/environment-chat-npm \
    /usr/local/lib/clor/tests/bin/remotion-git \
    /usr/local/lib/clor/tests/bin/remotion-npx \
    /usr/local/lib/clor/tests/bin/remotion-package-manager \
    /usr/local/lib/clor/tests/bin/remotion-remotion \
    /usr/local/lib/clor/tests/bin/stripe \
    /usr/local/lib/clor/tests/bin/uname \
    /home/user/.config/runit/services/postgres/run \
    /home/user/.config/runit/services/postgres/log/run \
    /home/user/.config/runit/services/mysql/run \
    /home/user/.config/runit/services/mysql/log/run \
    /home/user/.config/runit/services/redis/run \
    /home/user/.config/runit/services/redis/log/run \
    /etc/profile.d/clor-space-tools.sh \
  && shfmt -d -i 4 -ci \
    /usr/local/bin/chromium \
    /usr/local/bin/clor-api-workbench \
    /usr/local/bin/clor-node-app \
    /usr/local/bin/gh \
    /usr/local/bin/gh-dash \
    /usr/local/bin/remotion-space \
    /usr/local/bin/stripe \
    /usr/local/lib/clor/start \
    /usr/local/lib/clor/user-services \
    /usr/local/share/clor/environments/chat/setup \
    /usr/local/share/clor/environments/chat/template/scripts/serve \
    /usr/local/lib/clor/tests/gh \
    /usr/local/lib/clor/tests/gh-dash \
    /usr/local/lib/clor/tests/claude-plugins \
    /usr/local/lib/clor/tests/clor-api-workbench \
    /usr/local/lib/clor/tests/clor-node-app \
    /usr/local/lib/clor/tests/docker-runtime \
    /usr/local/lib/clor/tests/environment-chat \
    /usr/local/lib/clor/tests/start \
    /usr/local/lib/clor/tests/user-services \
    /usr/local/lib/clor/tests/remotion-space \
    /usr/local/lib/clor/tests/stripe \
    /usr/local/lib/clor/tests/bin/clor \
    /usr/local/lib/clor/tests/bin/curl \
    /usr/local/lib/clor/tests/bin/environment-chat-npm \
    /usr/local/lib/clor/tests/bin/remotion-git \
    /usr/local/lib/clor/tests/bin/remotion-npx \
    /usr/local/lib/clor/tests/bin/remotion-package-manager \
    /usr/local/lib/clor/tests/bin/remotion-remotion \
    /usr/local/lib/clor/tests/bin/stripe \
    /usr/local/lib/clor/tests/bin/uname \
    /home/user/.config/runit/services/postgres/run \
    /home/user/.config/runit/services/postgres/log/run \
    /home/user/.config/runit/services/mysql/run \
    /home/user/.config/runit/services/mysql/log/run \
    /home/user/.config/runit/services/redis/run \
    /home/user/.config/runit/services/redis/log/run \
    /etc/profile.d/clor-space-tools.sh \
  && CLOR_GITHUB_PROVIDER_PATH="/usr/local/lib/code-server/${VSCODE_VERSION}/lib/vscode/extensions/github-authentication/clor-github-provider.js" \
    node /usr/local/lib/clor/tests/github-authentication.js \
  && /usr/local/lib/clor/tests/claude-plugins \
  && /usr/local/lib/clor/tests/clor-node-app \
  && /usr/local/lib/clor/tests/clor-api-workbench \
  && gosu user env HOME=/home/user /usr/local/lib/clor/tests/environment-chat \
  && /usr/local/lib/clor/tests/gh \
  && /usr/local/lib/clor/tests/gh-dash \
  && /usr/local/lib/clor/tests/remotion-space \
  && /usr/local/lib/clor/tests/stripe \
  && /usr/local/lib/clor/tests/start
RUN gosu user env \
    HOME=/home/user \
    XDG_CONFIG_HOME=/home/user/.config \
    XDG_DATA_HOME=/home/user/.local/share \
    XDG_STATE_HOME=/home/user/.local/state \
    XDG_RUNTIME_DIR=/run/user/1000 \
    SVDIR=/home/user/.config/runit/services \
    /usr/local/lib/clor/tests/user-services
RUN gosu user env \
    HOME=/home/user \
    PLAYWRIGHT_BROWSERS_PATH=/home/user/.cache/ms-playwright \
    node /usr/local/lib/clor/tests/github-authentication-integration.js
RUN gosu user env \
    HOME=/home/user \
    PLAYWRIGHT_BROWSERS_PATH=/home/user/.cache/ms-playwright \
    PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH="${CHROME_PATH}" \
    node /usr/local/lib/clor/tests/playwright.js
RUN gosu user env \
    HOME=/home/user \
    PLAYWRIGHT_BROWSERS_PATH=/home/user/.cache/ms-playwright \
    node /usr/local/lib/clor/tests/playwright.js \
  && gosu user env \
    HOME=/home/user \
    PLAYWRIGHT_BROWSERS_PATH=/home/user/.cache/ms-playwright \
    PLAYWRIGHT_HEADED=true \
    xvfb-run --auto-servernum node /usr/local/lib/clor/tests/playwright.js

WORKDIR /home/user
RUN --network=none gosu user env \
    HOME=/home/user \
    PATH="/home/user/.local/bin:/home/user/.npm-global/bin:${PATH}" \
    PLAYWRIGHT_BROWSERS_PATH=/home/user/.cache/ms-playwright \
    node /usr/local/lib/clor/tests/browser.js playwright
# The existing MCP launcher uses npx to resolve its pinned server package.
RUN gosu user env \
    HOME=/home/user \
    PATH="/home/user/.local/bin:/home/user/.npm-global/bin:${PATH}" \
    CHROME_DEVTOOLS_MCP_NO_USAGE_STATISTICS=1 \
    timeout --kill-after=5s 120s node /usr/local/lib/clor/tests/browser.js mcp

FROM base AS production
