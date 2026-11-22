#!/usr/bin/env bash
# Fetch WinRT union metadata (Windows.winmd) into _cache/Windows.winmd for the
# Win32Tools WinRT projection path ([winrt] in translation-config.toml).
#
# Windows.winmd ships with the Windows SDK, not on NuGet next to
# Windows.Win32.winmd, so it is copied from an SDK install:
#
#   1. WINRT_WINMD=/path/to/Windows.winmd      explicit local file
#   2. Windows host (Git Bash / MSYS): newest
#      "C:/Program Files (x86)/Windows Kits/10/UnionMetadata/<ver>/Windows.winmd"
#   3. Remote Windows host over SSH (same env as scripts/win-remote.sh):
#      WIN32_SSH_HOST (required for the SSH path), WIN32_SSH_PASS (sshpass),
#      WIN32_WINRT_SDK_VER (default: newest UnionMetadata version on the host)
#
# Usage: ./scripts/fetch-winrt-winmd.sh [--force]
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

OUT="_cache/Windows.winmd"
if [[ -f "${OUT}" && "${1:-}" != "--force" ]]; then
  echo "${OUT} already present (use --force to refetch)"
  ./scripts/fetch-api-docs.sh --winrt
  exit 0
fi
mkdir -p _cache
KITS="C:/Program Files (x86)/Windows Kits/10/UnionMetadata"

if [[ -n "${WINRT_WINMD:-}" ]]; then
  cp "${WINRT_WINMD}" "${OUT}"
elif [[ -d "${KITS}" ]]; then
  ver="$(ls "${KITS}" | grep -E '^[0-9]+\.' | sort -V | tail -1)"
  cp "${KITS}/${ver}/Windows.winmd" "${OUT}"
else
  : "${WIN32_SSH_HOST:?set WIN32_SSH_HOST to user@host}"
  HOST="${WIN32_SSH_HOST}"
  SSH_CMD=(ssh -o StrictHostKeyChecking=no)
  SCP_CMD=(scp -o StrictHostKeyChecking=no)
  if [[ -n "${WIN32_SSH_PASS:-}" ]]; then
    SSH_CMD=(sshpass -p "${WIN32_SSH_PASS}" "${SSH_CMD[@]}")
    SCP_CMD=(sshpass -p "${WIN32_SSH_PASS}" "${SCP_CMD[@]}")
  fi
  ver="${WIN32_WINRT_SDK_VER:-}"
  if [[ -z "${ver}" ]]; then
    ver="$("${SSH_CMD[@]}" "${HOST}" "dir /b \"${KITS//\//\\}\"" 2>/dev/null | tr -d '\r' | grep -E '^[0-9]+\.' | sort -V | tail -1)"
  fi
  if [[ -z "${ver}" ]]; then
    echo "error: no UnionMetadata version found on ${HOST}" >&2
    exit 1
  fi
  echo "fetching ${HOST}:${KITS}/${ver}/Windows.winmd"
  "${SCP_CMD[@]}" "${HOST}:${KITS}/${ver}/Windows.winmd" "${OUT}"
fi
echo "saved ${OUT} ($(wc -c <"${OUT}" | tr -d ' ') bytes)"
# WinRT documentation summaries from the same SDK (_cache/winrt-docs.tsv).
./scripts/fetch-api-docs.sh --winrt ${1:+"$1"}