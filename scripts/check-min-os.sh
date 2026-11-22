#!/usr/bin/env bash
# Fail when an export newer than the minimum Windows build is imported
# statically (the Windows analogue of jni's check-min-sdk.sh).
#   check-min-os.sh [--min N] [--windows]
# Floor: windows-target.toml min_build (default 17763 = Windows 10 1809).
# Host (always, part of scripts/ci.sh): Win32Tools --os-table lists every
# winmd P/Invoke with [SupportedOSPlatform] (+ every [since] override in a
# translation-config.toml). An export above the floor must not appear as
#   - a generated Sys extern bound to the export (`= "Name"`),
#   - a dllimport in a generated nogil.generated.c,
#   - a call in hand-written C glue, or a hand-written `extern "C" fn = "Name"`;
# such APIs must be bound lazily (generated lazy.generated.c, GetProcAddress).
# --windows (needs WIN32_SSH_HOST; ~2 min): SDK-header probe on the Windows
# host. Every statically bound Win32 API is preprocessed against its header at
# the floor's NTDDI_VERSION and at the newest; an API only the newest declares
# is above the floor even when winmd has no [SupportedOSPlatform]: add it to
# that package's [since] (the probe prints the line), regenerate.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

MIN=""
WINDOWS=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --min) MIN="$2"; shift 2 ;;
    --windows) WINDOWS=1; shift ;;
    -h|--help) sed -n '2,18p' "$0"; exit 0 ;;
    *) echo "check-min-os: unknown arg '$1'" >&2; exit 1 ;;
  esac
done
if [[ -z "${MIN}" ]]; then
  MIN="$(sed -n 's/^[[:space:]]*min_build[[:space:]]*=[[:space:]]*\([0-9][0-9]*\).*/\1/p' windows-target.toml 2>/dev/null | head -1)"
  MIN="${MIN:-17763}"
fi

TOOLS_EXE="_build/native/debug/build/Win32Tools/Win32Tools.exe"
moon build Win32Tools --target native --quiet
TABLE="$(mktemp -t win32-os-table.XXXXXX)"
trap 'rm -f "${TABLE}"' EXIT
"${TOOLS_EXE}" --os-table >"${TABLE}"

python3 - "${MIN}" "${TABLE}" <<'PY'
import glob, os, re, sys

floor, table = int(sys.argv[1]), sys.argv[2]
above = {}  # api -> (build, source)
for line in open(table):
    if line.startswith("#"):
        continue
    cols = line.rstrip("\n").split("\t")
    if len(cols) == 4 and int(cols[3]) > floor:
        above[cols[0]] = (int(cols[3]), "winmd " + cols[2])
for cfg in sorted(glob.glob("*/translation-config.toml")):
    section = ""
    for raw in open(cfg):
        s = raw.split("#", 1)[0].strip()
        if s.startswith("[") and s.endswith("]"):
            section = s[1:-1]
        elif section == "since" and "=" in s:
            k, v = (x.strip().strip('"') for x in s.split("=", 1))
            if v.isdigit() and int(v) > floor:
                above[k] = (int(v), cfg + " [since]")

bad = []
def flag(where, api):
    b, src = above[api]
    bad.append(f"{where}: {api} (build {b}, {src}) is imported statically")

statics = 0
for f in sorted(glob.glob("generated/*/*.generated.mbt")):
    for n, line in enumerate(open(f), 1):
        m = re.match(r'(?:pub )?extern "C" fn \w+\(.*= "([A-Za-z_]\w*)"\s*$', line)
        if m and not m.group(1).startswith("win32_"):
            statics += 1
            if m.group(1) in above:
                flag(f"{f}:{n}", m.group(1))
for f in sorted(glob.glob("generated/*/nogil.generated.c")):
    for n, line in enumerate(open(f), 1):
        m = re.match(r'__declspec\(dllimport\) .*?(\w+)\(', line)
        if m and m.group(1) in above:
            flag(f"{f}:{n}", m.group(1))

def strip_c(text):
    text = re.sub(r"/\*.*?\*/", " ", text, flags=re.S)
    text = re.sub(r"//[^\n]*", " ", text)
    return re.sub(r'"(?:\\.|[^"\\])*"', '""', text)

glue = 0
for f in sorted(glob.glob("*/*.c") + glob.glob("*/*.h") + glob.glob("examples/*/*.c") + glob.glob("examples/smoke/*/*.c")):
    if os.path.islink(f) or f.startswith(("generated/", "_build/", "_release/", "spikes/", "Win32Tools/")):
        continue
    glue += 1
    body = strip_c(open(f, encoding="utf-8", errors="replace").read())
    for api in re.findall(r"\b([A-Za-z_]\w*)\s*\(", body):
        if api in above:
            flag(f, api)
