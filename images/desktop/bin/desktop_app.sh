#!/bin/bash
# Shared helpers for Desktop recipes. The installer runs in a private staging directory.
set -o errexit -o nounset -o pipefail

# desktop::status tells Awesome which phase to show. A closed viewer must not abort setup.
desktop::status() {
  if [[ "${GUI}" == true ]]; then
    local property="CLOR_INSTALL_${APP}"
    xprop -root -f "${property}" 8u -set "${property}" "$1" || true
  fi
}

# desktop::debs downloads signed Debian packages and extracts them without root or dpkg hooks.
# The first argument selects the suite. Bookworm apps need their missing dependencies too.
desktop::debs() {
  local suite="$1" package
  shift
  local options=(
    --option "Dir::State::lists=${PWD}/lists"
    --option "Dir::Cache=${PWD}/cache"
    --option "Dir::Etc::sourcelist=${PWD}/debian.list"
    --option "Dir::Etc::sourceparts=-"
    --option "APT::Update::Error-Mode=any"
    --option "Acquire::Languages=none"
    --option "Acquire::Retries=2"
    --option "Acquire::https::Timeout=15"
    --option "Debug::NoLocking=true"
  )
  # Ignore system-wide cleanup hooks that assume a privileged package manager.
  printf 'Dir::Etc::Parts "%s/empty";\n' "${PWD}" > apt.conf
  export APT_CONFIG="${PWD}/apt.conf"
  mkdir --parents empty lists/partial cache/archives/partial
  printf 'deb https://deb.debian.org/debian %s main\n' "${suite}" > debian.list
  local security="https://security.debian.org/debian-security"
  printf 'deb %s %s-security main\n' "${security}" "${suite}" >> debian.list
  apt-get "${options[@]}" update
  if [[ "${suite}" == bookworm ]]; then
    apt-get "${options[@]}" --yes --download-only --no-install-recommends install "$@"
  else
    # Ghostty supplies its own runtime. Only download the named graphics libraries.
    (cd cache/archives && apt-get "${options[@]}" download "$@")
  fi

  # Keep dependencies private to the app. No maintainer scripts run in this space.
  desktop::status unpack
  for package in ./cache/archives/*.deb; do
    dpkg-deb --extract "${package}" payload
  done
}

# desktop::environment locates a relocated Debian application's tools, data and plugins.
desktop::environment() {
  local prefix="${ROOT}/usr" libs="${ROOT}/usr/lib/${MULTIARCH}"
  export PATH="${prefix}/bin:${PATH}"
  export LD_LIBRARY_PATH="${libs}:${prefix}/lib:${ROOT}/lib/${MULTIARCH}"
  export XDG_DATA_DIRS="${prefix}/share:/usr/local/share:/usr/share"
  export PYTHONPATH="${prefix}/lib/python3/dist-packages"
  export QT_PLUGIN_PATH="${libs}/qt5/plugins"
  export QML2_IMPORT_PATH="${libs}/qt5/qml"
}

# desktop::asset checks a pinned upstream download before any extraction or execution.
desktop::asset() {
  local url="$1" archive="$2" checksum="$3"
  curl --fail --location --show-error --retry 2 --connect-timeout 15 --output "${archive}" "${url}"
  printf '%s  %s\n' "${checksum}" "${archive}" | sha256sum --check
  desktop::status unpack
}
