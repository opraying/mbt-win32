# win32 (`mbt-win32`)

MoonBit bindings to Win32 and WinRT APIs (`opraying/win32`, `native` target). **No Rust dependency.** `Windows.Win32.winmd` + optional RDL are the metadata inputs; MSVC on Windows links and runs. Follows `windows-rs` layering: generated **Sys** (`*.generated.mbt`) + hand-written **Typed** wrappers.

## Layout

| Path | Role |
| --- | --- |
| `Win32Runtime/` | Hand-written **Typed** runtime: handles (`OwnedHandle`, `ComPtr`), pointers, wide strings, `raise Win32Failure`, callbacks, availability guards |
| `Win32Tools/` | winmd → WIR2 → Sys/Typed generator (`Win32Tools/TRANSLATOR.md`) |
| `Foundation/`, `WinRT/`, `Win32Async/`, `D3d12/`, `WebView2/`, `Winsqlite/` | Hand-written shared constants, WinRT helpers, async, D3D12, WebView2, and SQLite packages |
| `Sysinfoapi/`, `Winuser/`, `Fileapi/`, ... | PascalCase packages (one per header/WinRT namespace): `<Pkg>/*.generated.*` symlinks + optional hand-written `typed.mbt` |
| `generated/` | `opraying/mbt-generated` submodule (branch `win32`); holds `*.generated.{mbt,c,h}` and `link.json` |
| `windows-target.toml` | Single minimum-OS floor (`min_build`, default 17763) |
| `scripts/` | `win32-build.sh`, `ci.sh`, `check-tree.sh`, `check-windows-cfg.sh`, `sync-windows-cfg.py`, `check-min-os.sh`, `prebuild.mbtx`, `win-remote.sh`, `pack-sdk.sh`, `new-app.sh` |
| `BUILD.md`, `README.md` | Build, minimum-OS, remote Windows, and packaging cookbook |

## Invariants

- **Generated bindings & package READMEs**: Stubs and `link.json` live in the `generated/` submodule (`opraying/mbt-generated`, branch `win32`) and are linked as tracked `<Pkg>/*.generated.*` symlinks. Never hand-edit `generated/` or `<Pkg>/README.md`; after regenerating, commit inside `generated/` and bump the submodule pointer. `Win32Tools` must never overwrite hand-written Typed `*.mbt` files.
- **Sys vs Typed layering**: Libraries consume Sys (`*.generated.mbt`); applications prefer Typed wrappers (`raise Win32Failure`). Prefer metadata-derived `[typed]` entries in `translation-config.toml` over ad-hoc hand-written wrappers; `/* skip */` is a triage list (`Win32Tools/TRANSLATOR.md`).
- **Link flags & min-OS floor**: Never link DLLs by name in `moon.pkg`; `scripts/prebuild.mbtx` emits `.lib` flags from `generated/*/link.json`. No static imports above `windows-target.toml` (`check-min-os.sh` enforces it).
- **Single-process checking & loop bans**: Always run `./scripts/win32-build.sh check` (one `moon check` process) and `-j 8` wave generation. Never loop `for p in ...; generate "$p"` or `moon check "$p"`, never wrap in `direnv exec`, never `rm -rf _build` / `_cache`, and never run `ci.sh` per file save.
- **No machine-local paths or credentials**: Keep `WIN32_SSH_HOST`, `WIN32_SSH_PASS`, and machine-local paths out of this repo.

## Forced Recipes

| # | Situation | Command (from repo root) | Forbidden substitutes |
| --- | --- | --- | --- |
| R1 | Inner loop: one package after translator / allowlist / `translation-config.toml` edit | `./scripts/win32-build.sh generate <Pkg> --with-deps` then `./scripts/win32-build.sh check` | `for p in ...; generate $p`; `ci.sh` |
| R2 | Emitter/IR schema bump or regenerate everything | `./scripts/win32-build.sh generate -j 8` then `./scripts/win32-build.sh check` | serial `generate`; per-package generate; `rm -rf _cache` unless schema changed |
| R3 | Whole-module 0-warning check after `.mbt` edit | `./scripts/win32-build.sh check` | per-package `moon check` loop; `ci.sh` |
| R4 | Host unit tests (`Win32Tools`, `Win32Runtime`, `Winsock2`, `WinRT`, `Winhttp`, `Win32Async`) | `./scripts/win32-build.sh test` | — |
| R5 | Tree / symlink / import invariants | `./scripts/check-tree.sh` | — |
| R6 | PR / release gate (**once** at end; includes `check-windows-cfg.sh`) | `./scripts/ci.sh` | `ci.sh` per save; repeated `ci.sh && test-sdk-consumer.sh` |
| R7 | Consumer SDK tarball | `./scripts/win32-build.sh pack --check` | packing without `--check` |
| R11 | Windows link/run | `./scripts/win-remote.sh` (needs `WIN32_SSH_HOST` + `WIN32_REMOTE_DIR`) | expecting `moon run` on macOS to link Win32 |
| R14 | Ignore generate stamps | `./scripts/win32-build.sh generate ... --force` | deleting `_cache/` first |
| R15 | README-only refresh | `moon run Win32Tools --target native -- --readmes` | full generate |

