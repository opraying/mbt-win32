#!/usr/bin/env bash
# Sync tier-1 packages + examples to a remote Windows MSVC host over SSH
# and run Win32Runtime tests + smoke examples.
#
# Env:
#   WIN32_SSH_HOST   (required: user@host)
#   WIN32_SSH_PASS   (optional; uses sshpass if set)
#   WIN32_REMOTE_DIR (required: Windows directory, no trailing slash)
#   WIN32_VCVARS     (default: C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat)
#   WIN32_EXTRA_PKGS (optional; extra package dirs to sync beyond the auto-computed import closure)
#
# Usage:
#   ./scripts/win-remote.sh                         # full suite (DEFAULT_STEPS)
#   ./scripts/win-remote.sh examples/system_smoke   # only the given steps
#   ./scripts/win-remote.sh test:Win32Runtime examples/hello
# A step is either `test:<Pkg>` (moon test -p opraying/win32/<Pkg>) or an example dir
# (moon run <dir>). Parallel agents MUST use distinct WIN32_REMOTE_DIR values;
# the upload tarball name is derived from it so concurrent runs never collide.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

: "${WIN32_SSH_HOST:?set WIN32_SSH_HOST to user@host}"
: "${WIN32_REMOTE_DIR:?set WIN32_REMOTE_DIR to a Windows directory}"
HOST="${WIN32_SSH_HOST}"
RDIR="${WIN32_REMOTE_DIR}"
VCVARS="${WIN32_VCVARS:-C:\\Program Files (x86)\\Microsoft Visual Studio\\2022\\BuildTools\\VC\\Auxiliary\\Build\\vcvars64.bat}"

SSH_CMD=(ssh -o StrictHostKeyChecking=no)
SCP_CMD=(scp -o StrictHostKeyChecking=no)
if [[ -n "${WIN32_SSH_PASS:-}" ]]; then
  SSH_CMD=(sshpass -p "${WIN32_SSH_PASS}" "${SSH_CMD[@]}")
  SCP_CMD=(sshpass -p "${WIN32_SSH_PASS}" "${SCP_CMD[@]}")
fi

# Sync set = transitive closure of opraying/win32/* imports reachable from examples/ and
# the unit-tested packages, plus their generated/<Pkg>/link.json (prebuild input).
CLOSURE=()
while IFS= read -r line; do CLOSURE+=("${line}"); done < <(python3 - <<'PY'
import glob, os, re
todo = [os.path.dirname(p) for p in glob.glob("examples/*/moon.pkg") + glob.glob("examples/smoke/*/moon.pkg")] + ["Win32Runtime", "Winsock2", "WinRT", "Winhttp", "Win32Async", "Foundation", "Winsqlite", "Dwmapi", "D2d1", "Dwrite", "Winuser", "Shellapi", "Audioclient", "D3d12", "Windows_Storage_Streams"]
seen, pkgs = set(), set()
while todo:
    d = todo.pop()
    if d in seen or not os.path.isfile(f"{d}/moon.pkg"):
        continue
    seen.add(d)
    if not d.startswith("examples/"):
        pkgs.add(d)
    for dep in re.findall(r'"opraying/win32/([A-Za-z0-9_]+)"', open(f"{d}/moon.pkg").read()):
        todo.append(dep)
for p in sorted(pkgs):
    print(p)
    if os.path.isfile(f"generated/{p}/link.json"):
        print(f"generated/{p}/link.json")
PY
)
PKGS=(moon.mod examples scripts "${CLOSURE[@]}")
if [[ -n "${WIN32_EXTRA_PKGS:-}" ]]; then
  for p in ${WIN32_EXTRA_PKGS}; do
    PKGS+=("${p}")
    [[ -f "generated/${p}/link.json" ]] && PKGS+=("generated/${p}/link.json")
  done
fi

