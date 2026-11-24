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

///|
#cfg(not(platform="windows"))
fn run_dpapi_view_tests() -> Unit raise {
  let check_err = fn(f : () -> Bytes raise @Win32Runtime.Win32Failure) raise {
    let ok = try {
      ignore(f())
      false
    } catch {
      @Win32Runtime.Win32ErrorCode(code) => code == 50U
      _ => false
    }
    assert_true(ok)
  }
  let raw = b"012345secret89"
  let ent = b"xxentyy"
  check_err(() => protect_view(raw[6:12], entropy=ent[2:5]))
  check_err(() => unprotect_view(raw[0:4], entropy=ent[2:5]))
}

///|
#cfg(platform="windows")
fn run_dpapi_view_tests() -> Unit raise {
  let raw = b"012345wave-dpapi-view-\x00\xff89"
  let secret = raw[6:raw.length() - 2]
  let ent_buf = b"__entropy__"
  let entropy = ent_buf[2:9]
  let blob = protect_view(secret, entropy~)
  assert_true(blob.length() > secret.length())
  let padded_blob = b"PAD" + blob + b"TAIL"
  let recovered = unprotect_view(
    padded_blob[3:3 + blob.length()],
    entropy~,
  )
  assert_eq(recovered, secret.to_owned())
  let empty_blob = protect_view(raw[0:0])
  assert_eq(unprotect_view(empty_blob[:]), b"")
}

///|
test "Dpapi protect_view / unprotect_view BytesView roundtrip" {
  run_dpapi_view_tests()
}
