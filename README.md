# open-design-runtime

Self-hosted [Open Design](https://github.com/nexu-io/open-design) runtime image for [ProReka](https://proreka.id) / Multica.

This image wraps the upstream Open Design server (web UI + daemon, single port) and bakes in the toolchain agents need, so nothing is installed mid-task.

## What's inside

Pinned on top of `ghcr.io/nexu-io/od` (`open-design-v0.27.3`):

| Area | Included |
|---|---|
| Agents | `claude` (Claude Code), `opencode` (needed for BYOK API-key runs), `vela` |
| Video | `ffmpeg`/`ffprobe`, Chromium (headless HyperFrames render), Noto CJK/emoji fonts |
| Python (skills) | `python3`, Pillow, numpy, scipy, lxml, `python-pptx`, `uv` |
| Shell/tools | bash, curl, jq, git, yt-dlp, zip/unzip |
| Fix | restores upstream-stripped hyperframes composition docs |

Versions are pinned in [`deploy/Dockerfile`](deploy/Dockerfile). The image is `linux/amd64` (upstream base).

## Run

```bash
docker run -d --name open-design \
  -p 7456:7456 \
  -e OD_API_TOKEN=change-me \
  -e ANTHROPIC_BASE_URL=https://your-llm-router \
  -e ANTHROPIC_AUTH_TOKEN=router-key \
  -e OD_ALLOWED_ORIGINS=https://design.example.com \
  -v open-design-data:/app/.od \
  ghcr.io/proreka/open-design-runtime:latest
```

Open the URL. The browser asks for credentials: **username `open-design`**, **password = `OD_API_TOKEN`**. Basic auth is enforced by Open Design itself (see upstream `apps/daemon/src/api-token-auth.ts`).

For a local LLM router (e.g. 9router) reachable from inside the container, add `--add-host ai-router:host-gateway` (or run on the same Docker/ECS network) and point `ANTHROPIC_BASE_URL` at it.

### Environment

| Variable | Purpose |
|---|---|
| `OD_API_TOKEN` | Required on a non-loopback bind. Password for basic auth (user `open-design`). |
| `ANTHROPIC_BASE_URL` | LLM gateway (Anthropic-compatible). |
| `ANTHROPIC_AUTH_TOKEN` | Key for the gateway. |
| `ANTHROPIC_MODEL`, `ANTHROPIC_DEFAULT_{OPUS,SONNET,HAIKU}_MODEL` | Router model ids Claude Code uses for its default and tier aliases (same as multica-runtime). |
| `OD_CLAUDE_MODELS` | Comma-separated router model ids shown in the Claude Code model picker (written to Open Design's model routes file at startup). |
| `OD_ALLOWED_ORIGINS` | Comma-separated browser origins allowed to call `/api` (set to your public origin). |
| `HYPERFRAMES_BROWSER_PATH` | Pre-set to `/usr/bin/chromium-browser` (headless video render). |
| `OD_DATA_DIR` | Data root (default `/app/.od`; mount a volume here). |

`OD_BIND_HOST=0.0.0.0` and `OD_PORT=7456` are set by the upstream base. The server refuses to bind non-loopback without `OD_API_TOKEN`.

### Data & backups

All state lives under `/app/.od` (SQLite, projects, assets). Mount it on a persistent volume and back it up. The DB is a single-writer SQLite file — run one task at a time and stop the old task before starting a new one during deploys.

### Health

`GET /api/health` returns 200 when the daemon is up. The container image does not define a Docker `HEALTHCHECK` (ECS uses the target-group health check); the endpoint is the probe.

## Build

```bash
docker build -f deploy/Dockerfile -t open-design-runtime:dev .
docker run --rm -v "$PWD/scripts:/scripts:ro" --entrypoint node open-design-runtime:dev /scripts/smoke.mjs
docker run --rm -v "$PWD/scripts:/scripts:ro" --entrypoint bash open-design-runtime:dev /scripts/render-test.sh
```

The `build` workflow runs smoke + a real HyperFrames→MP4 render + a boot/auth check on every PR/push, and publishes to GHCR on `main` and version tags.

## Notes

- Upstream is Apache-2.0 (`nexu-io/open-design`). This repo carries the ProReka runtime layer (Dockerfile, CI, deploy wiring).
- No secrets in the image or this repo. Tokens/keys are injected at runtime (env / secret store).
- `linux/amd64` only, matching the upstream base image.

## License

Apache-2.0. See [LICENSE](LICENSE) and upstream [nexu-io/open-design](https://github.com/nexu-io/open-design/blob/main/LICENSE).
