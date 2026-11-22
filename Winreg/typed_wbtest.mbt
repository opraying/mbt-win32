///|
#cfg(not(platform="windows"))
fn run_hkcu_tests() -> Unit raise {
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
  check_req(() => ignore(hkcu_get_string("Software\\MbtWin32Test", "k")))
  check_req(() => hkcu_set_string("Software\\MbtWin32Test", "k", "v"))
  check_req(() => ignore(hkcu_get_int("Software\\MbtWin32Test", "n")))
  check_req(() => hkcu_set_int("Software\\MbtWin32Test", "n", 42))
  check_req(() => ignore(hkcu_delete_value("Software\\MbtWin32Test", "k")))
}

///|
#cfg(platform="windows")
fn run_hkcu_tests() -> Unit raise {
  let subkey = "Software\\MbtWin32Test\\Wave12"
  let _ = reg_delete_tree(HKEY_CURRENT_USER, "Software\\MbtWin32Test") catch {
    _ => ()
  }
  defer (reg_delete_tree(HKEY_CURRENT_USER, "Software\\MbtWin32Test") catch {
    _ => ()
  })
  assert_eq(hkcu_get_string(subkey, "missing"), None)
  assert_eq(hkcu_get_int(subkey, "missing_int"), None)
  assert_false(hkcu_delete_value(subkey, "missing"))

  hkcu_set_string(subkey, "greeting", "hello-win32-日本語")
  assert_eq(hkcu_get_string(subkey, "greeting"), Some("hello-win32-日本語"))
  hkcu_set_int(subkey, "count", -123)
  assert_eq(hkcu_get_int(subkey, "count"), Some(-123))

  assert_true(hkcu_delete_value(subkey, "greeting"))
  assert_eq(hkcu_get_string(subkey, "greeting"), None)
  assert_false(hkcu_delete_value(subkey, "greeting"))
}

///|
test "Winreg HKCU string/int KV helpers" {
  run_hkcu_tests()
}
