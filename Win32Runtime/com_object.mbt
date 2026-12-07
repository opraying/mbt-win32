///|
/// COM objects implemented in MoonBit (`com_object.c`): free-threaded
/// objects supporting single-interface (`ComObject::new`) and multi-interface
/// tear-off vtables (`ComObject::new_multi`), up to 12 parameters per method,
/// and floating-point (`f32`/`f64`) ABI dispatch via `fp_masks`.
///
/// Generated WinRT wrappers build these with `IFoo::implement`
/// (`[winrt] implement`); generated Win32 COM interfaces build them with
/// `IFoo::implement` / `IFoo::vtable_spec` (`[implement]`); `ComObject::new`
/// and `ComObject::new_multi` are the untyped core.
///
/// GIL model: as `WinRtDelegate` (a GIL source until `close()`; calls from
/// other threads run when MoonBit parks in a GIL-releasing call; calls made
/// by MoonBit itself through a `ComPtr` run synchronously).

///|
#borrow(iids16, name, fp_masks)
extern "C" fn comobj_new_ffi(
  iids16 : Bytes,
  n_iids : Int32,
  n_methods : Int32,
  inspectable : Int32,
  name : String,
  slot : UInt64,
  fp_masks : Bytes,
) -> UInt64 = "win32_comobj_new"

///|
#borrow(iid_counts, iids16, method_counts, inspectables, fp_masks, name)
extern "C" fn comobj_new_multi_ffi(
  n_ifaces : Int32,
  iid_counts : Bytes,
  iids16 : Bytes,
  method_counts : Bytes,
  inspectables : Bytes,
  fp_masks : Bytes,
  name : String,
  slot : UInt64,
) -> UInt64 = "win32_comobj_new_multi"

///|
extern "C" fn comobj_iface_ptr_ffi(raw : UInt64, index : Int32) -> UInt64 = "win32_comobj_iface_ptr"

///|
extern "C" fn comobj_bind_dispatch_ffi(
  cb : FuncRef[(UInt64, Int32, UInt64) -> Int32],
) -> Unit = "win32_comobj_bind_dispatch"

///|
extern "C" fn comobj_detach_ffi(raw : UInt64) -> Unit = "win32_comobj_detach"

///|
extern "C" fn comobj_hand_over_ffi(raw : UInt64) -> Unit = "win32_comobj_hand_over"

///|
extern "C" fn comobj_refs_ffi(raw : UInt64) -> Int32 = "win32_comobj_refs"

///|
extern "C" fn live_comobjs_ffi() -> Int64 = "win32_live_comobjs"

///|
extern "C" fn hstring_raw_to_string_ffi(raw : UInt64) -> String = "win32_hstring_raw_to_string"

///|
#borrow(s)
extern "C" fn hstring_raw_from_string_ffi(s : String) -> UInt64 = "win32_hstring_raw_from_string"

///|
extern "C" fn hstring_last_hr_ffi() -> Int32 = "win32_hstring_last_hr"

///|
/// One method of a MoonBit COM object: receives up to 12 raw argument slots
/// (`args[0]` is the first parameter after `this`; out / retval parameters are
/// pointers to write through; `f32`/`f64` parameters arrive as raw IEEE bits
/// decodeable via `arg_f32`/`arg_f64`) and returns normally for `S_OK`; a
/// raised `HResultError(hr)` / `Win32ErrorCode(e)` becomes the returned `HRESULT`.
pub type ComMethod = (FixedArray[UInt64]) -> Unit raise Win32Failure

///|
/// Specification of one COM interface tear-off vtable for `ComObject::new_multi`.
pub(all) struct ComInterfaceSpec {
  iids : Array[Guid]
  methods : Array[ComMethod]
  fp_masks : Array[Int32]
  inspectable : Bool
}

///|
let comobj_slots : Ref[Map[UInt64, Array[ComMethod]]?] = { val: None, }

///|
fn get_or_init_comobj_slots() -> Map[UInt64, Array[ComMethod]] {
  match comobj_slots.val {
    Some(m) => m
    None => {
      let m : Map[UInt64, Array[ComMethod]] = Map([])
      comobj_slots.val = Some(m)
      m
    }
  }
}

