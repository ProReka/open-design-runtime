# Open Design runtime for ProReka (self-hosted).
#
# Base: pinned upstream Open Design image (open-design-v0.27.3).
# Adds the toolchain agents need at run time so nothing is installed mid-task.
#
# What's added (all pinned):
# - Claude Code + Vela CLI (agents)
# - curl/jq/git/bash + gcompat (agent shell/tools; gcompat for glibc Linux bins)
# - ffmpeg (video) + Chromium + Noto fonts (HyperFrames headless render)
# - Python 3 + Pillow/numpy/scipy/pptx/uv (skill scripts)
# - yt-dlp, zip/unzip
# - restore upstream-stripped hyperframes composition docs (runtime "Doc file not found")
ARG OPEN_DESIGN_IMAGE=ghcr.io/nexu-io/od@sha256:88e33ea36f9486dac805330f3ba55a0e6ef0f21b9e1cc2235b8ccc33e6cabb79
FROM ${OPEN_DESIGN_IMAGE}

ARG CLAUDE_CODE_VERSION=2.1.337
ARG VELA_CLI_VERSION=0.1.13
ARG OPENCODE_VERSION=1.19.6
ARG HYPERFRAMES_VERSION=0.8.1

USER root

# System tools. python3-pip brings python3; python-pptx is not in Alpine main/community.
# Chromium is the headless render engine for HyperFrames video (set via HYPERFRAMES_BROWSER_PATH).
# Noto CJK/emoji + liberation + fontconfig give correct text rendering in exports.
RUN set -eux; \
    apk add --no-cache \
      curl ca-certificates jq git bash gcompat libstdc++ \
      ffmpeg \
      chromium \
      font-noto font-noto-cjk font-noto-emoji ttf-liberation fontconfig \
      python3 py3-pip py3-pillow py3-numpy py3-scipy py3-lxml \
      yt-dlp zip unzip; \
    fc-cache -f; \
    curl --version | head -1; \
    git --version; \
    python3 --version; \
    ffmpeg -version | head -1

# Python tools used by Open Design skills (pptx). No py3-python-pptx in Alpine repos.
RUN set -eux; \
    PIP_BREAK_SYSTEM_PACKAGES=1 python3 -m pip install --no-cache-dir --upgrade pip==26.1.2; \
    PIP_BREAK_SYSTEM_PACKAGES=1 python3 -m pip install --no-cache-dir \
      "python-pptx==1.0.2" \
      "uv==0.13.9"

# Agent CLIs. OpenCode is required by Open Design BYOK (API key) runs.
RUN set -eux; \
    npm install -g --no-fund --no-audit \
      "@anthropic-ai/claude-code@${CLAUDE_CODE_VERSION}" \
      "@powerformer/vela-cli@${VELA_CLI_VERSION}" \
      "opencode-ai@${OPENCODE_VERSION}"; \
    npm cache clean --force; \
    claude --version; \
    vela --version; \
    opencode --version

# Restore hyperframes composition docs stripped by the upstream build (needed at runtime).
RUN set -eux; \
    cd /tmp; \
    npm pack "hyperframes@${HYPERFRAMES_VERSION}" >/dev/null; \
    tar xzf "hyperframes-${HYPERFRAMES_VERSION}.tgz"; \
    for d in /app/apps/daemon/node_modules/.pnpm/hyperframes@*/node_modules/hyperframes; do \
      mkdir -p "$d/dist"; \
      cp -r package/dist/docs "$d/dist/"; \
    done; \
    ls /app/apps/daemon/node_modules/.pnpm/hyperframes@*/node_modules/hyperframes/dist/docs/compositions.md; \
    rm -rf /tmp/package "/tmp/hyperframes-${HYPERFRAMES_VERSION}.tgz"

# Headless Chromium for HyperFrames video render (daemon path; no desktop app on servers).
ENV HYPERFRAMES_BROWSER_PATH=/usr/bin/chromium-browser
ENV OD_DATA_DIR=/app/.od

# Agent CLIs write config under $HOME; upstream user has no home dir.
RUN mkdir -p /app/.od /home/open-design && chown open-design:open-design /app/.od /home/open-design
ENV HOME=/home/open-design

# Headless agent defaults (same as multica-runtime).
ENV DISABLE_AUTOUPDATER=1 \
    CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1

COPY deploy/entrypoint.sh /usr/local/bin/od-entrypoint
RUN chmod 0755 /usr/local/bin/od-entrypoint

USER open-design
WORKDIR /app
ENTRYPOINT ["/sbin/tini", "--", "/usr/local/bin/od-entrypoint"]
CMD ["node", "apps/daemon/dist/cli.js", "--no-open"]
