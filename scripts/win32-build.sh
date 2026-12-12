#!/usr/bin/env bash
# Unified generate / build front end (objc2-build.sh analogue).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

TOOLS_EXE="${ROOT}/_build/native/debug/build/Win32Tools/Win32Tools.exe"

usage() {
  cat <<'USAGE'
Usage:
  ./scripts/win32-build.sh generate [Pkg ...] [--with-deps] [-j N|--jobs N] [--force]
  ./scripts/win32-build.sh check    [Pkg ...]
  ./scripts/win32-build.sh check-abi
  ./scripts/win32-build.sh test     [Pkg ...]
  ./scripts/win32-build.sh build    <path>
  ./scripts/win32-build.sh run      <path>
  ./scripts/win32-build.sh cross-build [--arch x86_64|aarch64] [Pkg]
  ./scripts/win32-build.sh pack     [--generate] [--check] [-j N]
  ./scripts/win32-build.sh publish-check

Commands:
  generate  — Run Win32Tools to emit generated/<Pkg>/*.generated.mbt and symlinks.
              With Pkg: only those packages; --with-deps adds [required-crates].
              With no Pkg: all configured packages (defaults to -j 8 waves).
              With --force: ignore _cache/emit-stamps/ for the selected packages.
  check     — Run ONE `moon check --deny-warn --warn-list -29 --target native`
              (whole module when no Pkg given, or named Pkg ... in one process).
  check-abi — Run C extern ABI linter (`node scripts/check-c-extern-abi.mjs`).
  test      — Run host unit tests across all default host-tested packages
              (or named Pkg ...).
  build/run — moon build/run --target native (on Windows: use vcvars64 first).
  cross-build — Cross-compile a Windows PE32+ executable on macOS via zig cc.
  pack      — Stage consumer SDK tarball under _release/ via scripts/pack-sdk.sh.
  publish-check — Tree + 0-warning check + stubs present + .moonignore dry run.

See BUILD.md for timings and caches.
USAGE
}

CHECK_FLAGS=(--deny-warn --warn-list -29)
DEFAULT_TEST_PKGS=(Win32Tools Win32Runtime Winsock2 WinRT Winhttp Win32Async Winsqlite Dwmapi D2d1 Dwrite Winuser Shellapi Audioclient D3d12 Windows_Storage_Streams Threadpoolapiset Synchapi Consoleapi WebView2 Icu Bcrypt Combaseapi Commdlg DirectComposition Dpapi Dxgi Fileapi Libloaderapi Ole Processthreadsapi Shobjidl_core Sysinfoapi Wincodec Wincred Windows_Storage Winnls Winreg)

strip_pkg_prefix() {
  local p="$1"
  p="${p#opraying/win32/}"
  p="${p#win32/}"
  echo "${p}"
}

ensure_winmd() {
  local winmd="_cache/Windows.Win32.winmd"
  if [[ -f "$winmd" ]]; then
    return 0
  fi
  mkdir -p _cache
  echo "fetching Windows.Win32.winmd from NuGet…"
  local idx ver url tmp
  idx="$(curl -fsSL https://api.nuget.org/v3-flatcontainer/microsoft.windows.sdk.win32metadata/index.json)"
  ver="$(python3 -c 'import json,sys; print(json.load(sys.stdin)["versions"][-1])' <<<"$idx")"
  url="https://api.nuget.org/v3-flatcontainer/microsoft.windows.sdk.win32metadata/${ver}/microsoft.windows.sdk.win32metadata.${ver}.nupkg"
  tmp="$(mktemp)"
  curl -fsSL "$url" -o "$tmp"
  unzip -p "$tmp" Windows.Win32.winmd >"$winmd"
  rm -f "$tmp"
  echo "saved $winmd"
}

ensure_docs() {
  if [[ -f _cache/win32-docs.tsv ]]; then
    return 0
  fi
  ./scripts/fetch-api-docs.sh --win32
}

ensure_tools_exe() {
  echo "==> Building Win32Tools"
  moon build Win32Tools --target native --quiet
  if [[ ! -x "${TOOLS_EXE}" ]]; then
    echo "error: Win32Tools exe missing at ${TOOLS_EXE}" >&2
    exit 1
  fi
}

# Parallel generate: topo waves from --print-waves, then ≤N batches per wave
# against the already-built Win32Tools.exe (avoids recompiling / moon run races).
run_generate_parallel() {
  local jobs="$1"
  shift
  local with_deps="$1"
  shift
  local -a pkgs=("$@")

  ensure_tools_exe

  local -a wave_args=(--print-waves)
  if [[ "${with_deps}" -eq 1 ]]; then
    wave_args+=(--with-deps)
  fi
  if [[ ${#pkgs[@]} -gt 0 ]]; then
    wave_args+=("${pkgs[@]}")
  fi

  local waves_file
  waves_file="$(mktemp -t win32-waves.XXXXXX)"
  echo "==> Parallel generate jobs=${jobs}"
  echo "==> Dependency waves"
  "${TOOLS_EXE}" "${wave_args[@]}" | tee "${waves_file}"

  local wave_i=0
  local fails=0
  while IFS= read -r line; do
    [[ "${line}" == wave*:* ]] || continue
    local pkgs_csv="${line#*:}"
    [[ -n "${pkgs_csv}" ]] || continue
    echo "==> Wave ${wave_i}: ${pkgs_csv}"

    local -a wave_pkgs=()
    IFS=',' read -r -a wave_pkgs <<< "${pkgs_csv}"
    local n="${#wave_pkgs[@]}"
    if [[ "${n}" -eq 0 ]]; then
      wave_i=$((wave_i + 1))
      continue
    fi

    # Batch into ${jobs} exe processes (startup dominates per-pkg, like objc2).
    local chunk=$(( (n + jobs - 1) / jobs ))
    [[ "${chunk}" -lt 1 ]] && chunk=1
    local pids=()
    local start=0
    while [[ "${start}" -lt "${n}" ]]; do
      local end=$((start + chunk))
      [[ "${end}" -gt "${n}" ]] && end="${n}"
      local -a batch=()
      local i
      for ((i=start; i<end; i++)); do
        batch+=("${wave_pkgs[i]}")
      done
      echo "    batch: ${batch[*]}"
      "${TOOLS_EXE}" generate "${batch[@]}" &
      pids+=("$!")
      start="${end}"
    done
    local pid
    for pid in "${pids[@]}"; do
      if ! wait "${pid}"; then
        fails=$((fails + 1))
      fi
    done
    wave_i=$((wave_i + 1))
  done < "${waves_file}"
  rm -f "${waves_file}"

  if [[ "${fails}" -ne 0 ]]; then
    echo "error: ${fails} parallel wave(s) reported failures" >&2
    exit 1
  fi
}

if [[ $# -eq 0 ]]; then
  usage
  exit 1
fi

CMD="$1"
shift

case "$CMD" in
  generate)
    ensure_winmd
    ensure_docs
    JOBS="${WIN32_GEN_JOBS:-}"
    WITH_DEPS=0
    WITH_INFERRED=0
    FORCE=0
    PKGS=()
    while [[ $# -gt 0 ]]; do
      case "$1" in
        -j|--jobs)
          if [[ $# -lt 2 ]]; then
            echo "error: $1 requires an integer" >&2
            exit 1
          fi
          JOBS="$2"
          shift 2
          ;;
        -j*)
          JOBS="${1#-j}"
          shift
          ;;
        --jobs=*)
          JOBS="${1#--jobs=}"
          shift
          ;;
        --with-deps)
          WITH_DEPS=1
          shift
          ;;
        --with-inferred-deps)
          WITH_INFERRED=1
          shift
          ;;
        --force)
          FORCE=1
          shift
          ;;
        --help|-h)
          usage
          exit 0
          ;;
        -*)
          echo "error: unknown flag $1" >&2
          usage
          exit 1
          ;;
        *)
          PKGS+=("$(strip_pkg_prefix "$1")")
          shift
          ;;
      esac
    done
    if [[ -z "${JOBS}" ]]; then
      if [[ ${#PKGS[@]} -eq 0 ]]; then
        JOBS=8
      else
        JOBS=1
      fi
    fi
    if ! [[ "${JOBS}" =~ ^[0-9]+$ ]]; then
      echo "error: jobs must be a non-negative integer (got: ${JOBS})" >&2
      exit 1
    fi
    if [[ "${FORCE}" -eq 1 ]]; then
      if [[ ${#PKGS[@]} -eq 0 || "${WITH_DEPS}" -eq 1 || "${WITH_INFERRED}" -eq 1 ]]; then
        rm -f _cache/emit-stamps/*.stamp
      else
        for p in "${PKGS[@]}"; do
          rm -f "_cache/emit-stamps/${p}.stamp"
        done
      fi
    fi
    if [[ "${JOBS}" -gt 1 ]]; then
      run_generate_parallel "${JOBS}" "${WITH_DEPS}" "${PKGS[@]+"${PKGS[@]}"}"
    else
      args=()
      if [[ ${#PKGS[@]} -gt 0 ]]; then
        args+=("${PKGS[@]}")
      fi
      if [[ "${WITH_DEPS}" -eq 1 ]]; then
        args+=(--with-deps)
      fi
      if [[ "${WITH_INFERRED}" -eq 1 ]]; then
        args+=(--with-inferred-deps)
      fi
      moon run Win32Tools --target native -- generate ${args[@]+"${args[@]}"}
    fi
    # moon is layout-sensitive: the formatter's output is the canonical form.
    # Normalise everything the generator wrote (moon.pkg files and
    # generated/**/*.generated.mbt) with moonfmt.
    ./scripts/check-fmt.sh write >/dev/null
    ;;
  check)
    PKGS=()
    for a in "$@"; do
      case "$a" in
        --help|-h) usage; exit 0 ;;
        *) PKGS+=("$(strip_pkg_prefix "$a")") ;;
      esac
    done
    if [[ ${#PKGS[@]} -eq 0 ]]; then
      moon check "${CHECK_FLAGS[@]}" --target native
    else
      moon check "${CHECK_FLAGS[@]}" --target native "${PKGS[@]}"
    fi
    ;;
  check-abi)
    node ./scripts/check-c-extern-abi.mjs "$@"
    ;;
  test)
    PKGS=()
    for a in "$@"; do
      case "$a" in
        --help|-h) usage; exit 0 ;;
        *) PKGS+=("$(strip_pkg_prefix "$a")") ;;
      esac
    done
    if [[ ${#PKGS[@]} -eq 0 ]]; then
      PKGS=("${DEFAULT_TEST_PKGS[@]}")
    fi
    test_args=()
    for p in "${PKGS[@]}"; do
      test_args+=(-p "opraying/win32/${p}")
    done
    moon test --target native "${test_args[@]}"
    ;;
  build)
    PKG="${1:-examples/hello}"
    moon build --target native "${PKG}"
    ;;
  run)
    PKG="${1:-examples/hello}"
    moon run --target native "${PKG}"
    ;;
  cross-build)
    ARCH="x86_64"
    PKG="examples/hello"
    while [[ $# -gt 0 ]]; do
      case "$1" in
        --arch)
          if [[ $# -lt 2 ]]; then
            echo "error: --arch requires x86_64 or aarch64" >&2
            exit 1
          fi
          ARCH="$2"
          shift 2
          ;;
        --arch=*)
          ARCH="${1#--arch=}"
          shift
          ;;
        -h|--help)
          usage
          exit 0
          ;;
        -*)
          echo "error: unknown flag $1" >&2
          usage >&2
          exit 1
          ;;
        *)
          PKG="$1"
          shift
          ;;
      esac
    done
    case "${ARCH}" in
      x86_64|aarch64) ;;
      arm64) ARCH="aarch64" ;;
      *)
        echo "error: unsupported arch '${ARCH}' (expected x86_64 or aarch64)" >&2
        exit 1
        ;;
    esac
    WT="${ROOT}/_build/win32-cfgswap"
    mkdir -p "${WT}"
    rsync -a --delete \
      --exclude '/_build/' \
      --exclude '/_cache/' \
      --exclude '/_release/' \
      --exclude '.git' \
      --exclude '/.direnv/' \
      --exclude '/.worktrees/' \
      --exclude '*.mbt' \
      "${ROOT}/" "${WT}/"
    python3 "${ROOT}/scripts/sync-windows-cfg.py" "${ROOT}" "${WT}"
    chmod +x "${ROOT}/scripts/win32-cc/cc" "${ROOT}/scripts/win32-cc/ar"
    (
      cd "${WT}"
      MBT_TARGET="windows-${ARCH}" \
        WIN32_LINK_GNU="${WIN32_LINK_GNU:-1}" \
        WIN32_ARCH="${ARCH}" \
        MOON_CC="${ROOT}/scripts/win32-cc/cc" \
        MOON_AR="${ROOT}/scripts/win32-cc/ar" \
        moon build --target native --target-dir "${WT}/_build/windows-${ARCH}" "${PKG}"
    )
    ;;
  pack)
    exec ./scripts/pack-sdk.sh "$@"
    ;;
  publish-check)
    if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
      usage
      exit 0
    fi
    echo "==> 1. tree integrity check"
    ./scripts/check-tree.sh
    echo "==> 2. 0-warning check"
    ./scripts/win32-build.sh check
    echo "==> 3. verify generated stubs & .moonignore dry run"
    test -d generated/Sysinfoapi
    test -f scripts/prebuild.mbtx
    rm -rf _build/publish-check
    mkdir -p _build/publish-check
    moon package --list --target-dir _build/publish-check 2>&1 | python3 -c '
import sys
files = [
    l.strip()
    for l in sys.stdin
    if l.strip()
    and not l.startswith(("Running ", "Finished.", "Check passed", "Package to "))
]
assert files, "publish-check: moon package --list returned empty"
leaks = [
    f for f in files
    if f.startswith(("Win32Tools/", "examples/", "spikes/", "metadata/", "_cache/", "_build/", "_release/"))
    or (f.startswith("scripts/") and f != "scripts/prebuild.mbtx")
]
assert not leaks, f"publish-check: excluded paths leaked into package: {leaks[:10]}"
assert "scripts/prebuild.mbtx" in files, "publish-check: scripts/prebuild.mbtx missing from moon package --list"
assert any(f.startswith("generated/") for f in files), "publish-check: generated/ missing from moon package --list"
print(f"publish-check: ok ({len(files)} files in moon package --list)")
'
    rm -rf _build/publish-check
    ;;
  fmt)
    ./scripts/check-fmt.sh write
    ;;
  fmt-check)
    ./scripts/check-fmt.sh check
    ;;
  -h|--help|help)
    usage
    exit 0
    ;;
  *)
    echo "error: unknown command '${CMD}'" >&2
    usage >&2
    exit 1
    ;;
esac