///|
let comobj_next : Ref[UInt64] = { val: 1UL, }

///|
let comobj_bound : Ref[Bool] = { val: false, }

///|
/// `E_NOTIMPL`, for methods an implementation leaves out.
pub const E_NOTIMPL : Int32 = 0x80004001

///|
fn ensure_comobj_bound() -> Unit {
  if !comobj_bound.val {
    comobj_bound.val = true
    comobj_bind_dispatch_ffi(fn(slot, m, args_ptr) {
      comobj_dispatch(slot, m, args_ptr)
    })
  }
}

///|
/// Runs with the GIL held (from a native thunk).
fn comobj_dispatch(slot : UInt64, index : Int32, args_ptr : UInt64) -> Int32 {
  guard comobj_slots.val is Some(slots) else { return E_NOTIMPL }
  if index < 0 {
    slots.remove(slot)
    return 0
  }
  guard slots.get(slot) is Some(methods) && index < methods.length() else {
    return E_NOTIMPL
  }
  let args = FixedArray::makei(12, i => {
    if args_ptr == 0UL {
      0UL
    } else {
      ptr_read_u64(args_ptr + (i * 8).to_uint64())
    }
  })
  let f = methods[index]
  f(args) catch {
    HResultError(hr) => return hr
    Win32ErrorCode(e) =>
      return if e == 0U {
        0x80004005 // E_FAIL
      } else {
        ((e & 0xFFFFU) | 0x80070000U).reinterpret_as_int()
      }
    RequiresWindows(_, _, _) => return 0x8007047E // HRESULT_FROM_WIN32(ERROR_OLD_WIN_VERSION)
  }
  0
}

///|
/// A COM object implemented by MoonBit closures. See the module doc.
pub struct ComObject {
  priv com : ComPtr
  priv slot : UInt64
  priv closed : Ref[Bool]
}

///|
fn encode_fp_masks(masks : ArrayView[Int32], n_methods : Int32) -> Bytes {
  let buf = FixedArray::make(n_methods * 2, b'\x00')
  let cnt = if masks.length() < n_methods { masks.length() } else { n_methods }
  for i in 0..<cnt {
    let m = masks[i]
    buf[i * 2] = (m & 0xFF).to_byte()
    buf[i * 2 + 1] = ((m >> 8) & 0xFF).to_byte()
  }
  Bytes::from_array(buf)
}

///|
/// Create a single-interface object whose vtable method `i` (after `IUnknown`,
/// or after `IInspectable` when `inspectable`) runs `methods[i]`.
/// `QueryInterface` answers `IUnknown`, `IAgileObject`, `IInspectable` (when
/// inspectable) and each of `iids` (at most 16). Up to 64 methods (61 when
/// inspectable), up to 12 arguments per method with optional `fp_masks`.
pub fn ComObject::new(
  iids : ArrayView[Guid],
  methods : ArrayView[ComMethod],
  inspectable~ : Bool = false,
  class_name~ : String = "",
  fp_masks~ : ArrayView[Int32] = [],
) -> ComObject raise Win32Failure {
  ensure_comobj_bound()
  let buf = FixedArray::make(iids.length() * 16, b'\x00')
  for i, g in iids {
    let b = g.to_bytes()
    for j in 0..<16 {
      buf[i * 16 + j] = b[j]
    }
  }
  let fp_bytes = encode_fp_masks(fp_masks, methods.length())
  let slot = comobj_next.val
  let raw = comobj_new_ffi(
    Bytes::from_array(buf),
    iids.length(),
    methods.length(),
    if inspectable {
      1
    } else {
      0
    },
    class_name,
    slot,
    fp_bytes,
  )
  guard ComPtr::from_raw(raw) is Some(com) else {
    raise_hresult(0x80070057) // E_INVALIDARG
  }
  comobj_next.val = slot + 1UL
  get_or_init_comobj_slots()[slot] = methods.to_owned()
  { com, slot, closed: { val: false, }, }
}

