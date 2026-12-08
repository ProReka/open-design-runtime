#!/usr/bin/env bash
# End-to-end video check: render a 1s HyperFrames composition to MP4 with the
# pinned CLI Open Design ships, using the image's Chromium + ffmpeg.
set -euo pipefail

cli="$(ls -d /app/apps/daemon/node_modules/.pnpm/hyperframes@*/node_modules/hyperframes/dist/cli.js | head -1)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

cat > "$work/index.html" <<'HTML'
<!doctype html>
<html lang="en">
  <head>
    <meta charset="UTF-8" />
    <script src="https://cdn.jsdelivr.net/npm/gsap@3.14.2/dist/gsap.min.js"></script>
    <style>html,body{margin:0;width:320px;height:180px;background:#111;color:#fff;font-family:sans-serif}</style>
  </head>
  <body>
    <div id="root" data-composition-id="main" data-start="0" data-duration="1" data-width="320" data-height="180">
      <h1 id="title" style="opacity:0">Open Design 日本 🎬</h1>
    </div>
    <script>
      window.__timelines = window.__timelines || {};
      const tl = gsap.timeline({ paused: true });
      tl.to("#title", { opacity: 1, duration: 0.5 }, 0);
      window.__timelines["main"] = tl;
    </script>
  </body>
</html>
HTML

node "$cli" render "$work" --output "$work/out.mp4" --workers 1 --quality draft
ffprobe -v error -show_entries stream=codec_name,width,height -of csv=p=0 "$work/out.mp4"
test -s "$work/out.mp4"
echo "render-test: ok ($(stat -c %s "$work/out.mp4") bytes)"
