#!/usr/bin/env bash
# Fetch WinUI 3 / Windows App SDK WinRT metadata (*.winmd) into _cache/winui3/
# for Win32Tools WinRT projection ([unit] winmd = "_cache/winui3/...").
#
# Sources (in order):
#   1. WINUI_WINMD_DIR=/path/to/dir       explicit local directory
#   2. Windows host: newest installed Microsoft.WindowsAppRuntime.1.8 (or 2) package
#   3. Remote Windows host over SSH (WIN32_SSH_HOST, optional WIN32_SSH_PASS)
#
# Usage: ./scripts/fetch-winui-winmd.sh [--force]
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

OUT_DIR="_cache/winui3"
FILES=(
  Microsoft.UI.winmd
  Microsoft.UI.Xaml.winmd
  Microsoft.UI.Text.winmd
  Microsoft.Foundation.winmd
)

if [[ -f "${OUT_DIR}/Microsoft.UI.Xaml.winmd" && -f "${OUT_DIR}/Microsoft.UI.winmd" && "${1:-}" != "--force" ]]; then
  echo "${OUT_DIR}/*.winmd already present (use --force to refetch)"
  exit 0
fi
mkdir -p "${OUT_DIR}"

if [[ -n "${WINUI_WINMD_DIR:-}" ]]; then
  for f in "${FILES[@]}"; do
    cp "${WINUI_WINMD_DIR}/${f}" "${OUT_DIR}/${f}"
  done
else
  : "${WIN32_SSH_HOST:?set WIN32_SSH_HOST to user@host or WINUI_WINMD_DIR to a local dir}"
  HOST="${WIN32_SSH_HOST}"
  SSH_CMD=(ssh -o StrictHostKeyChecking=no)
  SCP_CMD=(scp -o StrictHostKeyChecking=no)
  if [[ -n "${WIN32_SSH_PASS:-}" ]]; then
    SSH_CMD=(sshpass -p "${WIN32_SSH_PASS}" "${SSH_CMD[@]}")
    SCP_CMD=(sshpass -p "${WIN32_SSH_PASS}" "${SCP_CMD[@]}")
  fi
  PKG_LOC="$("${SSH_CMD[@]}" "${HOST}" 'powershell -NoProfile -Command "(Get-AppxPackage Microsoft.WindowsAppRuntime.1.8 | Where-Object Architecture -eq X64 | Sort-Object Version | Select-Object -Last 1).InstallLocation"' | tr -d '\r\n')"
  if [[ -z "${PKG_LOC}" ]]; then
    echo "error: Microsoft.WindowsAppRuntime.1.8 (x64) not found on ${HOST}" >&2
    exit 1
  fi
  PKG_LOC_SLASH="${PKG_LOC//\\//}"
  echo "fetching WinUI 3 winmd from ${HOST}:${PKG_LOC_SLASH}"
  for f in "${FILES[@]}"; do
    "${SCP_CMD[@]}" -q "${HOST}:${PKG_LOC_SLASH}/${f}" "${OUT_DIR}/${f}"
  done
fi
ls -lh "${OUT_DIR}"
