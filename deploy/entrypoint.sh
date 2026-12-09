#!/bin/sh
# Wire Claude Code to an Anthropic-compatible router (e.g. 9router), the same
# way multica-runtime does, then start the Open Design daemon.
#
# ANTHROPIC_BASE_URL / ANTHROPIC_AUTH_TOKEN are inherited by every claude run.
# OD_CLAUDE_MODELS (comma-separated router model ids) is written to Open
# Design's model routes file so the picker offers router models instead of
# Anthropic-only ids the router does not serve.
set -eu

if [ -n "${ANTHROPIC_BASE_URL:-}" ] && [ -n "${OD_CLAUDE_MODELS:-}" ]; then
  routes="${MMD_MODEL_ROUTES_FILE:-$HOME/.config/mms/model-routes.json}"
  mkdir -p "$(dirname "$routes")"
  node -e '
    const [file, base, list] = process.argv.slice(1);
    const routes = {};
    for (const id of list.split(",").map((s) => s.trim()).filter(Boolean)) {
      routes[id] = { primary: { anthropic_base_url: base } };
    }
    require("fs").writeFileSync(file, JSON.stringify({ routes }, null, 2) + "\n");
    console.log(`[entrypoint] claude model routes -> ${Object.keys(routes).join(", ")}`);
  ' "$routes" "$ANTHROPIC_BASE_URL" "$OD_CLAUDE_MODELS"
fi

exec "$@"
