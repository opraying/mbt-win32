///|
/// GC-finalized OLE/COM automation RAII wrappers: `Bstr`, `Variant`,
/// `PropVariant`, and `SafeArray`.
///
/// On Windows, finalizers lazily resolve `oleaut32.dll` (`SysFreeString`,
/// `VariantClear`, `SafeArrayDestroy`) and `ole32.dll` (`PropVariantClear`)
/// without adding static import library dependencies to `Win32Runtime`.
/// On non-Windows hosts, C helpers maintain faithful 24-byte / BSTR / SAFEARRAY
/// layouts and leak counters (`live_bstrs`, `live_variants`,
/// `live_propvariants`, `live_safearrays`).

///|
pub const VT_EMPTY : Int32 = 0

///|
pub const VT_NULL : Int32 = 1

///|
pub const VT_I2 : Int32 = 2

///|
pub const VT_I4 : Int32 = 3

///|
pub const VT_R4 : Int32 = 4

///|
pub const VT_R8 : Int32 = 5

///|
pub const VT_BSTR : Int32 = 8

///|
pub const VT_DISPATCH : Int32 = 9

///|
pub const VT_BOOL : Int32 = 11

///|
pub const VT_UNKNOWN : Int32 = 13

///|
pub const VT_I1 : Int32 = 16

///|
pub const VT_UI1 : Int32 = 17

///|
pub const VT_UI2 : Int32 = 18

///|
pub const VT_UI4 : Int32 = 19

///|
pub const VT_I8 : Int32 = 20

///|
pub const VT_UI8 : Int32 = 21

///|
pub const VT_INT : Int32 = 22

///|
pub const VT_UINT : Int32 = 23

///|
pub const VT_LPSTR : Int32 = 30

///|
pub const VT_LPWSTR : Int32 = 31

///|
pub const VT_ARRAY : Int32 = 0x2000

///|
/// Owned OLE `BSTR` (`SysFreeString` on `free()` or GC finalizer).
pub type Bstr

///|
extern "C" fn win32_bstr_from_raw_ffi(raw : UInt64) -> Bstr = "win32_bstr_from_raw"

///|
#borrow(s)
extern "C" fn win32_bstr_from_string_ffi(s : String) -> Bstr = "win32_bstr_from_string"

///|
#borrow(s)
extern "C" fn win32_bstr_from_string_slice_ffi(
  s : String,
  offset : Int32,
  len : Int32,
) -> Bstr = "win32_bstr_from_string_slice"

///|
#borrow(b)
extern "C" fn win32_bstr_to_string_ffi(b : Bstr) -> String = "win32_bstr_to_string"

///|
#borrow(b)
extern "C" fn win32_bstr_len_ffi(b : Bstr) -> Int32 = "win32_bstr_len"

///|
#borrow(b)
extern "C" fn win32_bstr_raw_ptr_ffi(b : Bstr) -> UInt64 = "win32_bstr_raw_ptr"

///|
#borrow(b)
extern "C" fn win32_bstr_into_raw_ffi(b : Bstr) -> UInt64 = "win32_bstr_into_raw"

///|
#borrow(b)
extern "C" fn win32_bstr_free_ffi(b : Bstr) -> Unit = "win32_bstr_free"

///|
extern "C" fn win32_live_bstrs_ffi() -> Int32 = "win32_live_bstrs"

///|
/// Allocate an owned `BSTR` from a MoonBit `String` (`SysAllocStringLen`).
pub fn Bstr::from_string(s : String) -> Bstr raise Win32Failure {
  let b = win32_bstr_from_string_ffi(s)
  if win32_bstr_raw_ptr_ffi(b) == 0UL {
    raise_hresult(0x8007000E) // E_OUTOFMEMORY
  }
  b
}

///|
/// Allocate an owned `BSTR` directly from a `StringView` slice
/// (`SysAllocStringLen`, zero intermediate `String` allocation).
pub fn Bstr::from_string_view(s : StringView) -> Bstr raise Win32Failure {
  let b = win32_bstr_from_string_slice_ffi(
    s.data(),
    s.start_offset(),
    s.length(),
  )
  if win32_bstr_raw_ptr_ffi(b) == 0UL {
    raise_hresult(0x8007000E) // E_OUTOFMEMORY
  }
  b
}

