#!/bin/bash
# Set up Kdenlive with its MLT video engine.
set -o errexit -o nounset -o pipefail

# app::install includes the optional Frei0r video effects.
app::install() {
  desktop::debs bookworm kdenlive frei0r-plugins
}

# app::run points both the editor and its render subprocesses at the local MLT files.
app::run() {
  desktop::environment
  # The browser viewer has no audio output. Keep playback running without a sound device.
  export SDL_AUDIODRIVER="${SDL_AUDIODRIVER:-dummy}"
  export MLT_REPOSITORY="${ROOT}/usr/lib/${MULTIARCH}/mlt-7"
  export MLT_DATA="${ROOT}/usr/share/mlt-7"
  export MLT_PROFILES_PATH="${MLT_DATA}/profiles"
  export FREI0R_PATH="${ROOT}/usr/lib/frei0r-1"
  exec "${ROOT}/usr/bin/kdenlive" "$@"
}
