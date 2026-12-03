///|
test "HString ASCII, CJK, emoji surrogate pairs, and empty roundtrip" {
  let base = live_hstrings()

  // Empty string -> canonical NULL HSTRING, does not increment live counter
  let empty = HString::from_string("")
  assert_true(empty.is_empty())
  assert_eq(empty.raw_ptr(), 0UL)
  assert_eq(empty.to_string(), "")
  assert_eq(live_hstrings(), base)
  empty.delete()
  assert_eq(live_hstrings(), base)

  // ASCII
  let ascii = HString::from_string("Windows.Foundation.Collections.PropertySet")
  assert_true(!ascii.is_empty())
  assert_true(ascii.raw_ptr() != 0UL)
  assert_eq(live_hstrings(), base + 1)
  assert_eq(ascii.to_string(), "Windows.Foundation.Collections.PropertySet")

  // CJK / Unicode BMP
  let cjk = HString::from_string("你好世界・日本語テスト")
  assert_true(!cjk.is_empty())
  assert_eq(live_hstrings(), base + 2)
  assert_eq(cjk.to_string(), "你好世界・日本語テスト")

  // Emoji / UTF-16 surrogate pairs
  let emoji = HString::from_string("WinRT 🚀🎉🦀 ok")
  assert_true(!emoji.is_empty())
  assert_eq(live_hstrings(), base + 3)
  assert_eq(emoji.to_string(), "WinRT 🚀🎉🦀 ok")

  // Explicit delete + idempotency
  ascii.delete()
  assert_true(ascii.is_empty())
  assert_eq(ascii.raw_ptr(), 0UL)
  assert_eq(ascii.to_string(), "")
  assert_eq(live_hstrings(), base + 2)
  ascii.delete() // idempotent
  assert_eq(live_hstrings(), base + 2)

  cjk.delete()
  emoji.delete()
  assert_eq(live_hstrings(), base)
  assert_eq(live_hstrings(), 0)
}

///|
#borrow(utf16_bytes, out8)
extern "C" fn win32_hstring_create_from_utf16_ffi(
  utf16_bytes : Bytes,
  code_units : Int32,
  out8 : FixedArray[Byte],
) -> Int32 = "win32_hstring_create_from_utf16"

///|
test "HString::from_raw adoption and delete" {
  let base = live_hstrings()

  // Adopting 0UL produces an empty HString without incrementing live count
  let null_h = HString::from_raw(0UL)
  assert_true(null_h.is_empty())
  assert_eq(null_h.to_string(), "")
  assert_eq(live_hstrings(), base)
  null_h.delete()

  // Create a raw HSTRING via the C helper (simulating an out-param from WinRT)
  let sample = "Adopted.Runtime.Class.🚀"
  let utf16 = to_wide_cstr(sample)
  let out8 = FixedArray::make(8, b'\x00')
  let hr = win32_hstring_create_from_utf16_ffi(utf16, sample.length(), out8)
  assert_eq(hr, 0)
  let raw = read_u64_le(Bytes::from_array(out8), 0)
  assert_true(raw != 0UL)
  assert_eq(live_hstrings(), base)

  let adopted = HString::from_raw(raw)
  assert_eq(live_hstrings(), base + 1)
  assert_eq(adopted.raw_ptr(), raw)
  assert_eq(adopted.to_string(), sample)

  adopted.delete()
  assert_eq(live_hstrings(), base)
  assert_eq(live_hstrings(), 0)
}

///|
extern "C" fn test_now_ns_ffi() -> Int64 = "win32_test_now_ns"

///|
test "HString roundtrip micro-benchmark" {
  let sample = "Windows.Foundation.Collections.PropertySet/🚀"
  let iters = 100000
  // Warmup
  for _ in 0..<1000 {
    let h = HString::from_string(sample)
    let s = h.to_string()
    h.delete()
    if s.length() != sample.length() {
      abort("mismatch")
    }
  }
  let t0 = test_now_ns_ffi()
  let mut acc = 0
  for _ in 0..<iters {
    let h = HString::from_string(sample)
    let s = h.to_string()
    h.delete()
    acc = acc + s.length()
  }
  let elapsed_ns = test_now_ns_ffi() - t0
  let ns_per_op = elapsed_ns / iters.to_int64()
  println("HString roundtrip (\{iters} iters): \{ns_per_op} ns/op (acc=\{acc})")
  assert_eq(acc, iters * sample.length())
  assert_eq(live_hstrings(), 0)
}

///|
test "HString::from_string_view slices ASCII, CJK, emoji, and empty zero-copy" {
  let base = live_hstrings()
  let src = "prefix:你好🚀WinRT:suffix"
  let slice = HString::from_string_view(src[7:16])
  assert_eq(slice.to_string(), "你好🚀WinRT")
  assert_eq(live_hstrings(), base + 1)
  slice.delete()
  assert_eq(live_hstrings(), base)

  let empty = HString::from_string_view(src[3:3])
  assert_true(empty.is_empty())
  assert_eq(empty.raw_ptr(), 0UL)
  assert_eq(live_hstrings(), base)
}
