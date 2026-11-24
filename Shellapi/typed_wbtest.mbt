///|
#cfg(not(platform="windows"))
test "Shellapi checked wrappers raise ERROR_NOT_SUPPORTED on host" {
  let err1 = try {
    ignore(find_executable_path("cmd.exe"))
    0U
  } catch {
    e => e.code()
  }
  assert_eq(err1, 50U)

  let err2 = try {
    ignore(extract_icon_checked("shell32.dll"))
    0U
  } catch {
    e => e.code()
  }
  assert_eq(err2, 50U)
}

///|
#cfg(platform="windows")
test "Shellapi split_command_line and checked wrapper error handling on Windows" {
  let args = split_command_line("\"hello world\" --flag")
  assert_eq(args, ["hello world", "--flag"])
  let missing_icon = try {
    ignore(extract_icon_checked("C:\\__win32_missing_icon_test__.exe"))
    false
  } catch {
    _ => true
  }
  assert_true(missing_icon)
  let _ = () => shell_execute_checked("notepad.exe")
  let _ = () => find_executable_path("cmd.exe")
  let _ = () => shell_about_checked("mbt-win32")
}
