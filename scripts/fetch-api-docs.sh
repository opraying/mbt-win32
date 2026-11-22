#!/usr/bin/env bash
# Fetch API documentation summaries into the TSV tables Win32Tools reads:
#   _cache/win32-docs.tsv  Win32: NuGet Microsoft.Windows.SDK.Win32Docs (pinned
#                          WIN32_DOCS_VERSION, default 0.1.42-alpha; ~19 MB once)
#   _cache/winrt-docs.tsv  WinRT: Windows SDK IntelliSense XML
#                          References/<ver>/<Contract>/<v>/en/<Contract>.xml for
#                          Windows.Foundation.UniversalApiContract and
#                          FoundationContract, from WINRT_DOCS_DIR (a dir with
#                          those XML files), a local Windows SDK, or
#                          WIN32_SSH_HOST (same host as fetch-winrt-winmd.sh).
# Usage: ./scripts/fetch-api-docs.sh [--win32] [--winrt] [--force]   (default: both)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

DO_WIN32=0; DO_WINRT=0; FORCE=0
for a in "$@"; do
  case "$a" in
    --win32) DO_WIN32=1 ;;
    --winrt) DO_WINRT=1 ;;
    --force) FORCE=1 ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "fetch-api-docs: unknown arg '$a'" >&2; exit 1 ;;
  esac
done
if [[ "${DO_WIN32}" -eq 0 && "${DO_WINRT}" -eq 0 ]]; then DO_WIN32=1; DO_WINRT=1; fi
mkdir -p _cache
TMP="$(mktemp -d -t win32-docs.XXXXXX)"
trap 'rm -rf "${TMP}"' EXIT

if [[ "${DO_WIN32}" -eq 1 && ( "${FORCE}" -eq 1 || ! -f _cache/win32-docs.tsv ) ]]; then
  ver="${WIN32_DOCS_VERSION:-0.1.42-alpha}"
  url="https://api.nuget.org/v3-flatcontainer/microsoft.windows.sdk.win32docs/${ver}/microsoft.windows.sdk.win32docs.${ver}.nupkg"
  echo "fetching Microsoft.Windows.SDK.Win32Docs ${ver}"
  mkdir -p "${TMP}/nupkg"
  curl -fsSL "${url}" -o "${TMP}/nupkg/docs.nupkg"
  unzip -p "${TMP}/nupkg/docs.nupkg" apidocs.msgpack >"${TMP}/nupkg/apidocs.msgpack"
  python3 -I scripts/api-docs.py win32 "${TMP}/nupkg/apidocs.msgpack" _cache/win32-docs.tsv.tmp
  mv _cache/win32-docs.tsv.tmp _cache/win32-docs.tsv
fi

if [[ "${DO_WINRT}" -eq 1 && ( "${FORCE}" -eq 1 || ! -f _cache/winrt-docs.tsv ) ]]; then
  CONTRACTS=(Windows.Foundation.UniversalApiContract Windows.Foundation.FoundationContract)
  REFS="C:/Program Files (x86)/Windows Kits/10/References"
  mkdir -p "${TMP}/xml"
  if [[ -n "${WINRT_DOCS_DIR:-}" ]]; then
    for c in "${CONTRACTS[@]}"; do cp "${WINRT_DOCS_DIR}/${c}.xml" "${TMP}/xml/"; done
  elif [[ -d "${REFS}" ]]; then
    sdk="$(ls "${REFS}" | grep -E '^[0-9]+\.' | sort -V | tail -1)"
    for c in "${CONTRACTS[@]}"; do
      v="$(ls "${REFS}/${sdk}/${c}" | sort -V | tail -1)"
      cp "${REFS}/${sdk}/${c}/${v}/en/${c}.xml" "${TMP}/xml/"
    done
  else
    : "${WIN32_SSH_HOST:?WinRT docs need WINRT_DOCS_DIR, a local Windows SDK, or WIN32_SSH_HOST}"
    SSH=(ssh -o StrictHostKeyChecking=no)
    SCP=(scp -q -o StrictHostKeyChecking=no)
    if [[ -n "${WIN32_SSH_PASS:-}" ]]; then
      SSH=(sshpass -p "${WIN32_SSH_PASS}" "${SSH[@]}")
      SCP=(sshpass -p "${WIN32_SSH_PASS}" "${SCP[@]}")
    fi
    WREFS="${REFS//\//\\}"
    sdk="$("${SSH[@]}" "${WIN32_SSH_HOST}" "dir /b \"${WREFS}\"" 2>/dev/null | tr -d '\r' | grep -E '^[0-9]+\.' | sort -V | tail -1)"
    for c in "${CONTRACTS[@]}"; do
      v="$("${SSH[@]}" "${WIN32_SSH_HOST}" "dir /b \"${WREFS}\\${sdk}\\${c}\"" 2>/dev/null | tr -d '\r' | sort -V | tail -1)"
      echo "fetching ${WIN32_SSH_HOST}:${REFS}/${sdk}/${c}/${v}/en/${c}.xml"
      "${SCP[@]}" "${WIN32_SSH_HOST}:${REFS}/${sdk}/${c}/${v}/en/${c}.xml" "${TMP}/xml/${c}.xml"
    done
  fi
  python3 -I scripts/api-docs.py winrt _cache/winrt-docs.tsv.tmp "${TMP}"/xml/*.xml
  mv _cache/winrt-docs.tsv.tmp _cache/winrt-docs.tsv
fi
