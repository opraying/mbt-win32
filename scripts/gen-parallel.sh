#!/usr/bin/env bash
# Thin wrapper: parallel generate by required-crates topo waves.
# Prefer: ./scripts/win32-build.sh generate -j N [Pkg ...]
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
exec "${ROOT}/scripts/win32-build.sh" generate "$@"
