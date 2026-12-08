# Open Design runtime image for ProReka.
# Extends the official open-design image (pinned by digest) with tools used by
# design agents: Claude Code, ffmpeg, Chromium, Python, and common fonts.
#
# Upstream: https://github.com/nexu-io/open-design (Apache-2.0)
# Base image digest is the supply-chain pin; bump it intentionally.

ARG UPSTREAM_IMAGE=ghcr.io/nexu-io/od@sha256:a48580a54fde3acbdd28808ecf85435dfaf4fcb8d1fe5872d2ded4adfd47f623
FROM ${UPSTREAM_IMAGE}

ARG CLAUDE_CODE_VERSION=2.1.337
ARG IMAGE_VERSION=dev

LABEL org.opencontainers.image.title="Open Design Runtime" \
      org.opencontainers.image.description="Open Design plus Claude Code, ffmpeg, Chromium, Python, and fonts" \
      org.opencontainers.image.source="https://github.com/ProReka/open-design-runtime" \
      org.opencontainers.image.licenses="Apache-2.0" \
      org.opencontainers.image.version="${IMAGE_VERSION}"

USER root

# System tools agents expect at runtime.
RUN apk add --no-cache \
      bash \
      ca-certificates \
      chromium \
      curl \
      ffmpeg \
      font-noto \
      font-noto-cjk \
      font-noto-emoji \
      git \
      imagemagick \
      jq \
      libc6-compat \
      make \
      poppler-utils \
      python3 \
      py3-pip \
      ripgrep \
      ttf-dejavu \
      ttf-freefont \
    && rm -rf /var/cache/apk/*

# Claude Code CLI (used by Open Design's Claude agent runtime).
# Installed globally; runs as the non-root open-design user at container runtime.
RUN npm install -g --no-fund --no-audit "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}" \
    && npm cache clean --force

# Chromium path for tools that honor these env vars.
ENV CHROME_PATH=/usr/bin/chromium-browser \
    CHROMIUM_PATH=/usr/bin/chromium-browser \
    PUPPETEER_SKIP_CHROMIUM_DOWNLOAD=true \
    PUPPETEER_EXECUTABLE_PATH=/usr/bin/chromium-browser

# Preserve upstream runtime defaults.
ENV NODE_ENV=production \
    OD_BIND_HOST=0.0.0.0 \
    OD_PORT=7456

WORKDIR /app
USER open-design
EXPOSE 7456
