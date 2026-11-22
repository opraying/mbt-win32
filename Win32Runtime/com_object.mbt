///|
/// COM objects implemented in MoonBit (`com_object.c`): a free-threaded
/// object with a shared vtable of generic thunks that forward each method call
/// (up to six integer / pointer arguments, read as `UInt64`) to a MoonBit
/// closure. Generated WinRT wrappers build these with `IFoo::implement`
/// (`[winrt] implement`); `ComObject::new` is the untyped core.
///
/// GIL model: as `WinRtDelegate` (a GIL source until `close()`; calls from
/// other threads run when MoonBit parks in a GIL-releasing call; calls made
/// by MoonBit itself through a `ComPtr` run synchronously).
///
/// Leak counters: `live_com_objects()` (native objects still referenced) and
/// `live_com_object_handlers()` (registered closure tables: objects not yet
/// closed, or handed over with `into_com` and still referenced).

///|
#borrow(iids16, name)
extern "C" fn comobj_new_ffi(
  iids16 : Bytes,
  n_iids : Int,
  n_methods : Int,
  inspectable : Int,
  name : String,
  slot : UInt64,
) -> UInt64 = "win32_comobj_new"

///|
extern "C" fn comobj_bind_dispatch_ffi(
  cb : FuncRef[
    (UInt64, Int, UInt64, UInt64, UInt64, UInt64, UInt64, UInt64) -> Int,
  ],
) -> Unit = "win32_comobj_bind_dispatch"

///|
extern "C" fn comobj_detach_ffi(raw : UInt64) -> Unit = "win32_comobj_detach"

///|
extern "C" fn comobj_hand_over_ffi(raw : UInt64) -> Unit = "win32_comobj_hand_over"

///|
extern "C" fn comobj_refs_ffi(raw : UInt64) -> Int = "win32_comobj_refs"

///|
extern "C" fn live_comobjs_ffi() -> Int64 = "win32_live_comobjs"

///|
extern "C" fn hstring_raw_to_string_ffi(raw : UInt64) -> String = "win32_hstring_raw_to_string"

///|
#borrow(s)
extern "C" fn hstring_raw_from_string_ffi(s : String) -> UInt64 = "win32_hstring_raw_from_string"

///|
extern "C" fn hstring_last_hr_ffi() -> Int = "win32_hstring_last_hr"

///|
/// One method of a MoonBit COM object: receives the call's six raw argument
/// slots (`args[0]` is the first parameter after `this`; out / retval
/// parameters are pointers to write through) and returns normally for
/// `S_OK`; a raised `HResultError(hr)` / `Win32ErrorCode(e)` becomes the
/// returned `HRESULT`.
pub type ComMethod = (FixedArray[UInt64]) -> Unit raise Win32Failure

///|
let comobj_slots : Map[UInt64, Array[ComMethod]] = Map([])

///|
let comobj_next : Ref[UInt64] = { val: 1UL }

///|
let comobj_bound : Ref[Bool] = { val: false }

///|
/// `E_NOTIMPL`, for methods an implementation leaves out.
pub const E_NOTIMPL : Int = 0x80004001

///|
/// Runs with the GIL held (from a native thunk).
fn comobj_dispatch(
  slot : UInt64,
  index : Int,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
) -> Int {
  if index < 0 {
    comobj_slots.remove(slot)
    return 0
  }
  guard comobj_slots.get(slot) is Some(methods) && index < methods.length() else {
    return E_NOTIMPL
  }
  let f = methods[index]
  f([a1, a2, a3, a4, a5, a6]) catch {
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
/// Create an object whose vtable method `i` (after `IUnknown`, or after
/// `IInspectable` when `inspectable`) runs `methods[i]`. `QueryInterface`
/// answers `IUnknown`, `IAgileObject`, `IInspectable` (when inspectable) and
/// each of `iids` (one inheritance chain sharing this vtable; at most 8).
/// `class_name` is reported by `GetRuntimeClassName`. At most 64 methods
/// (61 when inspectable). Raises `E_INVALIDARG` beyond these limits.
pub fn ComObject::new(
  iids : Array[Guid],
  methods : Array[ComMethod],
  inspectable? : Bool = false,
  class_name? : String = "",
) -> ComObject raise Win32Failure {
  if !comobj_bound.val {
    comobj_bound.val = true
    comobj_bind_dispatch_ffi(fn(slot, m, a1, a2, a3, a4, a5, a6) {
      comobj_dispatch(slot, m, a1, a2, a3, a4, a5, a6)
    })
  }
  let buf = FixedArray::make(iids.length() * 16, b'\x00')
  for i, g in iids {
    let b = g.to_bytes()
    for j in 0..<16 {
      buf[i * 16 + j] = b[j]
    }
  }
  let slot = comobj_next.val
  let raw = comobj_new_ffi(
    Bytes::from_array(buf),
    iids.length(),
    methods.length(),
    if inspectable { 1 } else { 0 },
    class_name,
    slot,
  )
  guard ComPtr::from_raw(raw) is Some(com) else {
    raise_hresult(0x80070057) // E_INVALIDARG
  }
  comobj_next.val = slot + 1UL
  comobj_slots[slot] = methods.copy()
  { com, slot, closed: { val: false } }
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
    self.closed.val = true
    comobj_detach_ffi(self.com.raw())
    comobj_slots.remove(self.slot)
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
pub fn ComObject::ref_count(self : ComObject) -> Int {
  if self.closed.val {
    0
  } else {
    comobj_refs_ffi(self.com.raw())
  }
}

///|
/// Native MoonBit-implemented COM objects still referenced (leak checks).
pub fn live_com_objects() -> Int64 {
  live_comobjs_ffi()
}

///|
/// `ComObject`s not yet closed (leak checks).
pub fn live_com_object_handlers() -> Int {
  comobj_slots.length()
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
pub fn write_result_u32(ptr : UInt64, v : UInt) -> Unit raise Win32Failure {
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