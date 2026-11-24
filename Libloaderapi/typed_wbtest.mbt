///|
#cfg(not(platform="windows"))
test "Libloaderapi typed wrappers raise ERROR_NOT_SUPPORTED on host" {
  let load_err = try {
    ignore(load_library("kernel32.dll"))
    0U
  } catch {
    e => e.code()
  }
  assert_eq(load_err, 120U) // ERROR_CALL_NOT_IMPLEMENTED from load_library_ex stub

  let mod_err = try {
    ignore(module_file_name())
    0U
  } catch {
    e => e.code()
  }
  assert_eq(mod_err, 50U)
}

///|
#cfg(platform="windows")
test "Libloaderapi with_library and module_file_name on Windows" {
  let self_path = module_file_name()
  assert_true(self_path.length() > 0)
  let (dll_handle, dll_path) = with_library("kernel32.dll", h => {
    (h, module_file_name(h_module=h))
  })
  assert_true(dll_handle != 0UL)
  assert_true(dll_path.length() > 0)
}