///|
/// Adopt ownership of a raw `BSTR` (`0UL` wraps null/empty).
pub fn Bstr::from_raw(raw : UInt64) -> Bstr {
  win32_bstr_from_raw_ffi(raw)
}

///|
pub fn Bstr::to_string(self : Bstr) -> String {
  win32_bstr_to_string_ffi(self)
}

///|
pub fn Bstr::len(self : Bstr) -> Int32 {
  win32_bstr_len_ffi(self)
}

///|
pub fn Bstr::is_empty(self : Bstr) -> Bool {
  self.len() == 0
}

///|
pub fn Bstr::raw_ptr(self : Bstr) -> UInt64 {
  win32_bstr_raw_ptr_ffi(self)
}

///|
/// Transfer ownership of the raw `BSTR` out of this wrapper (caller frees it).
pub fn Bstr::into_raw(self : Bstr) -> UInt64 {
  win32_bstr_into_raw_ffi(self)
}

///|
/// Deterministically free the `BSTR` (`SysFreeString`). Idempotent.
pub fn Bstr::free(self : Bstr) -> Unit {
  win32_bstr_free_ffi(self)
}

///|
pub impl Eq for Bstr with fn equal(self, other) {
  self.raw_ptr() == other.raw_ptr() || self.to_string() == other.to_string()
}

///|
pub extend Bstr with Eq::{equal, not_equal}

///|
pub impl Hash for Bstr with fn hash_combine(self, hasher) {
  hasher.combine_string(self.to_string())
}

///|
pub extend Bstr with Hash::{hash_combine, hash}

///|
pub impl Show for Bstr with fn output(self, logger) {
  logger.write_string(self.to_string())
}

///|
pub extend Bstr with Show::{output}

///|
pub impl @debug.Debug for Bstr with fn to_repr(self) {
  @debug.Repr::ctor("Bstr", [(None, @debug.Repr::string(self.to_string()))])
}

///|
pub extend Bstr with @debug.Debug::{to_repr}

///|
pub fn live_bstrs() -> Int32 {
  win32_live_bstrs_ffi()
}

///|
/// Owned OLE `VARIANT` (24 bytes; `VariantClear` on `clear()` or GC finalizer).
pub type Variant

///|
extern "C" fn win32_variant_new_ffi() -> Variant = "win32_variant_new"

///|
#borrow(v)
extern "C" fn win32_variant_clear_ffi(v : Variant) -> Unit = "win32_variant_clear"

///|
#borrow(v)
extern "C" fn win32_variant_drop_ffi(v : Variant) -> Unit = "win32_variant_drop"

///|
#borrow(v)
extern "C" fn win32_variant_ptr_ffi(v : Variant) -> UInt64 = "win32_variant_ptr"

///|
#borrow(v)
extern "C" fn win32_variant_get_vt_ffi(v : Variant) -> Int32 = "win32_variant_get_vt"

///|
#borrow(v)
extern "C" fn win32_variant_set_u64_ffi(
  v : Variant,
  vt : Int32,
  val : UInt64,
) -> Unit = "win32_variant_set_u64"

///|
#borrow(v)
extern "C" fn win32_variant_get_u64_ffi(v : Variant) -> UInt64 = "win32_variant_get_u64"

///|
#borrow(v, s)
extern "C" fn win32_variant_set_bstr_ffi(v : Variant, s : String) -> Int32 = "win32_variant_set_bstr"

///|
#borrow(v)
extern "C" fn win32_variant_get_string_ffi(v : Variant) -> String = "win32_variant_get_string"

///|
extern "C" fn win32_live_variants_ffi() -> Int32 = "win32_live_variants"

///|
pub fn Variant::empty() -> Variant {
  win32_variant_new_ffi()
}

///|
pub fn Variant::from_bool(val : Bool) -> Variant {
  let v = win32_variant_new_ffi()
  win32_variant_set_u64_ffi(v, VT_BOOL, if val { 0xFFFFUL } else { 0UL })
  v
}

