#!/bin/bash
# Set up Krita in the current space.
set -o errexit -o nounset -o pipefail

# app::install extracts Krita and its dependencies into the staged payload.
app::install() {
  desktop::debs bookworm krita libqt5svg5 python3-pyqt5 \
    qml-module-qtmultimedia qml-module-qtquick2
}

# app::run starts Krita with its local resources and the caller's arguments.
app::run() {
  desktop::environment
  exec "${ROOT}/usr/bin/krita" "$@"
}
