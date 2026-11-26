///|
test "Shobjidl_core Wave 19 cancel HRESULT and filter spec helpers" {
  assert_eq(HRESULT_ERROR_CANCELLED, 0x800704C7U.reinterpret_as_int())
  assert_true(is_cancelled_hresult(0x800704C7U.reinterpret_as_int()))
  assert_true(!is_cancelled_hresult(0))
  assert_true(!is_cancelled_hresult(0x80004005U.reinterpret_as_int()))

  let empty_types_failed = try {
    file_dialog_put_file_types(fn(_c, _p) { 0 }, [])
    false
  } catch {
    @Win32Runtime.HResultError(hr) => hr == 0x80070057U.reinterpret_as_int()
    _ => false
  }
  assert_true(empty_types_failed)

  let captured_count : Ref[UInt32] = { val: 0U, }
  let captured_ptr : Ref[UInt64] = { val: 0UL, }
  file_dialog_put_file_types(
    fn(c, p) {
      captured_count.val = c
      captured_ptr.val = p
      0
    },
    [("Text files", "*.txt"), ("All files", "*.*")],
  )
  assert_eq(captured_count.val, 2U)
  assert_true(captured_ptr.val != 0UL)

  let cancelled = file_dialog_show_and_result_path(
    fn(_h) { HRESULT_ERROR_CANCELLED },
    () => abort("should not call get_result on cancel"),
    0UL,
  )
  assert_true(cancelled is None)

  let failed = try {
    ignore(
      file_dialog_show_and_result_path(
        fn(_h) { 0x80004005U.reinterpret_as_int() },
        () => abort("should not call get_result on error"),
        0UL,
      ),
    )
    false
  } catch {
    @Win32Runtime.HResultError(hr) => hr == 0x80004005U.reinterpret_as_int()
    _ => false
  }
  assert_true(failed)
}