///|
pub fn Variant::from_i32(val : Int32) -> Variant {
  let v = win32_variant_new_ffi()
  win32_variant_set_u64_ffi(v, VT_I4, val.reinterpret_as_uint().to_uint64())
  v
}

///|
pub fn Variant::from_u32(val : UInt32) -> Variant {
  let v = win32_variant_new_ffi()
  win32_variant_set_u64_ffi(v, VT_UI4, val.to_uint64())
  v
}

///|
pub fn Variant::from_i64(val : Int64) -> Variant {
  let v = win32_variant_new_ffi()
  win32_variant_set_u64_ffi(v, VT_I8, val.reinterpret_as_uint64())
  v
}

///|
pub fn Variant::from_u64(val : UInt64) -> Variant {
  let v = win32_variant_new_ffi()
  win32_variant_set_u64_ffi(v, VT_UI8, val)
  v
}

///|
pub fn Variant::from_f32(val : Float) -> Variant {
  let v = win32_variant_new_ffi()
  win32_variant_set_u64_ffi(v, VT_R4, f32_arg(val))
  v
}

///|
pub fn Variant::from_f64(val : Double) -> Variant {
  let v = win32_variant_new_ffi()
  win32_variant_set_u64_ffi(v, VT_R8, f64_arg(val))
  v
}

///|
pub fn Variant::from_string(s : String) -> Variant raise Win32Failure {
  let v = win32_variant_new_ffi()
  check_hresult(win32_variant_set_bstr_ffi(v, s))
  v
}

///|
/// Store an `IUnknown*` (`VT_UNKNOWN`), taking an `AddRef`ed reference.
pub fn Variant::from_com(p : ComPtr) -> Variant {
  let v = win32_variant_new_ffi()
  let raw = p.raw()
  if raw != 0UL {
    ignore(winrt_ev_addref_ffi(raw))
    win32_variant_set_u64_ffi(v, VT_UNKNOWN, raw)
  }
  keep_alive_com(p)
  v
}

///|
pub fn Variant::vt(self : Variant) -> Int32 {
  win32_variant_get_vt_ffi(self)
}

///|
pub fn Variant::raw_ptr(self : Variant) -> UInt64 {
  win32_variant_ptr_ffi(self)
}

///|
pub fn Variant::clear(self : Variant) -> Unit {
  win32_variant_clear_ffi(self)
}

///|
/// Clear and release this `Variant` slot from leak tracking. Idempotent.
pub fn Variant::drop(self : Variant) -> Unit {
  win32_variant_drop_ffi(self)
}

///|
pub fn Variant::as_bool(self : Variant) -> Bool? {
  if self.vt() == VT_BOOL {
    Some((win32_variant_get_u64_ffi(self) & 0xFFFFUL) != 0UL)
  } else {
    None
  }
}

///|
pub fn Variant::as_i32(self : Variant) -> Int32? {
  let vt = self.vt()
  if vt == VT_I4 || vt == VT_INT {
    Some(win32_variant_get_u64_ffi(self).to_uint().reinterpret_as_int())
  } else {
    None
  }
}

///|
pub fn Variant::as_u32(self : Variant) -> UInt32? {
  let vt = self.vt()
  if vt == VT_UI4 || vt == VT_UINT {
    Some(win32_variant_get_u64_ffi(self).to_uint())
  } else {
    None
  }
}

///|
pub fn Variant::as_i64(self : Variant) -> Int64? {
  if self.vt() == VT_I8 {
    Some(win32_variant_get_u64_ffi(self).reinterpret_as_int64())
  } else {
    None
  }
}

///|
pub fn Variant::as_u64(self : Variant) -> UInt64? {
  if self.vt() == VT_UI8 {
    Some(win32_variant_get_u64_ffi(self))
  } else {
    None
  }
}

///|
pub fn Variant::as_f64(self : Variant) -> Double? {
  let vt = self.vt()
  if vt == VT_R8 {
    Some(win32_variant_get_u64_ffi(self).reinterpret_as_double())
  } else if vt == VT_R4 {
    Some(
      Float::reinterpret_from_uint(win32_variant_get_u64_ffi(self).to_uint()).to_double(),
    )
  } else {
    None
  }
}

