#!/usr/bin/env bash
# Integrity check for generated symlinks and link.json manifests
# (objc2 scripts/check-stubs.sh analogue for Win32 metadata output).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

python3 - <<'PY'
import glob, json, os, sys

errors = 0

# 1. Verify every <Pkg>/*.generated.mbt symlink resolves to an existing file under generated/
symlinks = sorted(glob.glob("*/*.generated.mbt"))
for link in symlinks:
    if not os.path.islink(link):
        continue
    target = os.path.normpath(os.path.join(os.path.dirname(link), os.readlink(link)))
    if not os.path.isfile(target):
        print(f"BROKEN SYMLINK: {link} -> {target}")
        errors += 1

# 2. Verify every generated/<Pkg>/link.json is valid JSON and has consistent msvc_libs
links = sorted(glob.glob("generated/*/link.json"))
special_map = {
    "winspool.drv": "winspool",
    "hhctrl.ocx": "htmlhelp",
    "bthprops.cpl": "bthprops",
    "bluetoothapis.dll": "bthprops",
    "dsparse.dll": "ntdsapi",
}
mismatches = []
for p in links:
    try:
        doc = json.load(open(p))
    except Exception as e:
        print(f"INVALID JSON: {p}: {e}")
        errors += 1
        continue
    if not doc.get("package") or not isinstance(doc.get("msvc_libs"), list):
        print(f"MALFORMED link.json: {p}")
        errors += 1
        continue
    libs = {x.lower().removesuffix(".lib") for x in doc.get("msvc_libs", [])}
    for dll in doc.get("dlls", []):
        d = dll.lower()
        if d.startswith("api-ms-win-") or d.startswith("ext-ms-win-"):
            continue
        expected = special_map.get(d)
        if expected is None and d.endswith(".dll"):
            expected = d[:-4]
        if expected and expected != "kernel32" and expected not in libs:
            # cfgmgr32 is also provided by setupapi.lib
            if expected == "cfgmgr32" and "setupapi" in libs:
                continue
            mismatches.append((doc["package"], dll, sorted(libs)))

print(f"tree check: {len(symlinks)} generated symlinks, {len(links)} link.json manifests, {len(mismatches)} lib mismatches")
for pkg, dll, libs in mismatches[:20]:
    print(f"  LINK MISMATCH: {pkg} imports {dll} but msvc_libs={libs}")
if mismatches:
    errors += len(mismatches)

# 3. Verify no Typed file defines a top-level fn colliding with a Sys extern fn
# (invisible on macOS because Sys externs are #cfg(platform="windows")).
import re
collisions = []
for typed_path in sorted(glob.glob("*/typed.mbt")):
    pkg = os.path.dirname(typed_path)
    gen_files = glob.glob(f"{pkg}/*.generated.mbt")
    if not gen_files:
        continue
    sys_fns = set(re.findall(r'pub\s+extern\s+"C"\s+fn\s+([A-Za-z0-9_]+)\s*\(', open(gen_files[0]).read()))
    typed_fns = set(re.findall(r'pub\s+fn\s+([A-Za-z0-9_]+)\s*\(', open(typed_path).read()))
    dup = sorted(sys_fns & typed_fns)
    if dup:
        collisions.append((pkg, dup))

print(f"collision check: {len(collisions)} packages with Sys/Typed name collisions")
for pkg, dup in collisions[:20]:
    print(f"  NAME COLLISION: {pkg}: {dup}")
if collisions:
    errors += len(collisions)


# 4. Verify every @Pkg. reference in hand-written *.mbt has a matching moon.pkg import
# (Typed code is mostly #cfg(platform="windows"), so a missing import is invisible on macOS).
import_errors = []
BUILTIN = {"moonbitlang", "builtin"}
for pkgfile in sorted(glob.glob("*/moon.pkg") + glob.glob("examples/*/moon.pkg") + glob.glob("examples/smoke/*/moon.pkg")):
    pkg = os.path.dirname(pkgfile)
    src = open(pkgfile).read()
    aliases = set()
    for m in re.finditer(r'"([^"]+)"(?:\s*@\s*([A-Za-z0-9_]+))?', src):
        path, alias = m.group(1), m.group(2)
        if "/" in path:
            aliases.add(alias or path.rsplit("/", 1)[1])
    for f in sorted(glob.glob(f"{pkg}/*.mbt")):
        if f.endswith(".generated.mbt") or f.endswith("_test.mbt"):
            continue
        refs = set()
        for line in open(f):
            s = line.strip()
            if s.startswith("//"):
                continue
            s = re.sub(r'"(?:\\.|[^"\\])*"', '""', s)
            refs.update(re.findall(r'@([A-Za-z_][A-Za-z0-9_]*)\.', s))
        missing = sorted(r for r in refs - aliases if r not in BUILTIN)
        if missing:
            import_errors.append((f, missing))

print(f"import check: {len(import_errors)} files reference packages missing from moon.pkg")
for f, missing in import_errors[:30]:
    print(f"  MISSING IMPORT: {f}: {missing}")
if import_errors:
    errors += len(import_errors)

sys.exit(1 if errors else 0)
PY