ARG BASE_IMAGE="software-development-base:latest"

FROM ${BASE_IMAGE}

USER user
ENV HOME="/home/user"
ENV PATH="/home/user/.local/bin:/home/user/go/bin:/home/user/.npm-global/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
ENV PLAYWRIGHT_BROWSERS_PATH="/home/user/.cache/ms-playwright"
WORKDIR /home/user

# Per-user gem home so gem installs land under /home/user, matching the base
# image's per-user tool layout.
ENV GEM_HOME="/home/user/.gem"
ENV PATH="/home/user/.gem/bin:${PATH}"
ENV CLOR_SPACE_PATH_PREFIX="/home/user/.gem/bin"

# Extend the Ruby and Bundler inherited from Base with RuboCop and Solargraph.
RUN gem install --no-document rubocop solargraph

USER root
ENV HOME="/root"
ENV PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
ENV PLAYWRIGHT_BROWSERS_PATH="/root/.cache/ms-playwright"
WORKDIR /root