///|
pub fn Variant::as_string(self : Variant) -> String? {
  if self.vt() == VT_BSTR {
    Some(win32_variant_get_string_ffi(self))
  } else {
    None
  }
}

///|
pub fn Variant::as_com(self : Variant) -> ComPtr? {
  let vt = self.vt()
  if vt == VT_UNKNOWN || vt == VT_DISPATCH {
    let raw = win32_variant_get_u64_ffi(self)
    if raw == 0UL {
      None
    } else {
      ignore(winrt_ev_addref_ffi(raw))
      ComPtr::from_raw(raw)
    }
  } else {
    None
  }
}

///|
pub fn live_variants() -> Int32 {
  win32_live_variants_ffi()
}

///|
/// Owned `PROPVARIANT` (24 bytes; `PropVariantClear` on `clear()` or GC finalizer).
pub type PropVariant

///|
extern "C" fn win32_propvariant_new_ffi() -> PropVariant = "win32_propvariant_new"

///|
#borrow(v)
extern "C" fn win32_propvariant_clear_ffi(v : PropVariant) -> Unit = "win32_propvariant_clear"

///|
#borrow(v)
extern "C" fn win32_propvariant_drop_ffi(v : PropVariant) -> Unit = "win32_propvariant_drop"

///|
#borrow(v)
extern "C" fn win32_propvariant_ptr_ffi(v : PropVariant) -> UInt64 = "win32_variant_ptr"

///|
#borrow(v)
extern "C" fn win32_propvariant_get_vt_ffi(v : PropVariant) -> Int32 = "win32_variant_get_vt"

///|
#borrow(v)
extern "C" fn win32_propvariant_set_u64_ffi(
  v : PropVariant,
  vt : Int32,
  val : UInt64,
) -> Unit = "win32_propvariant_set_u64"

///|
#borrow(v)
extern "C" fn win32_propvariant_get_u64_ffi(v : PropVariant) -> UInt64 = "win32_variant_get_u64"

///|
#borrow(v, s)
extern "C" fn win32_propvariant_set_lpwstr_ffi(
  v : PropVariant,
  s : String,
) -> Int32 = "win32_propvariant_set_lpwstr"

///|
#borrow(v, s)
extern "C" fn win32_propvariant_set_bstr_ffi(
  v : PropVariant,
  s : String,
) -> Int32 = "win32_propvariant_set_bstr"

///|
#borrow(v)
extern "C" fn win32_propvariant_get_string_ffi(v : PropVariant) -> String = "win32_variant_get_string"

///|
extern "C" fn win32_live_propvariants_ffi() -> Int32 = "win32_live_propvariants"

///|
pub fn PropVariant::empty() -> PropVariant {
  win32_propvariant_new_ffi()
}

///|
pub fn PropVariant::from_bool(val : Bool) -> PropVariant {
  let v = win32_propvariant_new_ffi()
  win32_propvariant_set_u64_ffi(v, VT_BOOL, if val { 0xFFFFUL } else { 0UL })
  v
}

///|
pub fn PropVariant::from_i32(val : Int32) -> PropVariant {
  let v = win32_propvariant_new_ffi()
  win32_propvariant_set_u64_ffi(v, VT_I4, val.reinterpret_as_uint().to_uint64())
  v
}

///|
pub fn PropVariant::from_u32(val : UInt32) -> PropVariant {
  let v = win32_propvariant_new_ffi()
  win32_propvariant_set_u64_ffi(v, VT_UI4, val.to_uint64())
  v
}

///|
pub fn PropVariant::from_i64(val : Int64) -> PropVariant {
  let v = win32_propvariant_new_ffi()
  win32_propvariant_set_u64_ffi(v, VT_I8, val.reinterpret_as_uint64())
  v
}

///|
pub fn PropVariant::from_u64(val : UInt64) -> PropVariant {
  let v = win32_propvariant_new_ffi()
  win32_propvariant_set_u64_ffi(v, VT_UI8, val)
  v
}

