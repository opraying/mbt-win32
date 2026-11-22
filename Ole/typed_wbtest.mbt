///|
#cfg(not(platform="windows"))
fn assert_requires_windows(
  f : () -> Unit raise @Win32Runtime.Win32Failure,
) -> Unit raise {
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

///|
#cfg(not(platform="windows"))
test "Ole DnD host stubs raise RequiresWindows" {
  assert_requires_windows(() => ole_initialize())
  ole_uninitialize()
  let com_obj = @Win32Runtime.ComObject::new([IDropTarget::iid()], [
    _ => (),
    _ => (),
    _ => (),
    _ => (),
  ])
  defer com_obj.close()
  assert_requires_windows(() => register_drag_drop(0x1234UL, com_obj.com()))
  assert_requires_windows(() => revoke_drag_drop(0x1234UL))
  assert_requires_windows(() => {
    ignore(do_drag_drop(com_obj.com(), com_obj.com(), DROPEFFECT_COPY))
  })
  release_stg_medium(Bytes::make(SIZEOF_STGMEDIUM, b'\x00'))
}

///|
#cfg(platform="windows")
test "Ole DnD constants and STGMEDIUM layout" {
  assert_eq(DRAGDROP_S_DROP, 0x00040100)
  assert_eq(DRAGDROP_S_CANCEL, 0x00040101)
  assert_eq(SIZEOF_STGMEDIUM, 24)
  release_stg_medium(Bytes::make(SIZEOF_STGMEDIUM, b'\x00'))
}
