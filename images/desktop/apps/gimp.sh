#!/bin/bash
# Set up GIMP in the current space.
set -o errexit -o nounset -o pipefail

# app::install extracts GIMP and its dependencies into the staged payload.
app::install() {
  desktop::debs bookworm gimp
}

# app::run starts GIMP with its local resources and the caller's arguments.
app::run() {
  desktop::environment
  export GIMP2_DATADIR="${ROOT}/usr/share/gimp/2.0"
  export GIMP2_SYSCONFDIR="${ROOT}/etc/gimp/2.0"
  export GIMP2_PLUGINDIR="${ROOT}/usr/lib/gimp/2.0"
  export GEGL_PATH="${ROOT}/usr/lib/${MULTIARCH}/gegl-0.4"
  export BABL_PATH="${ROOT}/usr/lib/${MULTIARCH}/babl-0.1"
  exec "${ROOT}/usr/bin/gimp" "$@"
}