///|
pub fn PropVariant::from_f64(val : Double) -> PropVariant {
  let v = win32_propvariant_new_ffi()
  win32_propvariant_set_u64_ffi(v, VT_R8, f64_arg(val))
  v
}

///|
pub fn PropVariant::from_lpwstr(s : String) -> PropVariant raise Win32Failure {
  let v = win32_propvariant_new_ffi()
  check_hresult(win32_propvariant_set_lpwstr_ffi(v, s))
  v
}

///|
pub fn PropVariant::from_bstr(s : String) -> PropVariant raise Win32Failure {
  let v = win32_propvariant_new_ffi()
  check_hresult(win32_propvariant_set_bstr_ffi(v, s))
  v
}

///|
pub fn PropVariant::vt(self : PropVariant) -> Int32 {
  win32_propvariant_get_vt_ffi(self)
}

///|
pub fn PropVariant::raw_ptr(self : PropVariant) -> UInt64 {
  win32_propvariant_ptr_ffi(self)
}

///|
pub fn PropVariant::clear(self : PropVariant) -> Unit {
  win32_propvariant_clear_ffi(self)
}

///|
pub fn PropVariant::drop(self : PropVariant) -> Unit {
  win32_propvariant_drop_ffi(self)
}

///|
pub fn PropVariant::as_bool(self : PropVariant) -> Bool? {
  if self.vt() == VT_BOOL {
    Some((win32_propvariant_get_u64_ffi(self) & 0xFFFFUL) != 0UL)
  } else {
    None
  }
}

///|
pub fn PropVariant::as_i32(self : PropVariant) -> Int32? {
  let vt = self.vt()
  if vt == VT_I4 || vt == VT_INT {
    Some(win32_propvariant_get_u64_ffi(self).to_uint().reinterpret_as_int())
  } else {
    None
  }
}

///|
pub fn PropVariant::as_u32(self : PropVariant) -> UInt32? {
  let vt = self.vt()
  if vt == VT_UI4 || vt == VT_UINT {
    Some(win32_propvariant_get_u64_ffi(self).to_uint())
  } else {
    None
  }
}

///|
pub fn PropVariant::as_i64(self : PropVariant) -> Int64? {
  if self.vt() == VT_I8 {
    Some(win32_propvariant_get_u64_ffi(self).reinterpret_as_int64())
  } else {
    None
  }
}

///|
pub fn PropVariant::as_u64(self : PropVariant) -> UInt64? {
  if self.vt() == VT_UI8 {
    Some(win32_propvariant_get_u64_ffi(self))
  } else {
    None
  }
}

///|
pub fn PropVariant::as_f64(self : PropVariant) -> Double? {
  let vt = self.vt()
  if vt == VT_R8 {
    Some(win32_propvariant_get_u64_ffi(self).reinterpret_as_double())
  } else if vt == VT_R4 {
    Some(
      Float::reinterpret_from_uint(
        win32_propvariant_get_u64_ffi(self).to_uint(),
      ).to_double(),
    )
  } else {
    None
  }
}

///|
pub fn PropVariant::as_string(self : PropVariant) -> String? {
  let vt = self.vt()
  if vt == VT_LPWSTR || vt == VT_BSTR {
    Some(win32_propvariant_get_string_ffi(self))
  } else {
    None
  }
}

///|
pub fn live_propvariants() -> Int32 {
  win32_live_propvariants_ffi()
}

///|
/// Owned OLE `SAFEARRAY*` (`SafeArrayDestroy` on `destroy()` or GC finalizer).
pub type SafeArray

///|
extern "C" fn win32_safearray_from_raw_ffi(raw : UInt64) -> SafeArray = "win32_safearray_from_raw"

///|
extern "C" fn win32_safearray_create_vector_ffi(
  vt : Int32,
  len : Int32,
) -> SafeArray = "win32_safearray_create_vector"

///|
#borrow(sa)
extern "C" fn win32_safearray_len_ffi(sa : SafeArray) -> Int32 = "win32_safearray_len"

///|
#borrow(sa)
extern "C" fn win32_safearray_vartype_ffi(sa : SafeArray) -> Int32 = "win32_safearray_vartype"

