///|
extern "C" fn win32_test_enum_mock(
  proc_addr : UInt64,
  lparam : UInt64,
  base : UInt64,
  count : Int32,
) -> Int32 = "win32_test_enum_mock"

///|
fn mock_enum(base : UInt64, count : Int32) -> (UInt64, UInt64) -> Int32 {
  fn(addr, lp) { win32_test_enum_mock(addr, lp, base, count) }
}

///|
fn enum_failure(f : () -> Bool raise Win32Failure) -> Win32Failure? {
  try {
    let _ = f()
    None
  } catch {
    e => Some(e)
  }
}

///|
test "enum_proc_addr non-zero and full enumeration" {
  assert_true(enum_proc_addr() != 0UL)
  let before = registered_enum_proc_count()
  let seen : Array[UInt64] = []
  let counts : Array[Int32] = []
  let completed = with_enum_proc(
    fn(h) {
      counts.push(registered_enum_proc_count())
      seen.push(h)
      true
    },
    mock_enum(0x100UL, 3),
  )
  assert_true(completed)
  assert_eq(seen, [0x101UL, 0x102UL, 0x103UL])
  assert_eq(counts, [before + 1, before + 1, before + 1])
  assert_eq(registered_enum_proc_count(), before)
}

///|
test "enum_proc early stop does not raise" {
  let seen : Array[UInt64] = []
  let completed = with_enum_proc(
    fn(h) {
      seen.push(h)
      seen.length() < 2
    },
    mock_enum(0UL, 5),
  )
  assert_false(completed)
  assert_eq(seen.length(), 2)
  assert_eq(registered_enum_proc_count(), 0)
}

///|
test "enum_proc nested enumeration uses independent slots" {
  let pairs : Array[(UInt64, UInt64)] = []
  let depth : Array[Int32] = []
  let _ = with_enum_proc(
    fn(outer) raise Win32Failure {
      let _ = with_enum_proc(
        fn(inner) {
          depth.push(registered_enum_proc_count())
          pairs.push((outer, inner))
          true
        },
        mock_enum(0x10UL, 2),
      )
      true
    },
    mock_enum(0x20UL, 2),
  )
  assert_eq(pairs, [
    (0x21UL, 0x11UL),
    (0x21UL, 0x12UL),
    (0x22UL, 0x11UL),
    (0x22UL, 0x12UL),
  ])
  assert_eq(registered_enum_proc_count(), 0)
}

///|
test "enum_proc callback failure is re-raised and slot removed" {
  let calls : Ref[Int32] = { val: 0, }
  let res = enum_failure(fn() raise Win32Failure {
    with_enum_proc(
      fn(_h) raise Win32Failure {
        calls.val += 1
        raise Win32ErrorCode(5U)
      },
      mock_enum(0UL, 4),
    )
  })
  assert_eq(res, Some(Win32ErrorCode(5U)))
  assert_eq(calls.val, 1)
  assert_eq(registered_enum_proc_count(), 0)
}

///|
test "enum_proc API failure raises only when check_result" {
  set_last_error(87U)
  let res = enum_failure(fn() raise Win32Failure {
    with_enum_proc(fn(_h) { true }, fn(_a, _l) { 0 })
  })
  assert_eq(res, Some(Win32ErrorCode(87U)))
  let completed = with_enum_proc(
    fn(_h) { true },
    fn(_a, _l) { 0 },
    check_result=false,
  )
  assert_true(completed)
  assert_eq(registered_enum_proc_count(), 0)
}

///|
test "enum_proc stale slot id stops enumeration" {
  // An LPARAM that is not a live slot must stop immediately.
  assert_eq(win32_test_enum_mock(enum_proc_addr(), 0xDEADUL, 0UL, 3), 0)
}