DEFAULT_STEPS=(
  test:Win32Runtime test:Winsock2 test:WinRT test:Winhttp test:Win32Async test:Winsqlite test:Dwmapi
  test:D2d1 test:Dwrite test:Winuser test:Shellapi test:Audioclient test:D3d12
  test:Windows_Storage_Streams
  examples/hello examples/counter examples/habits examples/showcase
  examples/d2d_offscreen examples/d2d_png_demo examples/runtime_bench examples/stress_win_e2e
  examples/smoke/typed_smoke examples/smoke/error_smoke examples/smoke/ptr_smoke
  examples/smoke/file_smoke examples/smoke/runtime_smoke examples/smoke/window_smoke
  examples/smoke/com_smoke examples/smoke/winrt_smoke examples/smoke/gfx_smoke
  examples/smoke/d3d12_smoke examples/smoke/desktop_smoke examples/smoke/net_smoke
  examples/smoke/system_smoke examples/smoke/iocp_smoke
  examples/smoke/callback_smoke examples/smoke/com_abi_smoke examples/smoke/winui_smoke
  examples/smoke/threadpool_smoke examples/smoke/shell_smoke
  examples/smoke/audio_smoke examples/smoke/winrt_async_smoke examples/smoke/nogil_smoke
  examples/smoke/audio_capture_smoke examples/smoke/procinfo_smoke examples/smoke/winrt_coll_smoke
  examples/smoke/winrt_gen_smoke examples/smoke/winrt_ns_smoke examples/smoke/winrt_enum_async_smoke
  examples/smoke/winrt_await_smoke examples/smoke/winrt_impl_smoke
  examples/smoke/min_os_smoke examples/smoke/gdi_smoke
  examples/smoke/security_smoke examples/smoke/gil_scope_smoke
  examples/smoke/admin_smoke examples/smoke/http_smoke
)
if [[ $# -gt 0 ]]; then STEPS=("$@"); else STEPS=("${DEFAULT_STEPS[@]}"); fi

RUN_CMDS=""
for st in "${STEPS[@]}"; do
  if [[ "${st}" == test:* ]]; then
    pkg="${st#test:}"
    RUN_CMDS+=" && echo === TEST ${pkg} === && moon test -p opraying/win32/${pkg} --target native"
  else
    RUN_CMDS+=" && echo === RUN ${st} === && moon run ${st} --target native"
  fi
done

RNAME="${RDIR##*\\}"
RPARENT="${RDIR%\\*}"
RTGZ_WIN="${RPARENT}\\${RNAME}.tgz"
RTGZ_POSIX="${RTGZ_WIN//\\//}"

TMP_TGZ="$(mktemp -t mbt-win-sync.XXXXXX.tgz)"
trap 'rm -f "${TMP_TGZ}"' EXIT

echo "==> Packing dereferenced tree for Windows (${#PKGS[@]} entries)"
tar -chzf "${TMP_TGZ}" "${PKGS[@]}"

echo "==> Uploading to ${HOST}"
"${SCP_CMD[@]}" "${TMP_TGZ}" "${HOST}:${RTGZ_POSIX}"

LOG="$(mktemp -t mbt-win-run.XXXXXX.log)"
trap 'rm -f "${TMP_TGZ}" "${LOG}"' EXIT

echo "==> Running MSVC test & smoke suite on ${HOST}"
set +e
"${SSH_CMD[@]}" "${HOST}" \
  "set \"WIN32_SMOKE=1\" && rmdir /s /q ${RDIR} 2>nul & mkdir ${RDIR} && tar -xzf ${RTGZ_WIN} -C ${RDIR} && call \"${VCVARS}\" >nul && cd /d ${RDIR}${RUN_CMDS}" 2>&1 | tee "${LOG}"
rc=${PIPESTATUS[0]}
set -e

# 0-warning gate on Windows (set WIN32_ALLOW_WARN=1 to only report).
nwarn="$(grep -c '^Warning:' "${LOG}" || true)"
echo "==> windows exit=${rc} warnings=${nwarn}"
if [[ "${rc}" -ne 0 ]]; then exit "${rc}"; fi
if [[ "${nwarn}" -gt 0 && -z "${WIN32_ALLOW_WARN:-}" ]]; then
  grep -A6 '^Warning:' "${LOG}" | grep -E 'Warning \(|─\[' | sort -u
  exit 3
fi