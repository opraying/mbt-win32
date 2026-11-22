#!/usr/bin/env bash
# Scaffold a new Windows example app under examples/<name>/ (W10 counter template).
# Usage: ./scripts/new-app.sh <name>
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

if [[ $# -ne 1 ]]; then
  echo "usage: $0 <name>" >&2
  exit 1
fi

name="$1"
if ! [[ "${name}" =~ ^[a-z][a-z0-9_]*$ ]]; then
  echo "error: app name must match ^[a-z][a-z0-9_]*$ (got: ${name})" >&2
  exit 1
fi

dir="examples/${name}"
if [[ -e "${dir}" ]]; then
  echo "error: ${dir} already exists" >&2
  exit 1
fi

mkdir -p "${dir}"

cat > "${dir}/moon.pkg" <<'EOF'
import {
  "opraying/win32/Winuser",
  "moonbitlang/core/env",
}

pkgtype(kind: "executable")
supported_targets = "native"
EOF

cat > "${dir}/main.mbt" <<EOF
///|
/// ${name} counter app (\`@Winuser.run_app\`, \`add_label\`, \`add_button\`).
/// Pass \`--smoke\` (or \`WIN32_SMOKE=1\`) to click twice and exit 0.
fn main {
  let smoke = @env.args().contains("--smoke") ||
    @env.get_env_var("WIN32_SMOKE") == Some("1")
  let count = Ref(0)
  @Winuser.run_app("${name}", on_create=win => {
    let label = win.add_label("Count: 0")
    let button = win.add_button("Increment", on_click=fn() {
      count.val += 1
      try label.set_text("Count: \\{count.val}") catch {
        _ => ()
      }
    })
    if smoke {
      button.click()
      button.click()
      if count.val != 2 || label.text() != "Count: 2" {
        abort("${name} smoke mismatch: count=\\{count.val}")
      }
      println("${name}: ok (Count: \\{count.val})")
      win.close()
    } else {
      ignore(win.show())
    }
  }) catch {
    e =>
      if smoke && e.is_unavailable() {
        println("${name}: host skip (\\{e})")
      } else {
        abort("\\{e}")
      }
  }
}
EOF

echo "scaffolded ${dir} — check with: moon check --target native ${dir}"
