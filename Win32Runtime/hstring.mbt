///|
/// WinRT `HSTRING` RAII wrapper.
///
/// Backed by a MoonBit external object whose finalizer invokes
/// `WindowsDeleteString` on Windows (dynamically resolved from
/// `api-ms-win-core-winrt-string-l1-1-0.dll`, no hard `runtimeobject.lib` link
/// dependency) or frees the UTF-16 mock buffer on non-Windows hosts.
///
/// An empty `HSTRING` is represented by `NULL` (`0UL`) per WinRT ABI rules and
/// does not increment `live_hstrings()`.

///|
#external
pub type HString

///|
#borrow(utf16_bytes, out8)
extern "C" fn win32_hstring_create_from_utf16_ffi(
  utf16_bytes : Bytes,
  code_units : Int,
  out8 : FixedArray[Byte],
) -> Int32 = "win32_hstring_create_from_utf16"

///|
extern "C" fn win32_hstring_from_raw_ffi(raw : UInt64) -> HString = "win32_hstring_from_raw"

///|
#borrow(h)
extern "C" fn win32_hstring_delete_ffi(h : HString) -> Unit = "win32_hstring_delete"

///|
#borrow(h)
extern "C" fn win32_hstring_raw_ptr_ffi(h : HString) -> UInt64 = "win32_hstring_raw_ptr"

///|
#borrow(h)
extern "C" fn win32_hstring_get_utf16_len_ffi(h : HString) -> Int = "win32_hstring_get_utf16_len"

///|
#borrow(h, dst)
extern "C" fn win32_hstring_copy_utf16_ffi(
  h : HString,
  dst : FixedArray[Byte],
  max_units : Int,
) -> Int = "win32_hstring_copy_utf16"

///|
extern "C" fn win32_live_hstrings_ffi() -> Int = "win32_live_hstrings"

///|
/// Create an owned WinRT `HString` from a MoonBit `String` (UTF-16).
pub fn HString::from_string(s : String) -> HString raise Win32Failure {
  let code_units = s.length()
  if code_units == 0 {
    return win32_hstring_from_raw_ffi(0UL)
  }
  let utf16 = to_wide_cstr(s)
  let out8 = FixedArray::make(8, b'\x00')
  let hr = win32_hstring_create_from_utf16_ffi(utf16, code_units, out8)
  check_hresult(hr)
  let raw = read_u64_le(Bytes::from_array(out8), 0)
  win32_hstring_from_raw_ffi(raw)
}

///|
/// Adopt ownership of an already-allocated raw `HSTRING` (e.g. returned as an
/// out-parameter from `IInspectable::GetRuntimeClassName`).
/// Passing `0UL` wraps the canonical empty `HSTRING`.
pub fn HString::from_raw(raw : UInt64) -> HString {
  win32_hstring_from_raw_ffi(raw)
}

///|
/// Decode the `HString` contents into a MoonBit `String`.
pub fn HString::to_string(self : HString) -> String {
  let len = win32_hstring_get_utf16_len_ffi(self)
  if len <= 0 {
    return ""
  }
  let buf = FixedArray::make(len * 2, b'\x00')
  let copied = win32_hstring_copy_utf16_ffi(self, buf, len)
  if copied <= 0 {
    return ""
  }
  from_wide_slice(Bytes::from_array(buf), copied)
}

///|
/// Returns `true` if the `HString` is empty (or already deleted).
pub fn HString::is_empty(self : HString) -> Bool {
  win32_hstring_get_utf16_len_ffi(self) == 0
}

///|
/// Raw `HSTRING` handle (`0UL` for empty or deleted `HString`).
pub fn HString::raw_ptr(self : HString) -> UInt64 {
  win32_hstring_raw_ptr_ffi(self)
}

///|
/// Deterministically delete the underlying `HSTRING` (`WindowsDeleteString`).
/// Idempotent: subsequent calls are no-ops.
pub fn HString::delete(self : HString) -> Unit {
  win32_hstring_delete_ffi(self)
}

///|
/// Number of currently live (non-empty, undeleted) `HString` wrappers.
pub fn live_hstrings() -> Int {
  win32_live_hstrings_ffi()
}
