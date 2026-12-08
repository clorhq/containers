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

FROM ${BASE_IMAGE} AS data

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
ENV CLOR_DATA_VENV="/home/user/.local/share/clor/data-venv"
WORKDIR /home/user

ARG PYTHON_VERSION
# Version source: https://pypi.org/pypi/jupyterlab/json
ARG JUPYTERLAB_VERSION="4.6.6"
# Version source: https://pypi.org/pypi/marimo/json
ARG MARIMO_VERSION="0.26.0"
# Version source: https://pypi.org/pypi/harlequin/json
ARG HARLEQUIN_VERSION="2.18.0"
# Version source: https://pypi.org/pypi/harlequin-postgres/json
ARG HARLEQUIN_POSTGRES_VERSION="1.6.0"
# Version source: https://pypi.org/pypi/harlequin-mysql/json
ARG HARLEQUIN_MYSQL_VERSION="1.5.0"
# Version source: https://pypi.org/pypi/pandas/json
ARG PANDAS_VERSION="3.1.2"
# Version source: https://pypi.org/pypi/polars/json
ARG POLARS_VERSION="2.2.0"
# Version source: https://pypi.org/pypi/pyarrow/json
ARG PYARROW_VERSION="26.0.1"
# Version source: https://pypi.org/pypi/duckdb/json
ARG DUCKDB_VERSION="2.0.1"
# Version source: https://pypi.org/pypi/ipykernel/json
ARG IPYKERNEL_VERSION="7.4.0"
RUN ln --symbolic --force /opt/cpython/bin/python3 /home/user/.local/bin/python \
  && ln --symbolic --force /opt/cpython/bin/python3 /home/user/.local/bin/python3 \
  && ln --symbolic --force /opt/cpython/bin/pip3 /home/user/.local/bin/pip \
  && ln --symbolic --force /opt/cpython/bin/pip3 /home/user/.local/bin/pip3 \
  && uv python pin --global --no-python-downloads "${PYTHON_VERSION}" \
  && uv venv --python /opt/cpython/bin/python3 "${CLOR_DATA_VENV}" \
  && uv pip install --no-cache --python "${CLOR_DATA_VENV}/bin/python" \
    "jupyterlab==${JUPYTERLAB_VERSION}" \
    "marimo[recommended]==${MARIMO_VERSION}" \
    "harlequin[postgres,mysql,s3]==${HARLEQUIN_VERSION}" \
    "harlequin-postgres==${HARLEQUIN_POSTGRES_VERSION}" \
    "harlequin-mysql==${HARLEQUIN_MYSQL_VERSION}" \
    "pandas==${PANDAS_VERSION}" \
    "polars==${POLARS_VERSION}" \
    "pyarrow==${PYARROW_VERSION}" \
    "duckdb==${DUCKDB_VERSION}" \
    "ipykernel==${IPYKERNEL_VERSION}" \
  && for command in harlequin ipython jupyter jupyter-lab marimo; do \
    ln --symbolic "${CLOR_DATA_VENV}/bin/${command}" "/home/user/.local/bin/${command}"; \
  done \
  && "${CLOR_DATA_VENV}/bin/python" -m ipykernel install \
    --user --name clor-data --display-name "Clor Data" \
  && mkdir --parents "${CLOR_DATA_VENV}/etc/jupyter" \
    "${CLOR_DATA_VENV}/share/jupyter/lab/settings"

# sys.prefix/etc/jupyter, not /etc/jupyter: the service sets
# JUPYTER_PLATFORM_DIRS=1, which drops the system config path. See the file.
COPY --chown=user:user --chmod=0644 images/data/jupyter/jupyter_server_config.py \
  ${CLOR_DATA_VENV}/etc/jupyter/jupyter_server_config.py
# Both target directories are created above: a COPY --chmod=0644 into a
# missing directory creates it with that mode too, leaving it untraversable.
COPY --chown=user:user --chmod=0644 images/data/jupyter/overrides.json \
  ${CLOR_DATA_VENV}/share/jupyter/lab/settings/overrides.json

