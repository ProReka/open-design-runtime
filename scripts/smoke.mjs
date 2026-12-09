#!/usr/bin/env node
// Smoke test: every tool agents rely on is present. Runs inside the built image.
import { execFileSync } from "node:child_process";
import { accessSync, constants, readdirSync, readFileSync } from "node:fs";

const checks = [
  ["node", ["--version"]],
  ["bash", ["--version"]],
  ["git", ["--version"]],
  ["curl", ["--version"]],
  ["jq", ["--version"]],
  ["ffmpeg", ["-version"]],
  ["ffprobe", ["-version"]],
  ["chromium-browser", ["--version"]],
  ["python3", ["--version"]],
  ["claude", ["--version"]],
  ["vela", ["--version"]],
  ["opencode", ["--version"]],
  ["yt-dlp", ["--version"]],
  ["zip", ["-v"]],
  ["unzip", ["-v"]],
  ["uv", ["--version"]],
];

let failed = 0;
for (const [cmd, args] of checks) {
  try {
    const out = execFileSync(cmd, args, { encoding: "utf8", stdio: ["ignore", "pipe", "pipe"], timeout: 30000 });
    console.log(`ok  ${cmd}\t${out.split("\n")[0].trim()}`);
  } catch (e) {
    console.error(`FAIL ${cmd}: ${e.message}`);
    failed++;
  }
}

// Python modules used by skills.
const py = `import PIL,numpy,scipy,lxml,pptx; print("py-modules ok")`;
try {
  console.log(execFileSync("python3", ["-c", py], { encoding: "utf8", stdio: ["ignore", "pipe", "pipe"] }).trim());
} catch (e) {
  console.error(`FAIL python modules: ${e.stderr || e.message}`);
  failed++;
}

// Chromium binary path matches env (HyperFrames render).
const browser = process.env.HYPERFRAMES_BROWSER_PATH || "/usr/bin/chromium-browser";
try {
  accessSync(browser, constants.X_OK);
  console.log(`ok  HYPERFRAMES_BROWSER_PATH ${browser}`);
} catch {
  console.error(`FAIL HYPERFRAMES_BROWSER_PATH not executable: ${browser}`);
  failed++;
}

// Hyperframes composition docs restored (upstream strips them).
const hfRoot = "/app/apps/daemon/node_modules/.pnpm";
let docFound = false;
try {
  for (const name of readdirSync(hfRoot)) {
    if (!name.startsWith("hyperframes@")) continue;
    const dir = `${hfRoot}/${name}/node_modules/hyperframes/dist/docs`;
    try {
      const files = readdirSync(dir);
      const gsap = readFileSync(`${dir}/gsap.md`, "utf8");
      if (files.includes("compositions.md") && gsap.includes("__timelines")) {
        docFound = true;
        console.log(`ok  hyperframes docs ${dir} (${files.length} files)`);
      }
    } catch {}
  }
} catch (e) {
  console.error(`FAIL hyperframes docs scan: ${e.message}`);
}
if (!docFound) { console.error("FAIL hyperframes composition docs missing/broken"); failed++; }

// ffmpeg can encode (libx264) — required for video export.
try {
  execFileSync("ffmpeg", ["-hide_banner", "-loglevel", "error", "-f", "lavfi", "-i", "color=c=black:s=64x64:d=0.1", "-frames:v", "1", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-y", "/tmp/smoke.mp4"], { stdio: ["ignore", "pipe", "pipe"], timeout: 30000 });
  console.log("ok  ffmpeg encodes h264");
} catch (e) {
  console.error(`FAIL ffmpeg encode: ${e.stderr || e.message}`);
  failed++;
}

if (failed) {
  console.error(`\n${failed} check(s) failed`);
  process.exit(1);
}
console.log("\nsmoke: all checks passed");
