#!/bin/bash
# Set up the official Godot 4 editor for CPU-backed remote desktops.
set -o errexit -o nounset -o pipefail

# app::install verifies the standalone editor for this architecture.
app::install() {
  local version="4.8-stable" arch checksum
  local releases="https://github.com/godotengine/godot/releases/download"
  case "$(dpkg --print-architecture)" in
    amd64)
      arch="x86_64"
      checksum="df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893"
      ;;
    arm64)
      arch="arm64"
      checksum="0d9b5588338eec74d190e0b48f2c5667a67dbfc6571be2ef1372a1363fdda8eb"
      ;;
    *)
      echo 'Unsupported Godot architecture' >&2
      exit 1
      ;;
  esac
  local binary="Godot_v${version}_linux.${arch}"
  desktop::asset "${releases}/${version}/${binary}.zip" godot.zip "${checksum}"
  unzip -p godot.zip "${binary}" > payload/godot
  chmod 0755 payload/godot
}

# app::run selects OpenGL instead of requiring Vulkan in the VNC session.
app::run() {
  exec "${ROOT}/godot" --rendering-method gl_compatibility "$@"
}
