#!/bin/bash
# Exercise the launcher offline with a test-only local recipe.
set -o errexit -o nounset -o pipefail

# app::install records every attempt and can fail after staging a file.
app::install() {
  echo attempt >> "${XDG_DATA_HOME}/attempts"
  echo ready > payload/result
  if [[ -n "${FAIL_SETUP:-}" ]]; then
    false
  fi
}

# app::run prints the installed marker and one line per argument.
app::run() {
  cat "${ROOT}/result"
  printf '%s\n' "$@"
}
