///|
/// Offline system smoke for the Typed Winreg / Bcrypt / Processthreadsapi layer:
/// - HKCU registry roundtrip (REG_SZ + REG_DWORD) under Software\mbt-win32-smoke, then cleanup
/// - CNG random bytes + SHA-256 known-answer test
/// - child process with captured stdout (anonymous pipe)
/// - 0 leaked OwnedHandles at the end.

///|
#cfg(platform="windows")
fn hex(b : Bytes) -> String {
  let digits = "0123456789abcdef"
  let sb = StringBuilder()
  for i in 0..<b.length() {
    let v = b[i].to_int()
    sb.write_char(digits[v >> 4].unsafe_to_char())
    sb.write_char(digits[v & 15].unsafe_to_char())
  }
  sb.to_string()
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  try {
    // 1. Registry roundtrip.
    let sub = "Software\\mbt-win32-smoke"
    let key = @Winreg.reg_create_key(@Winreg.HKEY_CURRENT_USER, sub)
    @Winreg.reg_set_string(key, "greeting", "hello-registry \u{4f60}\u{597d}")
    @Winreg.reg_set_dword(key, "answer", 42U)
    let s = @Winreg.reg_get_string(key, "greeting")
    if s != "hello-registry \u{4f60}\u{597d}" {
      abort("reg_get_string mismatch: \{s}")
    }
    let d = @Winreg.reg_get_dword(key, "answer")
    if d != 42U {
      abort("reg_get_dword mismatch: \{d}")
    }
    @Winreg.reg_delete_value(key, "greeting")
    if @Winreg.reg_value_exists(key, "greeting") {
      abort("value still present after reg_delete_value")
    }
    if !@Winreg.reg_value_exists(key, "answer") {
      abort("answer value missing")
    }
    key.close()
    key.close() // idempotent
    @Winreg.reg_delete_tree(@Winreg.HKEY_CURRENT_USER, sub)
    if @Winreg.reg_key_exists(@Winreg.HKEY_CURRENT_USER, sub) {
      abort("key still present after reg_delete_tree")
    }

    // 2. CNG random + SHA-256.
    let rnd = @Bcrypt.random_bytes(32)
    if rnd.length() != 32 {
      abort("random_bytes length \{rnd.length()}")
    }
    let mut nonzero = false
    for i in 0..<rnd.length() {
      if rnd[i] != b'\x00' {
        nonzero = true
      }
    }
    if !nonzero {
      abort("random_bytes returned all zeros")
    }
    let digest = hex(@Bcrypt.sha256(b"abc"))
    let expected = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
    if digest != expected {
      abort("sha256(abc) mismatch: \{digest}")
    }

    // 3. Child process with captured stdout.
    let (code, out) = @Processthreadsapi.run_command_capture(
      "cmd.exe /c echo hello-mbt",
    )
    let text = @Win32Runtime.from_cstr_slice(out, out.length())
      .trim()
      .to_owned()
    if code != 0 {
      abort("child exit code \{code}")
    }
    if !text.contains("hello-mbt") {
      abort("child stdout missing marker: \{text}")
    }

    // 4. Leak check.
    let live = @Win32Runtime.live_handles()
    if live != 0L {
      abort("leaked handles: \{live}")
    }
    println(
      "system_smoke ok: reg=roundtrip sha256=\{digest} rnd=32 child_exit=\{code} stdout=\{text} live_handles=\{live}",
    )
  } catch {
    e => abort("system_smoke failed: \{e}")
  }
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  let _ = @Win32Runtime.null_ptr()
  let _ = @Winreg.HKEY_CURRENT_USER
  let _ = @Winreg.REG_SZ
  let _ = @Winreg.REG_DWORD
  let _ = @Bcrypt.BCRYPT_USE_SYSTEM_PREFERRED_RNG
  let _ = @Processthreadsapi.STARTF_USESTDHANDLES
  println(
    "system_smoke: run on Windows (MSVC + vcvars64) for registry + CNG + child-process capture",
  )
}

///|
fn main {
  run_smoke()
}
