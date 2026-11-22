///|
#cfg(not(platform="windows"))
fn run_dpapi_tests() -> Unit raise {
  let check_req = fn(f : () -> Bytes raise @Win32Runtime.Win32Failure) raise {
    let ok = try {
      ignore(f())
      false
    } catch {
      @Win32Runtime.RequiresWindows(_, _, _) as e =>
        e.is_unavailable() && e.domain() == "requires-windows"
      _ => false
    }
    assert_true(ok)
  }
  check_req(() => dpapi_protect(b"secret"))
  check_req(() => dpapi_unprotect(b"blob"))
}

///|
#cfg(platform="windows")
fn run_dpapi_tests() -> Unit raise {
  let secret = b"wave12-dpapi-secret-\x00\xff"
  let blob = dpapi_protect(secret)
  assert_true(blob.length() > secret.length())
  assert_eq(dpapi_unprotect(blob), secret)
  let empty_blob = dpapi_protect(b"")
  assert_eq(dpapi_unprotect(empty_blob), b"")
}

///|
test "Dpapi dpapi_protect / dpapi_unprotect" {
  run_dpapi_tests()
}
