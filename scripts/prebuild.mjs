// Emit per-package MSVC link flags for MoonBit prebuild (objc2 scripts/prebuild.py analogue).
// Uses Node.js (.mjs) so it works out-of-the-box on Windows without requiring Python.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const backend = process.env.MOON_BACKEND || "native";
if (backend !== "native" && backend !== "llvm") {
  console.log(JSON.stringify({ vars: { WIN32_TARGET: "host" } }));
  process.exit(0);
}

const mbtTarget = (process.env.MBT_TARGET || "").toLowerCase();
if (mbtTarget && !mbtTarget.startsWith("win")) {
  // Cross-compiling for a non-Windows target: return silently without link_configs.
  console.log(JSON.stringify({ vars: { WIN32_TARGET: "host", WIN32_HOST: process.platform } }));
  process.exit(0);
}

const win32Target = process.env.WIN32_TARGET || (process.platform === "win32" ? "windows" : "host");
if (win32Target !== "windows") {
  console.log(JSON.stringify({ vars: { WIN32_TARGET: win32Target, WIN32_HOST: process.platform } }));
  process.exit(0);
}

// Resolve the opraying/win32 module root relative to this script (not process.cwd()),
// so external consumers depending on `opraying/win32` via moon.work / path deps
// still locate `generated/*/link.json` reliably.
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const gen = path.join(root, "generated");
const link_configs = [];

if (fs.existsSync(gen)) {
  const entries = fs
    .readdirSync(gen, { withFileTypes: true })
    .filter((entry) => entry.isDirectory())
    .sort((a, b) => a.name.localeCompare(b.name));
  for (const entry of entries) {
    const linkPath = path.join(gen, entry.name, "link.json");
    if (!fs.existsSync(linkPath)) continue;
    try {
      const doc = JSON.parse(fs.readFileSync(linkPath, "utf8"));
      const pkg = doc.package;
      const libs = Array.isArray(doc.msvc_libs) ? doc.msvc_libs : [];
      const extra = libs.filter((x) => x.toLowerCase() !== "kernel32.lib");
      if (pkg && extra.length > 0) {
        link_configs.push({ package: pkg, link_flags: extra.join(" ") });
      }
    } catch {
      // ignore malformed manifest
    }
  }
}

console.log(
  JSON.stringify({
    vars: {
      WIN32_TARGET: win32Target,
      WIN32_HOST: process.platform === "win32" ? "windows" : process.platform,
    },
    link_configs,
  }),
);