///|
/// Create a COM object with multiple independent tear-off interface vtables.
/// `QueryInterface` for `IUnknown` / `IAgileObject` always returns interface 0
/// (canonical COM identity); `QueryInterface` for any IID in `ifaces[k].iids`
/// returns `&ifaces[k]` and increments the shared atomic reference count.
pub fn ComObject::new_multi(
  ifaces : ArrayView[ComInterfaceSpec],
  class_name~ : String = "",
) -> ComObject raise Win32Failure {
  ensure_comobj_bound()
  let n = ifaces.length()
  if n == 0 {
    raise_hresult(0x80070057)
  }
  let iid_counts = FixedArray::make(n * 4, b'\x00')
  let method_counts = FixedArray::make(n * 4, b'\x00')
  let inspectables = FixedArray::make(n * 4, b'\x00')
  let mut total_iids = 0
  let mut total_methods = 0
  for k, spec in ifaces {
    write_i32_le(iid_counts, k * 4, spec.iids.length())
    write_i32_le(method_counts, k * 4, spec.methods.length())
    write_i32_le(inspectables, k * 4, if spec.inspectable { 1 } else { 0 })
    total_iids = total_iids + spec.iids.length()
    total_methods = total_methods + spec.methods.length()
  }
  let iids_buf = FixedArray::make(total_iids * 16, b'\x00')
  let mut iid_off = 0
  let all_methods : Array[ComMethod] = []
  let all_fp : Array[Int32] = []
  for spec in ifaces {
    for g in spec.iids {
      let b = g.to_bytes()
      for j in 0..<16 {
        iids_buf[iid_off * 16 + j] = b[j]
      }
      iid_off = iid_off + 1
    }
    for i, m in spec.methods {
      all_methods.push(m)
      all_fp.push(if i < spec.fp_masks.length() { spec.fp_masks[i] } else { 0 })
    }
  }
  let fp_bytes = encode_fp_masks(all_fp, total_methods)
  let slot = comobj_next.val
  let raw = comobj_new_multi_ffi(
    n,
    Bytes::from_array(iid_counts),
    Bytes::from_array(iids_buf),
    Bytes::from_array(method_counts),
    Bytes::from_array(inspectables),
    fp_bytes,
    class_name,
    slot,
  )
  guard ComPtr::from_raw(raw) is Some(com) else {
    raise_hresult(0x80070057) // E_INVALIDARG
  }
  comobj_next.val = slot + 1UL
  get_or_init_comobj_slots()[slot] = all_methods
  { com, slot, closed: { val: false, }, }
}

///|
/// Borrowed-to-owned `ComPtr` (`AddRef`d) for tear-off interface `index`,
/// or `None` if `index` is out of range or `self` is closed.
pub fn ComObject::interface_ptr(self : ComObject, index : Int32) -> ComPtr? {
  if self.closed.val {
    return None
  }
  defer keep_alive_com(self.com)
  let raw = comobj_iface_ptr_ffi(self.com.raw(), index)
  if raw == 0UL {
    return None
  }
  ignore(winrt_ev_addref_ffi(raw))
  ComPtr::from_raw(raw)
}

///|
/// Decode `Float` parameter `i` from a `ComMethod` argument array.
pub fn arg_f32(args : FixedArray[UInt64], i : Int32) -> Float {
  Float::reinterpret_from_uint(args[i].to_uint())
}

///|
/// Decode `Double` parameter `i` from a `ComMethod` argument array.
pub fn arg_f64(args : FixedArray[UInt64], i : Int32) -> Double {
  args[i].reinterpret_as_double()
}

///|
/// The object's `IUnknown` pointer (owned by this `ComObject`; `query` it
/// for an interface wrapper, or pass `raw()` where a borrowed pointer is
/// expected).
pub fn ComObject::com(self : ComObject) -> ComPtr {
  self.com
}

