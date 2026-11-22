// Header probe for scripts/check-min-os.sh --windows (runs on the Windows host
// inside a vcvars64 environment). For every "Pkg Api1,Api2,..." line of the
// list file it preprocesses <winsock2.h> + <windows.h> + <pkg>.h twice with
// cl /EP: at the floor (NTDDI_VERSION from argv) and at the SDK default
// (newest). An API declared at the newest level but not at the floor is newer
// than the floor according to the SDK headers' NTDDI_VERSION / _WIN32_WINNT
// guards. Prints "ABOVE <Pkg> <Api>", "SKIP <Pkg> <reason>" and a summary.
//   node min-os-probe.mjs <list.txt> <ntddi-hex>
import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { join } from "node:path";
import { tmpdir } from "node:os";

const [listPath, ntddi] = process.argv.slice(2);
const work = join(tmpdir(), "mbt-min-os-probe");
mkdirSync(work, { recursive: true });

function preprocess(header, defines) {
  const src = join(work, "probe.cpp");
  writeFileSync(src, `#include <winsock2.h>\n#include <windows.h>\n#include <${header}>\n`);
  try {
    return execFileSync("cl", ["/nologo", "/EP", "/TP", ...defines, src], {
      encoding: "utf8",
      maxBuffer: 512 * 1024 * 1024,
      stdio: ["ignore", "pipe", "pipe"],
    });
  } catch (e) {
    return null;
  }
}

function declared(text, api) {
  return new RegExp("\\b" + api + "\\s*\\(").test(text);
}

const floor = ["/DNTDDI_VERSION=" + ntddi, "/D_WIN32_WINNT=0x0A00", "/DWINVER=0x0A00"];
// NTDDI_WIN10_* levels above RS5 and the first build of each (sdkddkver.h).
const LEVELS = [
  [0x0A000007, "19H1", 18362], [0x0A000008, "VB", 19041], [0x0A000009, "MN", 19042],
  [0x0A00000A, "FE", 20348], [0x0A00000B, "CO", 22000], [0x0A00000C, "NI", 22621],
  [0x0A00000D, "CU", 22631], [0x0A00000E, "ZN", 22631], [0x0A00000F, "GA", 26100],
  [0x0A000010, "GE", 26100],
];
function introduced(header, api) {
  for (const [v, name, build] of LEVELS) {
    if (v <= parseInt(ntddi, 16)) continue;
    const text = preprocess(header, ["/DNTDDI_VERSION=0x" + v.toString(16).toUpperCase(), "/D_WIN32_WINNT=0x0A00"]);
    if (text !== null && declared(text, api)) return `NTDDI_WIN10_${name}: [since] ${api} = ${build}`;
  }
  return "level unknown";
}
let checked = 0, above = 0, skipped = 0, unknown = 0;
for (const line of readFileSync(listPath, "utf8").split(/\r?\n/)) {
  const [pkg, csv] = line.trim().split(/\s+/);
  if (!pkg || !csv) continue;
  const apis = csv.split(",").filter(Boolean);
  const header = pkg.toLowerCase() + ".h";
  const newest = preprocess(header, []);
  if (newest === null) { console.log(`SKIP ${pkg} ${header} does not preprocess`); skipped++; continue; }
  const atFloor = preprocess(header, floor);
  if (atFloor === null) { console.log(`SKIP ${pkg} ${header} fails at the floor`); skipped++; continue; }
  for (const api of apis) {
    if (!declared(newest, api)) { unknown++; continue; }
    checked++;
    if (!declared(atFloor, api)) { console.log(`ABOVE ${pkg} ${api} (${introduced(header, api)})`); above++; }
  }
}
console.log(`SUMMARY checked=${checked} above=${above} not-in-header=${unknown} skipped-packages=${skipped}`);