USER root
ENV HOME="/root"
ENV PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
ENV PLAYWRIGHT_BROWSERS_PATH="/root/.cache/ms-playwright"
COPY --chmod=0644 images/data/services/jupyterlab.toml /etc/clor/services/jupyterlab.toml
COPY --chmod=0644 images/data/services/marimo.toml /etc/clor/services/marimo.toml
EXPOSE 8888 2718
WORKDIR /root

FROM data AS test
RUN --mount=type=bind,source=images/python/tests/stdlib.py,target=/tmp/cpython-stdlib.py,readonly \
  gosu user env \
    HOME=/home/user \
    PATH="/home/user/.local/bin:/home/user/go/bin:/home/user/.npm-global/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" \
    bash -euc ' \
      cd /home/user \
      && test "$(python --version)" = "Python $1" \
      && test "$(python3 --version)" = "Python $1" \
      && test "$(pip --version)" = "$(python -m pip --version)" \
      && test "$(pip3 --version)" = "$(python3 -m pip --version)" \
      && test "$(readlink --canonicalize "$(uv python find --no-python-downloads)")" \
        = "$(readlink --canonicalize /opt/cpython/bin/python3)" \
      && "${CLOR_DATA_VENV}/bin/python" -I /tmp/cpython-stdlib.py \
      && "${CLOR_DATA_VENV}/bin/python" -c \
        "import duckdb, ipykernel, marimo, pandas, polars, pyarrow, sys; assert sys.base_prefix == \"/opt/cpython\"" \
      && /usr/bin/python3 -c "import sys; assert sys.base_prefix == \"/usr\"" \
    ' -- "${PYTHON_VERSION}" \
  && gosu user test -w /home/user/.local/share/clor/data-venv \
  && gosu user /home/user/.local/share/clor/data-venv/bin/jupyter-lab --version \
  && gosu user /home/user/.local/share/clor/data-venv/bin/marimo --version \
  && gosu user /home/user/.local/share/clor/data-venv/bin/harlequin --version \
  && grep --fixed-strings --quiet '0.0.0.0' /etc/clor/services/jupyterlab.toml \
  && grep --fixed-strings --quiet '8888' /etc/clor/services/jupyterlab.toml \
  && grep --fixed-strings --quiet 'notebook.py' /etc/clor/services/marimo.toml \
  && grep --fixed-strings --quiet '2718' /etc/clor/services/marimo.toml \
  && grep --fixed-strings --quiet 'frame-ancestors *' \
    /home/user/.local/share/clor/data-venv/etc/jupyter/jupyter_server_config.py \
  && gosu user env \
    HOME=/home/user \
    /home/user/.local/share/clor/data-venv/bin/python -m py_compile \
    /home/user/.local/share/clor/data-venv/etc/jupyter/jupyter_server_config.py \
  && gosu user env \
    HOME=/home/user \
    /home/user/.local/share/clor/data-venv/bin/python -c \
    'import json, pathlib, sys; settings = pathlib.Path("/home/user/.local/share/clor/data-venv/share/jupyter/lab/settings/overrides.json"); overrides = json.loads(settings.read_text()); sys.exit(overrides.get("@jupyterlab/apputils-extension:themes", {}).get("theme") != "JupyterLab Dark")' \
  && gosu user env \
    HOME=/home/user \
    JUPYTER_PLATFORM_DIRS=1 \
    /home/user/.local/share/clor/data-venv/bin/python -c \
    'import sys, jupyter_core.paths as paths; sys.exit("/home/user/.local/share/clor/data-venv/etc/jupyter" not in paths.jupyter_config_path())' \
  && ! find /home/user -maxdepth 2 -type f \
    \( -name credentials -o -name '*.token' \) -print -quit | grep .

FROM data AS production