for f in sorted(glob.glob("*/*.mbt") + glob.glob("examples/*/*.mbt") + glob.glob("examples/smoke/*/*.mbt")):
    if f.endswith(".generated.mbt") or os.path.islink(f):
        continue
    for n, line in enumerate(open(f, encoding="utf-8"), 1):
        m = re.search(r'extern "C" fn \w+\(.*= "([A-Za-z_]\w*)"', line)
        if m and m.group(1) in above:
            flag(f"{f}:{n}", m.group(1))

lazy = sorted({m for f in glob.glob("generated/*/lazy.generated.c")
               for m in re.findall(r"^// (\w+) \(dll:", open(f).read(), re.M)})
if bad:
    print(f"check-min-os: exports above the floor (build {floor}) imported statically:", file=sys.stderr)
    for b in sorted(set(bad)):
        print("  " + b, file=sys.stderr)
    print("  fix: regenerate (Win32Tools binds them lazily) or add them to the package's [since]", file=sys.stderr)
    sys.exit(1)
print(f"check-min-os: ok, floor build {floor}: {statics} static Sys imports and {glue} C glue files "
      f"clear of {len(above)} known newer exports; {len(lazy)} bound lazily ({', '.join(lazy)})")
PY

if [[ "${WINDOWS}" -eq 0 ]]; then
  exit 0
fi

: "${WIN32_SSH_HOST:?--windows needs WIN32_SSH_HOST}"
RDIR="${WIN32_MIN_OS_REMOTE_DIR:-C:\\Users\\Public\\mbt-min-os-probe}"
VCVARS="${WIN32_VCVARS:-C:\\Program Files (x86)\\Microsoft Visual Studio\\2022\\BuildTools\\VC\\Auxiliary\\Build\\vcvars64.bat}"
NTDDI="$(sed -n 's/^#define NTDDI_VERSION \(0x[0-9A-Fa-f]*\).*/\1/p' generated/Win32Runtime/win32_target.generated.h)"
LIST="$(mktemp -t win32-min-os-list.XXXXXX)"
OUT="$(mktemp -t win32-min-os-out.XXXXXX)"
trap 'rm -f "${TABLE}" "${LIST}" "${OUT}"' EXIT
# Statically bound Win32 APIs per package (Sys externs + nogil trampolines).
for d in generated/*/; do
  p="$(basename "${d}")"
  [[ "${p}" == Windows_* || "${p}" == Win32Runtime ]] && continue
  apis="$( { grep -hoE '^pub extern "C" fn [a-z0-9_]+\(.*= "[A-Za-z_][A-Za-z0-9_]*"$' "${d}"*.generated.mbt 2>/dev/null \
              | grep -oE '"[A-Za-z_][A-Za-z0-9_]*"$' | tr -d '"' | grep -v '^win32_' || true
            grep -hoE '^// [A-Za-z_][A-Za-z0-9_]* \(dll:' "${d}"nogil.generated.c 2>/dev/null | cut -d' ' -f2 || true
          } | sort -u | tr '\n' ',')"
  [[ -n "${apis}" ]] && echo "${p} ${apis}"
done >"${LIST}"
SSH=(ssh -o BatchMode=yes -o StrictHostKeyChecking=no)
SCP=(scp -q -o BatchMode=yes -o StrictHostKeyChecking=no)
RPOSIX="${RDIR//\\//}"
"${SSH[@]}" "${WIN32_SSH_HOST}" "mkdir ${RDIR} 2>nul & exit 0" >/dev/null 2>&1
"${SCP[@]}" scripts/min-os-probe.mjs "${WIN32_SSH_HOST}:${RPOSIX}/min-os-probe.mjs"
"${SCP[@]}" "${LIST}" "${WIN32_SSH_HOST}:${RPOSIX}/list.txt"
echo "==> SDK header probe on ${WIN32_SSH_HOST} (floor NTDDI_VERSION ${NTDDI}; $(wc -l <"${LIST}" | tr -d ' ') packages)"
"${SSH[@]}" "${WIN32_SSH_HOST}" "call \"${VCVARS}\" >nul && cd /d ${RDIR} && node min-os-probe.mjs list.txt ${NTDDI}" 2>/dev/null | tr -d '\r' >"${OUT}"
grep -E '^(SKIP|SUMMARY)' "${OUT}" || true
if grep -q '^ABOVE' "${OUT}"; then
  echo "check-min-os: statically bound APIs the SDK headers declare only above the floor:" >&2
  grep '^ABOVE' "${OUT}" | sed 's/^ABOVE /  /' >&2
  echo "  fix: add each to <Pkg>/translation-config.toml [since] (line shown), regenerate" >&2
  exit 1
fi
grep -q '^SUMMARY' "${OUT}" || { echo "check-min-os: header probe produced no summary" >&2; exit 1; }
echo "check-min-os: header probe ok"
