///|
#cfg(not(platform="windows"))
fn run_wincred_tests() -> Unit raise {
  let check_req = fn(f : () -> Unit raise @Win32Runtime.Win32Failure) raise {
    let ok = try {
      f()
      false
    } catch {
      @Win32Runtime.RequiresWindows(_, _, _) as e =>
        e.is_unavailable() && e.domain() == "requires-windows"
      _ => false
    }
    assert_true(ok)
  }
  check_req(() => cred_set_bytes("mbt-test/target", "user", b"secret"))
  check_req(() => ignore(cred_get_bytes("mbt-test/target")))
  check_req(() => ignore(cred_delete_bytes("mbt-test/target")))
}

///|
#cfg(platform="windows")
fn run_wincred_tests() -> Unit raise {
  let target = "mbt-win32-wbtest/wave12"
  let _ = cred_delete_bytes(target) catch {
    @Win32Runtime.Win32ErrorCode(1312U) => return
    e => raise e
  }
  let secret = b"\x00wave12-cred\xff"
  cred_set_bytes(target, "wbtest-user", secret) catch {
    @Win32Runtime.Win32ErrorCode(1312U) => return
    e => raise e
  }
  assert_eq(cred_get_bytes(target), Some(secret))
  assert_true(cred_delete_bytes(target))
  assert_eq(cred_get_bytes(target), None)
  assert_false(cred_delete_bytes(target))
}

///|
test "Wincred cred_set_bytes / cred_get_bytes / cred_delete_bytes" {
  run_wincred_tests()
}
