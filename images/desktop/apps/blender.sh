#!/bin/bash
# Set up Blender and locate its bundled Python scripts outside /usr.
set -o errexit -o nounset -o pipefail

# app::install extracts Blender and its runtime into the staged payload.
app::install() {
  desktop::debs bookworm blender
}

# app::run forwards all file and rendering arguments to Blender.
app::run() {
  desktop::environment
  export BLENDER_SYSTEM_SCRIPTS="${ROOT}/usr/share/blender/scripts"
  export BLENDER_SYSTEM_DATAFILES="${ROOT}/usr/share/blender/datafiles"
  exec "${ROOT}/usr/bin/blender" "$@"
}
