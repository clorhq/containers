ARG BASE_IMAGE="software-development-base:latest"

# Version source: https://www.python.org/api/v2/downloads/release/?is_published=true
ARG PYTHON_VERSION="3.15.3"

FROM ${BASE_IMAGE} AS cpython-builder

USER root
ARG PYTHON_VERSION
RUN --mount=type=bind,source=installers,target=/installers,readonly \
  --mount=type=cache,target=/downloads,sharing=locked \
  bash -n /installers/cpython \
  && shellcheck /installers/cpython \
  && shfmt -d -i 4 -ci /installers/cpython \
  && /installers/cpython "${PYTHON_VERSION}"

FROM ${BASE_IMAGE}

USER root
RUN apt-get update \
  && apt-get install --no-install-recommends --yes \
    libbz2-1.0 libffi8 libgdbm-compat4 libgdbm6 liblzma5 libncursesw6 \
    libreadline8 libsqlite3-0 libssl3 libtcl8.6 libtk8.6 libuuid1 libzstd1 zlib1g \
  && rm --recursive --force /var/lib/apt/lists/*
COPY --from=cpython-builder /opt/cpython/ /opt/cpython/

USER user
ENV HOME="/home/user"
ENV PATH="/home/user/.local/bin:/home/user/go/bin:/home/user/.npm-global/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
ENV PLAYWRIGHT_BROWSERS_PATH="/home/user/.cache/ms-playwright"
WORKDIR /home/user

ARG PYTHON_VERSION
ENV UV_PYTHON_INSTALL_DIR="/home/user/.local/uv/python"
RUN ln --symbolic --force /opt/cpython/bin/python3 /home/user/.local/bin/python \
  && ln --symbolic --force /opt/cpython/bin/python3 /home/user/.local/bin/python3 \
  && ln --symbolic --force /opt/cpython/bin/pip3 /home/user/.local/bin/pip \
  && ln --symbolic --force /opt/cpython/bin/pip3 /home/user/.local/bin/pip3 \
  && uv python pin --global --no-python-downloads "${PYTHON_VERSION}"

# Python developer tooling installed as isolated uv tools: the Ruff
# linter/formatter, the mypy and pyright type checkers, the Poetry package
# manager, and the IPython shell. Tool shims land in /home/user/.local/bin.
RUN export UV_PYTHON=/opt/cpython/bin/python3 \
  && uv tool install ruff \
  && uv tool install mypy \
  && uv tool install pyright \
  && uv tool install poetry \
  && uv tool install ipython \
  && uv cache clean

RUN --mount=type=bind,source=images/python/tests/stdlib.py,target=/tmp/cpython-stdlib.py,readonly \
  python3 -I /tmp/cpython-stdlib.py

USER root
ENV HOME="/root"
ENV PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
ENV PLAYWRIGHT_BROWSERS_PATH="/root/.cache/ms-playwright"
WORKDIR /root
