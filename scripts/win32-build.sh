#!/usr/bin/env bash
# Unified generate / build front end (objc2-build.sh analogue).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

TOOLS_EXE="${ROOT}/_build/native/debug/build/Win32Tools/Win32Tools.exe"

usage() {
  cat <<'USAGE'
Usage:
  ./scripts/win32-build.sh generate [Pkg ...] [--with-deps] [-j N|--jobs N]
  ./scripts/win32-build.sh build [Pkg]
  ./scripts/win32-build.sh run [Pkg]

generate  — moon run Win32Tools -- generate ...
            With Pkg: only those packages; --with-deps adds [required-crates].
            With no Pkg: all packages that have translation-config.toml.
            With -j N (or WIN32_GEN_JOBS): parallelize by required-crates topo waves,
            reusing one built Win32Tools.exe (≤N batches per wave).
build/run — moon build/run (on Windows: use vcvars64 first)

See BUILD.md for timings and caches.
USAGE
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
    JOBS="${WIN32_GEN_JOBS:-0}"
    WITH_DEPS=0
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
          PKGS+=("$1")
          shift
          ;;
      esac
    done
    if ! [[ "${JOBS}" =~ ^[0-9]+$ ]]; then
      echo "error: jobs must be a non-negative integer (got: ${JOBS})" >&2
      exit 1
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
      moon run Win32Tools --target native -- generate ${args[@]+"${args[@]}"}
    fi
    ;;
  build)
    PKG="${1:-examples/hello}"
    moon build --target native "${PKG}"
    ;;
  run)
    PKG="${1:-examples/hello}"
    moon run --target native "${PKG}"
    ;;
  *)
    usage
    exit 1
    ;;
esac
