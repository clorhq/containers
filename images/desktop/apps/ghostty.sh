#!/bin/bash
# Run Ghostty without FUSE, a system GTK upgrade or a hardware GPU.
set -o errexit -o nounset -o pipefail

# app::install verifies the community AppImage and pairs it with Debian's software
# renderer. The bundled Mesa lacks the OpenGL features Ghostty needs under TigerVNC.
app::install() {
  local version="1.4.0" arch checksum
  local releases="https://github.com/pkgforge-dev/ghostty-appimage/releases/download"
  case "$(dpkg --print-architecture)" in
    amd64)
      arch="x86_64"
      checksum="50ad4f8b54a01e7d41426e7d12ffae9c88aa1c516ac140755e2bca596e1d2ae6"
      ;;
    arm64)
      arch="aarch64"
      checksum="932e21c671c215e6140633027acb4e8705cef3377d335202211c32d88b5bf506"
      ;;
    *)
      echo 'Unsupported Ghostty architecture' >&2
      exit 1
      ;;
  esac
  desktop::asset "${releases}/v${version}/Ghostty-${version}-${arch}.AppImage" ghostty "${checksum}"
  chmod 0700 ghostty
  ./ghostty --appimage-extract
  mv AppDir payload/
  desktop::status graphics
  desktop::debs trixie libegl-mesa0 libglx-mesa0 libgl1-mesa-dri mesa-libgallium libllvm19 libgbm1
  if [[ ! -x payload/AppDir/shared/bin/ghostty ]]; then
    echo "Missing Ghostty executable" >&2
    exit 1
  fi
}

# app::run scopes the newer libraries to Ghostty's loader so child shells use system libraries.
app::run() {
  local bundle="${ROOT}/AppDir" mesa="${ROOT}/usr/lib/${MULTIARCH}"
  # Software rendering otherwise logs an unsupported DMA-BUF warning on every frame.
  export GHOSTTY_LOG="${GHOSTTY_LOG:-false}"
  export GHOSTTY_RESOURCES_DIR="${bundle}/share/ghostty"
  export __EGL_VENDOR_LIBRARY_DIRS="${ROOT}/usr/share/glvnd/egl_vendor.d"
  exec "${bundle}"/lib/ld-linux-*.so.* \
    --library-path "${mesa}:${bundle}/lib:/usr/lib/${MULTIARCH}" \
    "${bundle}/shared/bin/ghostty" \
    --env=__EGL_VENDOR_LIBRARY_DIRS=/usr/share/glvnd/egl_vendor.d \
    "$@"
}
