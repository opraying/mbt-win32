///|
test "Winbase move_file_ex constants" {
  assert_eq(MOVEFILE_REPLACE_EXISTING, 1U)
  assert_eq(MOVEFILE_COPY_ALLOWED, 2U)
  assert_eq(MOVEFILE_DELAY_UNTIL_REBOOT, 4U)
  assert_eq(MOVEFILE_WRITE_THROUGH, 8U)
}

///|
#cfg(not(platform="windows"))
test "Winbase move_file_ex host smoke" {
  let err = try {
    move_file_ex("a", "b")
    false
  } catch {
    @Win32Runtime.Win32ErrorCode(code) => code == 50U
    _ => false
  }
  assert_true(err)
}
