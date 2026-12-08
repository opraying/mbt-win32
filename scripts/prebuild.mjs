// Emit per-package link flags for MoonBit prebuild (objc2 scripts/prebuild.mjs analogue).
// Uses Node.js (.mjs) so it works out-of-the-box on Windows without requiring Python.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const backend = process.env.MOON_BACKEND || "native";
if (backend !== "native" && backend !== "llvm") {
  console.log(JSON.stringify({ vars: { WIN32_TARGET: "host" }, link_configs: [] }));
  process.exit(0);
}

const mbtTarget = (process.env.MBT_TARGET || "").toLowerCase();
if (mbtTarget && !mbtTarget.startsWith("win")) {
  // Cross-compiling for a non-Windows target: return silently without link_configs.
  console.log(
    JSON.stringify({
      vars: { WIN32_TARGET: "host", WIN32_HOST: process.platform },
      link_configs: [],
    }),
  );
  process.exit(0);
}

const isWinMbt = mbtTarget.startsWith("win");
const win32Target =
  process.env.WIN32_TARGET || (isWinMbt || process.platform === "win32" ? "windows" : "host");
if (win32Target !== "windows") {
  console.log(
    JSON.stringify({
      vars: { WIN32_TARGET: win32Target, WIN32_HOST: process.platform },
      link_configs: [],
    }),
  );
  process.exit(0);
}

// Keep default link_configs in foo.lib format so lld-link + xwin / MSVC consumers
// match COFF .lib flags; only emit -lfoo when WIN32_LINK_GNU=1 is explicitly set.
const useGnuLink = process.env.WIN32_LINK_GNU === "1";

function formatLib(lib) {
  if (!useGnuLink) return lib;
  if (lib.startsWith("-l")) return lib;
  if (lib.toLowerCase().endsWith(".lib")) {
    return "-l" + lib.slice(0, -4).toLowerCase();
  }
  return lib;
}

// Resolve the opraying/win32 module root relative to this script (not process.cwd()),
// so external consumers depending on `opraying/win32` via moon.work / path deps
// still locate `generated/*/link.json` reliably.
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
let modName = "opraying/win32";
try {
  const modText = fs.readFileSync(path.join(root, "moon.mod"), "utf8");
  const m = modText.match(/name\s*=\s*"([^"]+)"/);
  if (m) modName = m[1];
} catch {
  // fallback to "opraying/win32"
}

const gen = path.join(root, "generated");
const link_configs = [];

const runtimeLibs = ["ole32.lib", "oleaut32.lib", "user32.lib", "gdi32.lib", "advapi32.lib"].map(formatLib);
link_configs.push({
  package: `${modName}/Win32Runtime`,
  link_flags: runtimeLibs.join(" "),
});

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
      const extra = libs.filter((x) => x.toLowerCase() !== "kernel32.lib").map(formatLib);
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