///|
#borrow(sa)
extern "C" fn win32_safearray_raw_ptr_ffi(sa : SafeArray) -> UInt64 = "win32_safearray_raw_ptr"

///|
#borrow(sa)
extern "C" fn win32_safearray_into_raw_ffi(sa : SafeArray) -> UInt64 = "win32_safearray_into_raw"

///|
#borrow(sa)
extern "C" fn win32_safearray_destroy_ffi(sa : SafeArray) -> Unit = "win32_safearray_destroy"

///|
#borrow(sa)
extern "C" fn win32_safearray_set_i32_ffi(
  sa : SafeArray,
  idx : Int32,
  val : Int32,
) -> Int32 = "win32_safearray_set_i32"

///|
#borrow(sa)
extern "C" fn win32_safearray_get_i32_ffi(sa : SafeArray, idx : Int32) -> Int32 = "win32_safearray_get_i32"

///|
#borrow(sa, s)
extern "C" fn win32_safearray_set_bstr_ffi(
  sa : SafeArray,
  idx : Int32,
  s : String,
) -> Int32 = "win32_safearray_set_bstr"

///|
#borrow(sa)
extern "C" fn win32_safearray_get_bstr_ffi(
  sa : SafeArray,
  idx : Int32,
) -> String = "win32_safearray_get_bstr"

///|
extern "C" fn win32_live_safearrays_ffi() -> Int32 = "win32_live_safearrays"

///|
pub fn SafeArray::from_raw(raw : UInt64) -> SafeArray {
  win32_safearray_from_raw_ffi(raw)
}

///|
pub fn SafeArray::create_vector(
  vt : Int32,
  len : Int32,
) -> SafeArray raise Win32Failure {
  let sa = win32_safearray_create_vector_ffi(vt, len)
  if win32_safearray_raw_ptr_ffi(sa) == 0UL {
    raise_hresult(0x8007000E)
  }
  sa
}

///|
pub fn SafeArray::from_i32_array(
  arr : ArrayView[Int32],
) -> SafeArray raise Win32Failure {
  let sa = SafeArray::create_vector(VT_I4, arr.length())
  for i, v in arr {
    check_hresult(win32_safearray_set_i32_ffi(sa, i, v))
  }
  sa
}

///|
pub fn SafeArray::from_strings(
  arr : ArrayView[String],
) -> SafeArray raise Win32Failure {
  let sa = SafeArray::create_vector(VT_BSTR, arr.length())
  for i, s in arr {
    check_hresult(win32_safearray_set_bstr_ffi(sa, i, s))
  }
  sa
}

///|
pub fn SafeArray::len(self : SafeArray) -> Int32 {
  win32_safearray_len_ffi(self)
}

///|
pub fn SafeArray::vartype(self : SafeArray) -> Int32 {
  win32_safearray_vartype_ffi(self)
}

///|
pub fn SafeArray::raw_ptr(self : SafeArray) -> UInt64 {
  win32_safearray_raw_ptr_ffi(self)
}

///|
pub fn SafeArray::into_raw(self : SafeArray) -> UInt64 {
  win32_safearray_into_raw_ffi(self)
}

///|
pub fn SafeArray::destroy(self : SafeArray) -> Unit {
  win32_safearray_destroy_ffi(self)
}

///|
pub fn SafeArray::to_i32_array(
  self : SafeArray,
) -> Array[Int32] raise Win32Failure {
  if self.vartype() != VT_I4 && self.vartype() != VT_INT {
    raise_hresult(0x80070057) // E_INVALIDARG
  }
  let n = self.len()
  Array::makei(n, i => win32_safearray_get_i32_ffi(self, i))
}

///|
pub fn SafeArray::to_strings(
  self : SafeArray,
) -> Array[String] raise Win32Failure {
  if self.vartype() != VT_BSTR {
    raise_hresult(0x80070057)
  }
  let n = self.len()
  Array::makei(n, i => win32_safearray_get_bstr_ffi(self, i))
}

///|
pub fn live_safearrays() -> Int32 {
  win32_live_safearrays_ffi()
}
