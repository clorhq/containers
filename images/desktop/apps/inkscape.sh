#!/bin/bash
# Set up Inkscape in the current space.
set -o errexit -o nounset -o pipefail

# app::install extracts Inkscape and its dependencies into the staged payload.
app::install() {
  desktop::debs bookworm inkscape
}

# app::run starts Inkscape with its local resources and the caller's arguments.
app::run() {
  desktop::environment
  export INKSCAPE_DATADIR="${ROOT}/usr/share"
  exec "${ROOT}/usr/bin/inkscape" "$@"
}
