ARG BASE_IMAGE="software-development-base:latest"

FROM ${BASE_IMAGE} AS desktop

USER root

# Add a lightweight Linux desktop, a loopback-only VNC server, and noVNC's
# browser client and WebSocket proxy.
RUN apt-get update && apt-get install --yes \
  arc-theme \
  dbus-x11 \
  fonts-jetbrains-mono \
  librsvg2-bin \
  tigervnc-standalone-server \
  tigervnc-tools \
  websockify \
  xfce4 \
  xfce4-terminal \
  && rm --recursive --force /var/lib/apt/lists/*

# The base image installs no Chromium from apt, so no package supplies a
# desktop entry for the XFCE menu. Ship one, pointed at the container-safe
# wrapper rather than at a bare binary: a desktop entry bypasses PATH, and the
# wrapper is what supplies --no-sandbox and resolves Playwright's build.
COPY --chmod=0644 images/desktop/applications/chromium.desktop \
  /usr/share/applications/chromium.desktop
RUN grep --fixed-strings --line-regexp \
    'Exec=/usr/local/bin/chromium %U' /usr/share/applications/chromium.desktop \
  && test -x /usr/local/bin/chromium \
  && test -x /usr/local/lib/clor/chromium

COPY --chmod=0755 images/desktop/bin/desktop-vnc /usr/local/bin/desktop-vnc
COPY --chmod=0755 images/desktop/bin/desktop-web /usr/local/bin/desktop-web
COPY --chmod=0644 images/desktop/services/desktop-vnc.toml /etc/clor/services/desktop-vnc.toml
COPY --chmod=0644 images/desktop/services/desktop-web.toml /etc/clor/services/desktop-web.toml
COPY --chmod=0755 images/desktop/xstartup /usr/local/lib/clor/desktop-xstartup

# Bookworm ships noVNC 1.3. Pin the client and fail on patch drift. Only
# install browser assets, including their licenses, not the dev tools.
# Version source: https://github.com/novnc/noVNC/releases/latest
ARG NOVNC_VERSION="1.7.0"
ARG NOVNC_SHA256="b1003a11b6e6e8d8f7f5e5586daae7f8ca651d8aee0aa155ff9ac841c48f52c6"
RUN --mount=type=bind,source=images/desktop/novnc,target=/novnc \
  curl --fail --silent --show-error --location \
    "https://codeload.github.com/novnc/noVNC/tar.gz/refs/tags/v${NOVNC_VERSION}" \
    --output /tmp/novnc.tar.gz \
  && echo "${NOVNC_SHA256}  /tmp/novnc.tar.gz" | sha256sum --check \
  && mkdir --parents /usr/share/novnc \
  && cd /usr/share/novnc \
  && tar --extract --gzip --file=/tmp/novnc.tar.gz --strip-components=1 \
    noVNC-${NOVNC_VERSION}/app noVNC-${NOVNC_VERSION}/core noVNC-${NOVNC_VERSION}/vendor \
    noVNC-${NOVNC_VERSION}/LICENSE.txt noVNC-${NOVNC_VERSION}/AUTHORS noVNC-${NOVNC_VERSION}/package.json \
    noVNC-${NOVNC_VERSION}/mandatory.json noVNC-${NOVNC_VERSION}/vnc.html noVNC-${NOVNC_VERSION}/vnc_lite.html \
  && rm /tmp/novnc.tar.gz \
  && git apply /novnc/desktop.patch \
  && cp /novnc/defaults.json /novnc/desktop-scale.js . \
  && ln --symbolic vnc.html vnc_auto.html
COPY images/desktop/index.html /usr/share/novnc/index.html
COPY --chmod=0755 images/desktop/bin/websockify /usr/local/bin/websockify

COPY images/desktop/wallpaper.svg /usr/share/backgrounds/clor/clor-dark.svg
COPY --chown=user:user images/desktop/config/ /home/user/.config/

ARG CLOR_LOGO_URL="https://clor.com/static/clor-logo-inverse.png"
ARG CLOR_LOGO_SHA256="2b4caae93d7f6eb9fddaef1376b54e6e299cf3f797d2803d8d7840314825f373"
# ImageMagick uses single-dash options; render once so XFCE only loads PNGs.
# Its SVG delegate is rsvg-convert, which the base image's recommends-free
# ImageMagick install leaves out, hence librsvg2-bin above.
RUN curl --fail --silent --show-error --location \
    --output /usr/share/backgrounds/clor/clor-logo-inverse.png \
    "${CLOR_LOGO_URL}" \
  && logo_checksum="$(sha256sum /usr/share/backgrounds/clor/clor-logo-inverse.png)" \
  && test "${logo_checksum%% *}" = "${CLOR_LOGO_SHA256}" \
  && convert -background none \
    /usr/share/backgrounds/clor/clor-dark.svg \
    /tmp/clor-dark-base.png \
  && convert /usr/share/backgrounds/clor/clor-logo-inverse.png \
    -fuzz 6% -transparent black -resize 400x400 /tmp/clor-logo.png \
  && convert /tmp/clor-dark-base.png /tmp/clor-logo.png \
    -gravity center -compose over -composite \
    /usr/share/backgrounds/clor/clor-dark.png \
  && test "$(identify -format '%wx%h' /usr/share/backgrounds/clor/clor-dark.png)" = \
    "1920x1080" \
  && rm --force /tmp/clor-dark-base.png /tmp/clor-logo.png

# Every tab inherits the image environment from the space daemon, so X
# applications launched from terminals target the TigerVNC desktop.
ENV DISPLAY=":1"
ENV VNC_GEOMETRY="1920x1080"
EXPOSE 6080

WORKDIR /root

FROM desktop AS test

COPY --chmod=0755 images/desktop/tests /usr/local/lib/clor/desktop-tests
RUN test "${DISPLAY}" = :1 \
  && grep --fixed-strings --line-regexp \
    'Exec=/usr/local/bin/chromium %U' /usr/share/applications/chromium.desktop \
  && test "$(command -v websockify)" = /usr/local/bin/websockify \
  && test "$(gosu user sh -c 'command -v websockify')" = /usr/local/bin/websockify \
  && websockify --help >/dev/null \
  && python3 -m py_compile /usr/local/bin/websockify \
  && node --check /usr/local/lib/clor/desktop-tests/browser.js \
  && bash -n \
    /usr/local/bin/desktop-vnc \
    /usr/local/bin/desktop-web \
    /usr/local/lib/clor/desktop-xstartup \
    /usr/local/lib/clor/desktop-tests/runtime \
  && shellcheck \
    /usr/local/bin/desktop-vnc \
    /usr/local/bin/desktop-web \
    /usr/local/lib/clor/desktop-xstartup \
    /usr/local/lib/clor/desktop-tests/runtime \
  && shfmt -d -i 4 -ci \
    /usr/local/bin/desktop-vnc \
    /usr/local/bin/desktop-web \
    /usr/local/lib/clor/desktop-tests/runtime

FROM desktop AS production
