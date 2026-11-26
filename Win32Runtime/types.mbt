///|
/// Win32 BOOL is a 32-bit int; TRUE is typically 1 (sometimes -1).
pub fn bool_from_win32(v : Int32) -> Bool {
  v != 0
}

///|
/// `HRESULT` success test (`SUCCEEDED` macro): `hr >= 0`.
///
/// `S_OK` (0) and `S_FALSE` (1) both succeed; failure codes are negative
/// (high bit set, e.g. `E_FAIL = 0x80004005`). See `@Winerror.S_OK` / `E_FAIL`.
/// Full automatic `HRESULT`→`Result` projection is still Not yet — use
/// `result_from_hresult` by hand at call sites.
pub fn hresult_ok(hr : Int32) -> Bool {
  hr >= 0
}

///|
/// Alias of `hresult_ok` — matches the Windows `SUCCEEDED(hr)` macro name.
pub fn succeeded(hr : Int32) -> Bool {
  hresult_ok(hr)
}

///|
/// Manual `HRESULT` → `Result` helper (not an automatic projection).
/// Success (`hr >= 0`, including `S_FALSE`) yields `Ok(())`; failure yields
/// `Err(hr)` with the original code (`@Foundation.HRESULT` / `Int32`).
pub fn result_from_hresult(hr : Int32) -> Result[Unit, Int32] {
  if hresult_ok(hr) {
    Ok(())
  } else {
    Err(hr)
  }
}

///|
/// Read an unsigned 32-bit little-endian integer from `b` at `off`.
pub fn read_u32_le(b : Bytes, off : Int32) -> UInt32 {
  let b0 = b[off].to_int()
  let b1 = b[off + 1].to_int()
  let b2 = b[off + 2].to_int()
  let b3 = b[off + 3].to_int()
  ((b0 | (b1 << 8) | (b2 << 16) | (b3 << 24)) & 0xFFFFFFFF).reinterpret_as_uint()
}

///|
/// Read an unsigned 64-bit little-endian integer from `b` at `off`.
pub fn read_u64_le(b : Bytes, off : Int32) -> UInt64 {
  let lo = read_u32_le(b, off).to_uint64()
  let hi = read_u32_le(b, off + 4).to_uint64()
  lo | (hi << 32)
}
