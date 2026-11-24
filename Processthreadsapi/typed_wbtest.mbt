///|
#cfg(not(platform="windows"))
test "Processthreadsapi owned wrappers raise ERROR_NOT_SUPPORTED on host" {
  let err = try {
    ignore(open_process_owned(1U))
    0U
  } catch {
    e => e.code()
  }
  assert_eq(err, 50U)
}

///|
#cfg(platform="windows")
test "Processthreadsapi open_process_owned, token, and priority class on Windows" {
  let pid = get_current_process_id()
  let proc_h = open_process_owned(pid)
  defer ignore(proc_h.close())
  assert_true(proc_h.raw() != 0UL)

  let tok_h = open_process_token_owned(proc_h)
  defer ignore(tok_h.close())
  assert_true(tok_h.raw() != 0UL)

  let prio = process_priority_class(proc_h)
  assert_true(prio != 0U)
  let _ : (@Win32Runtime.OwnedHandle, UInt32) -> Unit raise @Win32Runtime.Win32Failure = set_process_priority_class
}