///|
/// Detach the closures (later calls fail with `RO_E_CLOSED` without
/// entering MoonBit), release the GIL source and this side's reference; the
/// native object goes away once other holders release theirs. Idempotent;
/// safe inside one of its own methods.
pub fn ComObject::close(self : ComObject) -> Unit {
  if !self.closed.val {
    defer keep_alive_com(self.com)
    self.closed.val = true
    comobj_detach_ffi(self.com.raw())
    match comobj_slots.val {
      Some(m) => m.remove(self.slot)
      None => ()
    }
    ignore(self.com.release())
  }
}

///|
/// Hand this side's reference to the caller (e.g. to return the object from
/// a COM method through `@Win32Runtime.com_result`, or to give it to a
/// WinRT API for good): the closures then stay registered until the last COM
/// reference is released, which unregisters them (no `close()` needed; a
/// later `close()` is a no-op). Raises `RO_E_CLOSED` after `close()`.
pub fn ComObject::into_com(self : ComObject) -> ComPtr raise Win32Failure {
  if self.closed.val {
    raise_hresult(0x80000013)
  }
  self.closed.val = true
  comobj_hand_over_ffi(self.com.raw())
  self.com
}

///|
pub fn ComObject::is_closed(self : ComObject) -> Bool {
  self.closed.val
}

///|
/// Current reference count of the native object (tests; 0 after `close` when
/// nobody else holds it).
pub fn ComObject::ref_count(self : ComObject) -> Int32 {
  if self.closed.val {
    0
  } else {
    defer keep_alive_com(self.com)
    comobj_refs_ffi(self.com.raw())
  }
}

///|
pub impl AsComPtr for ComObject with fn as_com_ptr(self) {
  self.com
}

///|
pub extend ComObject with AsComPtr::{as_com_ptr, tap}

///|
/// Native MoonBit-implemented COM objects still referenced (leak checks).
pub fn live_com_objects() -> Int64 {
  live_comobjs_ffi()
}

///|
/// `ComObject`s not yet closed (leak checks).
pub fn live_com_object_handlers() -> Int32 {
  drain_deferred_releases()
  match comobj_slots.val {
    Some(m) => m.length()
    None => 0
  }
}

///|
/// Decode a borrowed raw `HSTRING` argument (no ownership taken).
pub fn hstring_arg(raw : UInt64) -> String {
  hstring_raw_to_string_ffi(raw)
}

///|
/// A new raw `HSTRING` for a COM out / retval parameter; ownership passes to
/// the caller, so it is not counted by `live_hstrings`. `0` for `""`.
pub fn hstring_result(s : String) -> UInt64 raise Win32Failure {
  let raw = hstring_raw_from_string_ffi(s)
  check_hresult(hstring_last_hr_ffi())
  raw
}

///|
/// Hand an owned interface out through a COM out / retval pointer: the caller
/// receives a new reference and `p` is released.
pub fn com_result(p : ComPtr) -> UInt64 {
  ignore(winrt_ev_addref_ffi(p.raw()))
  let raw = p.raw()
  ignore(p.release())
  raw
}

///|
/// Write a raw 64-bit result through an out pointer (`E_POINTER` for null).
pub fn write_result_u64(ptr : UInt64, v : UInt64) -> Unit raise Win32Failure {
  if ptr == 0UL {
    raise_hresult(0x80004003)
  }
  ptr_write_u64(ptr, v)
}

///|
/// Write a 32-bit result through an out pointer (`E_POINTER` for null).
pub fn write_result_u32(ptr : UInt64, v : UInt32) -> Unit raise Win32Failure {
  if ptr == 0UL {
    raise_hresult(0x80004003)
  }
  ptr_write_u32(ptr, v)
}

///|
/// Write a 16-bit result through an out pointer (`E_POINTER` for null).
pub fn write_result_u16(ptr : UInt64, v : UInt16) -> Unit raise Win32Failure {
  if ptr == 0UL {
    raise_hresult(0x80004003)
  }
  ptr_write_u16(ptr, v)
}

///|
/// Write an 8-bit result (e.g. `Boolean`) through an out pointer.
pub fn write_result_u8(ptr : UInt64, v : Byte) -> Unit raise Win32Failure {
  if ptr == 0UL {
    raise_hresult(0x80004003)
  }
  ptr_write_u8(ptr, v)
}
