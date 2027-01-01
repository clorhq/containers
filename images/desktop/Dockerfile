ARG BASE_IMAGE="software-development-base:latest"

# Extract just the dock and launcher icons. The full Papirus theme is about 200 MiB.
FROM ${BASE_IMAGE} AS icons
USER root
RUN apt-get update && cd /tmp && apt-get download papirus-icon-theme \
  && dpkg-deb --extract papirus-icon-theme_*.deb /tmp/theme \
  && mkdir /icons && cd /tmp/theme/usr/share/icons/Papirus/64x64/apps \
  && cp --dereference chromium.svg firefox.svg utilities-terminal.svg system-file-manager.svg \
    blender.svg flameshot.svg gimp.svg godot.svg inkscape.svg kdenlive.svg krita.svg /icons/ \
  && cp /tmp/theme/usr/share/doc/papirus-icon-theme/copyright /icons/Papirus-copyright

FROM ${BASE_IMAGE} AS desktop
USER root
RUN apt-get update && apt-get install --yes --no-install-recommends \
  adwaita-icon-theme \
  arc-theme \
  awesome \
  dbus-x11 \
  fonts-inter \
  fonts-jetbrains-mono \
  librsvg2-common \
  lxterminal \
  pcmanfm \
  rofi \
  tigervnc-standalone-server \
  tigervnc-tools \
  websockify \
  x11-utils \
  x11-xserver-utils \
  xauth \
  xdg-utils \
  xsettingsd \
  yad \
  && rm /usr/share/applications/pcmanfm-desktop-pref.desktop \
    /usr/share/applications/yad-icon-browser.desktop \
  && rm --recursive --force /var/lib/apt/lists/*

COPY --chmod=0755 images/desktop/bin/desktop-app /usr/local/bin/
COPY --chmod=0644 images/desktop/bin/desktop_app.sh /usr/local/lib/clor/
COPY images/desktop/apps/ /usr/local/lib/clor/apps/
RUN cd /usr/local/lib/clor/apps \
  && sha256sum /var/lib/dpkg/status > packages.sha256 \
  && for recipe in ./*.sh; do \
    ln --symbolic desktop-app "/usr/local/bin/$(basename "${recipe}" .sh)" || exit 1; \
  done

# Reuse both Playwright browsers from Base. Chromium needs Base's wrapper.
COPY images/desktop/applications/ /usr/share/applications/
RUN ln --symbolic /home/user/.cache/ms-playwright/firefox-*/firefox/firefox /usr/local/bin/firefox \
  && test -x /usr/local/bin/firefox \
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

COPY --from=icons /icons/ /usr/share/clor/desktop/
ARG CLOR_LOGO_URL="https://clor.com/static/clor-logo-inverse.png"
ARG CLOR_LOGO_SHA256="2b4caae93d7f6eb9fddaef1376b54e6e299cf3f797d2803d8d7840314825f373"
# Use the same mark for the app menu and the center of the wireframe sun.
RUN --mount=type=bind,source=images/desktop/wireframe.png,target=/tmp/wireframe.png \
  cd /usr/share/clor/desktop \
  && curl --fail --silent --show-error --location --output /tmp/logo.png "${CLOR_LOGO_URL}" \
  && echo "${CLOR_LOGO_SHA256}  /tmp/logo.png" | sha256sum --check \
  && convert /tmp/logo.png -fuzz 6% -transparent black -trim +repage \
    -fill '#83ffab' -colorize 55% -resize 192x192 logo.png \
  && convert /tmp/wireframe.png logo.png -geometry +974+205 -compose over -composite wallpaper.png \
  && rm /tmp/logo.png
COPY --chown=user:user images/desktop/config/ /home/user/.config/

# Every tab inherits the image environment from the space daemon, so X
# applications launched from terminals target the TigerVNC desktop.
ENV DISPLAY=":1"
ENV VNC_GEOMETRY="1920x1080"
EXPOSE 6080

WORKDIR /root

FROM desktop AS test

COPY --chmod=0755 images/desktop/tests /usr/local/lib/clor/desktop-tests
COPY --chown=user:user --chmod=0644 images/desktop/tests/sample.sh /usr/local/lib/clor/apps/
RUN ln --symbolic desktop-app /usr/local/bin/sample \
  && set -- /usr/local/bin/desktop-app /usr/local/lib/clor/desktop_app.sh \
    /usr/local/lib/clor/apps/*.sh /usr/local/lib/clor/desktop-tests/apps \
  && for script in "$@"; do bash -n "${script}" || exit 1; done \
  && shellcheck "$@" \
  && shfmt -d -i 2 -bn -ci -sr "$@" \
  && gosu user /usr/local/lib/clor/desktop-tests/apps
RUN test "${DISPLAY}" = :1 \
  && grep --fixed-strings --line-regexp \
    'Exec=/usr/local/bin/chromium --no-first-run --no-default-browser-check --disable-infobars %U' /usr/share/applications/chromium.desktop \
  && grep --fixed-strings '"chromium --no-first-run --no-default-browser-check --disable-infobars"' \
    /home/user/.config/awesome/rc.lua \
  && grep --fixed-strings --line-regexp 'Exec=/usr/local/bin/firefox %U' /usr/share/applications/firefox.desktop \
  && test "$(gosu user sh -c 'command -v firefox')" = /usr/local/bin/firefox \
  && test "$(gosu user sh -c 'command -v chromium')" = /usr/local/bin/chromium \
  && awesome --check --config /home/user/.config/awesome/rc.lua \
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
    /usr/local/lib/clor/desktop-xstartup \
    /usr/local/lib/clor/desktop-tests/runtime

FROM desktop AS production
