#!/bin/bash
# Set up Flameshot in the current space.
set -o errexit -o nounset -o pipefail

# app::install extracts Flameshot and its dependencies into the staged payload.
app::install() {
  desktop::debs bookworm flameshot
}

# app::run starts Flameshot with its local resources and the caller's arguments.
app::run() {
  desktop::environment
  exec "${ROOT}/usr/bin/flameshot" "$@"
}
