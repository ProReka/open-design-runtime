# open-design-runtime

ProReka runtime image for [Open Design](https://github.com/nexu-io/open-design).

This image extends the official `ghcr.io/nexu-io/od` image (pinned by digest)
with tools design agents need at runtime:

- Claude Code CLI (`claude`)
- ffmpeg
- Chromium
- Python 3
- common fonts (Noto, CJK, emoji, DejaVu)
- image/PDF utilities (ImageMagick, poppler)

## Image

Published to GitHub Container Registry:

```text
ghcr.io/proreka/open-design-runtime:<upstream-version>
ghcr.io/proreka/open-design-runtime:<upstream-version>-<sha>
ghcr.io/proreka/open-design-runtime:latest
```

The upstream Open Design digest is pinned in `Dockerfile` (`UPSTREAM_IMAGE`).
Bump it deliberately when upgrading.

## Local build

```bash
docker build -t open-design-runtime:local .
```

## Runtime configuration

The container runs the upstream Open Design daemon (`node apps/daemon/dist/cli.js --no-open`).

Important environment variables (upstream):

| Variable | Purpose |
|---|---|
| `OD_API_TOKEN` | Required when bound to non-loopback. Also the Basic auth password (username `open-design`). |
| `OD_BIND_HOST` | Bind address. Use `0.0.0.0` in containers. |
| `OD_PORT` | Daemon port (default `7456`). |
| `OD_DATA_DIR` | Persistent data directory (mount a volume). |
| `OD_ALLOWED_ORIGINS` | Comma-separated browser origins allowed to call `/api` behind a domain/proxy. |

To connect Claude Code to an Anthropic-compatible router (for example 9router),
set the standard Anthropic env vars:

```bash
ANTHROPIC_BASE_URL=http://9router.example.internal
ANTHROPIC_AUTH_TOKEN=<router-key>
ANTHROPIC_MODEL=<model>
```

## Health check

```bash
wget -q -O /dev/null http://127.0.0.1:7456/api/health
```

## Security notes

- Do not expose the daemon directly to the public internet without auth.
- Keep `OD_API_TOKEN` in a secret store.
- The image runs as the non-root `open-design` user (inherited from upstream).

## License

This repository's Dockerfile/CI is Apache-2.0. Upstream Open Design is
Apache-2.0: https://github.com/nexu-io/open-design