## Guardrails

- **Write-if-changed**: `Win32Tools` and `scripts/sync-windows-cfg.py` only write when content differs and check `readlink` before touching symlinks so warm `moon check` (~0.41s) and `check-windows-cfg.sh` (~0.96s) stay incremental.
- **Prebuilt wave Tools & caches**: `scripts/win32-build.sh generate` builds `Win32Tools` once and runs `-j 8` wave batches; keep WIR2 + emit-stamp caches intact.
- **Regression check**: After editing `scripts/{win32-build,ci,pack-sdk,check-windows-cfg}.sh`, `scripts/sync-windows-cfg.py`, or `Win32Tools/`, run `../../mbt-platforms/verify-script-ux.sh` and `../../mbt-platforms/bench-platforms.py --only win32 --compare ../../mbt-platforms/.bench/after-opt.json`.
## Workspace & Temporary Files

- **Shared workspace**: Build/test via `source "$HOME/.cache/mbt/workspaces/core/env.sh"` (one shared `_build/` + `ccache`). Never leave in-repo `_build/`, `.mooncakes/`, or `moon.work` (`mbt-workspace ws hygiene --clean`), and keep registry pins only in `moon.mod`.
- **Temp files (`scratchpad/`)**: Put all agent temp files, logs, screenshots, and probes in `scratchpad/` (gitignored & `.moonignore`d) — never `/tmp`, `$TMPDIR`, or `$HOME`. Never commit or import it.
- **Ephemeral workspaces (exception, must expire)**: A non-core workspace is allowed ONLY for an isolated branch override, a custom member subset absent from core, or parallel-session isolation. It MUST be named with task + date (`$HOME/.cache/mbt/workspaces/<task>-<MMDD>` or `scratchpad/<task>-ws-<MMDD>`) and MUST be deleted at task end. Backstop collector: `mbt-workspace ws gc --clean` (default expiry 48h; `core` and `proofs/` are never collected). Unnamed or undated workspaces are garbage by definition.
- **Task-end cleanup contract (proof-only retention)**: A task is NOT done until cleanup runs. Delete every build workspace/directory you created (cache workspaces, trial `*-ws` dirs, in-repo `_build/`, introduced `node_modules/`/`target/`), then run `mbt-workspace ws hygiene --clean`. Retain ONLY acceptance/handoff proof under `scratchpad/proofs/<MMDD>-<task>/`: screenshots of finished pages, trimmed logs for failures/blockers, and a short report — enough for a human to verify the result and continue the work. Limits per proof dir: at most 20 files and 100 MB total (one representative screenshot per page; tail logs and redact secrets). Everything else left in `scratchpad/` becomes garbage. The final reply MUST carry a cleanup line — `Cleanup: deleted <dirs>; proofs retained at <path> (<n> files, <size>)` — no cleanup line means the task is incomplete.
- **Recovery**: Missing/moved repo → re-run `mbt-workspace ws init ...`; isolated branch build → `mbt-workspace ws init --workspace-dir "$HOME/.cache/mbt/workspaces/<branch>" --override <mod>=<dir>`.

## Development & Release Workflow

- **Daily loop**: Load workspace env → edit across repos → run checks/tests → sync `pkg.generated.mbti` (`moon info`) → commit with Conventional Commits (`feat:`, `fix:`, `feat!:`/`BREAKING CHANGE:` for public API changes, `docs:`/`test:`/`chore:` for non-release changes).
- **No manual versioning**: Never bump `moon.mod` `version`, tag `v*`, or run `moon publish` manually; keep `.moonignore` / `.mbtx` prebuilds clean (`mbt-workspace ci package-audit`).
- **Milestones**: Versioning, `CHANGELOG.md`, `moon work sync` pins, `MOON_WORK=off` gating, consumer acceptance, and publishing are automated in `mbt-workspace` (`milestone plan` → `run` → `remote`; see `mbt-workspace/RELEASE_FLOW.md`).

## Platform Notes

- **Generate on Mac; link/run on Windows**: For repo-internal binding tests, host type-checking of `#cfg(platform="windows")` code runs via `scripts/check-windows-cfg.sh` (persistent `_build/win32-cfgswap`) and remote Windows runs via `scripts/win-remote.sh`. On Windows checkouts, enable `git config core.symlinks true` (with Developer Mode).
- **App cross-build & WinUI 3 packaging (`mx`)**: End-user Windows / WinUI 3 apps cross-compile and package via **`mx`** (`opraying/xtool`: `mx sdk install winappsdk --accept-ms-license`, `mx sdk install windows --accept-ms-license`, `mx pack -t windows-x86_64|windows-arm64 [-f zip|msix]`, `mx sign --win`, `mx dev`, `mx check`).
