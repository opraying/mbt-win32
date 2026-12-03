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
/// Owned WinRT `HSTRING` (`WindowsDeleteString` on `delete()` or in the finalizer).
pub type HString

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
extern "C" fn win32_hstring_get_utf16_len_ffi(h : HString) -> Int32 = "win32_hstring_get_utf16_len"

///|
extern "C" fn win32_live_hstrings_ffi() -> Int32 = "win32_live_hstrings"

///|
#borrow(s)
extern "C" fn win32_hstring_from_string_ffi(s : String) -> HString = "win32_hstring_from_string"

///|
#borrow(s)
extern "C" fn win32_hstring_from_string_slice_ffi(
  s : String,
  offset : Int32,
  len : Int32,
) -> HString = "win32_hstring_from_string_slice"

///|
extern "C" fn win32_hstring_last_hr_ffi() -> Int32 = "win32_hstring_last_hr"

///|
#borrow(h)
extern "C" fn win32_hstring_to_string_ffi(h : HString) -> String = "win32_hstring_to_string"

///|
/// Create an owned WinRT `HString` directly from a MoonBit `String` (UTF-16LE,
/// zero intermediate allocations).
pub fn HString::from_string(s : String) -> HString raise Win32Failure {
  if s.length() == 0 {
    return win32_hstring_from_raw_ffi(0UL)
  }
  let h = win32_hstring_from_string_ffi(s)
  check_hresult(win32_hstring_last_hr_ffi())
  h
}

///|
/// Create an owned WinRT `HString` directly from a `StringView` slice
/// (UTF-16LE, zero intermediate `String` allocation).
pub fn HString::from_string_view(s : StringView) -> HString raise Win32Failure {
  let len = s.length()
  if len <= 0 {
    return win32_hstring_from_raw_ffi(0UL)
  }
  let h = win32_hstring_from_string_slice_ffi(s.data(), s.start_offset(), len)
  check_hresult(win32_hstring_last_hr_ffi())
  h
}

///|
/// Adopt ownership of an already-allocated raw `HSTRING` (e.g. returned as an
/// out-parameter from `IInspectable::GetRuntimeClassName`).
/// Passing `0UL` wraps the canonical empty `HSTRING`.
pub fn HString::from_raw(raw : UInt64) -> HString {
  win32_hstring_from_raw_ffi(raw)
}

///|
/// Decode the `HString` contents directly into a MoonBit `String` (single
/// `moonbit_make_string_raw` + `memcpy`).
pub fn HString::to_string(self : HString) -> String {
  win32_hstring_to_string_ffi(self)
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
/// Content equality (two distinct `HSTRING`s with the same UTF-16 text are equal).
pub impl Eq for HString with fn equal(self, other) {
  self.raw_ptr() == other.raw_ptr() || self.to_string() == other.to_string()
}

///|
pub extend HString with Eq::{equal, not_equal}

///|
/// Content hash (consistent with `Eq`), so `HString` works as a `Map` key.
pub impl Hash for HString with fn hash_combine(self, hasher) {
  hasher.combine_string(self.to_string())
}

///|
pub extend HString with Hash::{hash_combine, hash}

///|
/// Writes the decoded text (`"\{hs}"` / `println(hs)`).
pub impl Show for HString with fn output(self, logger) {
  logger.write_string(self.to_string())
}

///|
pub extend HString with Show::{output}

///|
/// `HString("text")` in `assert_eq` / `debug` output.
pub impl @debug.Debug for HString with fn to_repr(self) {
  @debug.Repr::ctor("HString", [(None, @debug.Repr::string(self.to_string()))])
}

///|
pub extend HString with @debug.Debug::{to_repr}

///|
/// Number of currently live (non-empty, undeleted) `HString` wrappers.
pub fn live_hstrings() -> Int32 {
  win32_live_hstrings_ffi()
}
