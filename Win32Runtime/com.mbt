///|
/// COM `GUID` / `IUnknown` / vtable dispatch foundation
/// (mirrors objc2 `Object` + `send.m` trampolines and jni `JObject` + `invoke_*`).
///
/// `ComPtr` holds a `+1` COM interface pointer managed by a MoonBit external
/// object finalizer (`IUnknown::Release`). `clone()` calls `AddRef`;
/// `query_interface(iid)` calls `QueryInterface`; `call0`..`call12` (integer
/// args) and `callf_*` / `callf12_*` (integer + `Float`/`Double` args) invoke
/// arbitrary vtable slots while releasing the MoonBit GIL.

///|
/// Windows `GUID` (16-byte binary layout: `u32 LE, u16 LE, u16 LE, [u8; 8]`).
/// `data4` must hold 8 bytes (`to_bytes` zero-pads / truncates otherwise).
/// Shows as `00000000-0000-0000-c000-000000000046`; usable as a `Map` key.
#derive(Eq, Hash, Debug)
pub(all) struct Guid {
  data1 : UInt32
  data2 : UInt16
  data3 : UInt16
  data4 : Bytes
}

///|
pub extend Guid with Eq::{equal, not_equal}

///|
pub extend Guid with Hash::{hash_combine, hash}

///|
pub extend Guid with @debug.Debug::{to_repr}

///|
pub impl Show for Guid with fn output(self, logger) {
  logger.write_string(self.to_string())
}

///|
pub extend Guid with Show::{output}

///|
/// Build a `Guid` from its `Data1`..`Data3` fields and the 8 `Data4` bytes.
pub fn Guid::new(
  data1 : UInt32,
  data2 : UInt16,
  data3 : UInt16,
  d4_0 : Byte,
  d4_1 : Byte,
  d4_2 : Byte,
  d4_3 : Byte,
  d4_4 : Byte,
  d4_5 : Byte,
  d4_6 : Byte,
  d4_7 : Byte,
) -> Guid {
  let d4 = Bytes::from_array([d4_0, d4_1, d4_2, d4_3, d4_4, d4_5, d4_6, d4_7])
  { data1, data2, data3, data4: d4, }
}

///|
/// Encode as 16-byte Windows `GUID` binary layout.
pub fn Guid::to_bytes(self : Guid) -> Bytes {
  let buf = FixedArray::make(16, b'\x00')
  write_u32_le(buf, 0, self.data1)
  write_u16_le(buf, 4, self.data2)
  write_u16_le(buf, 6, self.data3)
  let mut i = 0
  while i < 8 && i < self.data4.length() {
    buf[8 + i] = self.data4[i]
    i = i + 1
  }
  Bytes::from_array(buf)
}

///|
/// Decode a 16-byte little-endian GUID at `off` of a scratch buffer (an
/// `[out] GUID*` filled by the callee) without an intermediate `Bytes` copy.
/// `None` when fewer than 16 bytes remain.
pub fn Guid::from_fixed(b : FixedArray[Byte], off : Int32) -> Guid? {
  if off < 0 || b.length() - off < 16 {
    return None
  }
  Some({
    data1: read_u32_le_fixed(b, off),
    data2: read_u16_le_fixed(b, off + 4),
    data3: read_u16_le_fixed(b, off + 6),
    data4: Bytes::makei(8, i => b[off + 8 + i]),
  })
}

///|
/// Decode from 16-byte Windows `GUID` binary layout.
pub fn Guid::from_bytes(b : Bytes) -> Guid? {
  if b.length() < 16 {
    return None
  }
  let d1 = read_u32_le(b, 0)
  let d2 = read_u16_le(b, 4)
  let d3 = read_u16_le(b, 6)
  let d4 = FixedArray::make(8, b'\x00')
  let mut i = 0
  while i < 8 {
    d4[i] = b[8 + i]
    i = i + 1
  }
  Some({ data1: d1, data2: d2, data3: d3, data4: Bytes::from_array(d4), })
}

///|
/// `IID_IUnknown` = `{00000000-0000-0000-C000-000000000046}`.
pub fn iid_iunknown() -> Guid {
  Guid::new(
    0U, 0, 0, b'\xC0', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00', b'\x46',
  )
}

///|
/// Owned (`+1`) COM interface pointer; the C finalizer calls `IUnknown::Release`.
/// `release()` is idempotent, `clone()` calls `AddRef`.
pub type ComPtr

///|
extern "C" fn win32_com_wrap_ffi(raw : UInt64) -> ComPtr = "win32_com_wrap"

///|
#borrow(p)
extern "C" fn win32_com_raw_ffi(p : ComPtr) -> UInt64 = "win32_com_raw"

///|
#borrow(p)
extern "C" fn win32_com_is_null_ffi(p : ComPtr) -> Int32 = "win32_com_is_null"

///|
#borrow(p)
extern "C" fn win32_com_clone_ffi(p : ComPtr) -> ComPtr = "win32_com_clone"

///|
#borrow(p)
extern "C" fn win32_com_release_ffi(p : ComPtr) -> UInt32 = "win32_com_release"

///|
#borrow(p, iid)
extern "C" fn win32_com_qi_raw_ffi(p : ComPtr, iid : Bytes) -> UInt64 = "win32_com_query_interface_raw"

///|
extern "C" fn win32_last_com_hr_ffi() -> Int32 = "win32_last_com_hr"

///|
extern "C" fn win32_com_out_slot_alloc_ffi() -> UInt64 = "win32_com_out_slot_alloc"

///|
extern "C" fn win32_com_out_slot_free_ffi(addr : UInt64) -> Unit = "win32_com_out_slot_free"

///|
extern "C" fn win32_com_out_slot_read_u64_ffi(addr : UInt64) -> UInt64 = "win32_com_out_slot_read_u64"

///|
extern "C" fn win32_com_out_slot_read_f64_ffi(addr : UInt64) -> Double = "win32_com_out_slot_read_f64"

///|
extern "C" fn win32_com_out_slot_read_f32_ffi(addr : UInt64) -> Float = "win32_com_out_slot_read_f32"

///|
#borrow(p)
extern "C" fn win32_com_call_out_ptr_0_ffi(p : ComPtr, slot : Int32) -> UInt64 = "win32_com_call_out_ptr_0"

///|
#borrow(p)
extern "C" fn win32_com_call_out_ptr_1_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
) -> UInt64 = "win32_com_call_out_ptr_1"

///|
#borrow(p)
extern "C" fn win32_com_call_out_ptr_2_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
) -> UInt64 = "win32_com_call_out_ptr_2"

///|
extern "C" fn win32_live_com_ptrs_ffi() -> Int64 = "win32_live_com_ptrs"

///|
#borrow(p)
extern "C" fn win32_keep_alive_com_ffi(p : ComPtr) -> Unit = "win32_keep_alive_com"

///|
#borrow(p)
extern "C" fn win32_com_call_0_ffi(p : ComPtr, slot : Int32) -> Int32 = "win32_com_call_0"

///|
#borrow(p)
extern "C" fn win32_com_call_1_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
) -> Int32 = "win32_com_call_1"

///|
#borrow(p)
extern "C" fn win32_com_call_2_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
) -> Int32 = "win32_com_call_2"

///|
#borrow(p)
extern "C" fn win32_com_call_3_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
) -> Int32 = "win32_com_call_3"

///|
#borrow(p)
extern "C" fn win32_com_call_4_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
) -> Int32 = "win32_com_call_4"

///|
#borrow(p)
extern "C" fn win32_com_call_5_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
) -> Int32 = "win32_com_call_5"

///|
#borrow(p)
extern "C" fn win32_com_call_6_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
) -> Int32 = "win32_com_call_6"

///|
#borrow(p)
extern "C" fn win32_com_callf_i64_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  fp_mask : Int32,
) -> Int64 = "win32_com_callf_i64"

///|
#borrow(p)
extern "C" fn win32_com_callf_f32_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  fp_mask : Int32,
) -> Float = "win32_com_callf_f32"

///|
#borrow(p)
extern "C" fn win32_com_callf_f64_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  fp_mask : Int32,
) -> Double = "win32_com_callf_f64"

///|
#borrow(p)
extern "C" fn win32_com_call_7_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
) -> Int32 = "win32_com_call_7"

///|
#borrow(p)
extern "C" fn win32_com_call_8_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
  a7 : UInt64,
) -> Int32 = "win32_com_call_8"

///|
#borrow(p)
extern "C" fn win32_com_call_9_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
  a7 : UInt64,
  a8 : UInt64,
) -> Int32 = "win32_com_call_9"

///|
#borrow(p)
extern "C" fn win32_com_call_10_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
  a7 : UInt64,
  a8 : UInt64,
  a9 : UInt64,
) -> Int32 = "win32_com_call_10"

///|
#borrow(p)
extern "C" fn win32_com_call_11_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
  a7 : UInt64,
  a8 : UInt64,
  a9 : UInt64,
  a10 : UInt64,
) -> Int32 = "win32_com_call_11"

///|
#borrow(p)
extern "C" fn win32_com_call_12_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
  a7 : UInt64,
  a8 : UInt64,
  a9 : UInt64,
  a10 : UInt64,
  a11 : UInt64,
) -> Int32 = "win32_com_call_12"

///|
#borrow(p)
extern "C" fn win32_com_callf12_i64_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
  a7 : UInt64,
  a8 : UInt64,
  a9 : UInt64,
  a10 : UInt64,
  a11 : UInt64,
  fp_mask : Int32,
) -> Int64 = "win32_com_callf12_i64"

///|
#borrow(p)
extern "C" fn win32_com_callf12_f32_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
  a7 : UInt64,
  a8 : UInt64,
  a9 : UInt64,
  a10 : UInt64,
  a11 : UInt64,
  fp_mask : Int32,
) -> Float = "win32_com_callf12_f32"

///|
#borrow(p)
extern "C" fn win32_com_callf12_f64_ffi(
  p : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
  a7 : UInt64,
  a8 : UInt64,
  a9 : UInt64,
  a10 : UInt64,
  a11 : UInt64,
  fp_mask : Int32,
) -> Double = "win32_com_callf12_f64"

///|
/// Adopt an already-owned (`+1`) raw COM interface pointer.
/// Returns `None` if `raw == 0UL`.
pub fn ComPtr::from_raw(raw : UInt64) -> ComPtr? {
  if raw == 0UL {
    None
  } else {
    Some(win32_com_wrap_ffi(raw))
  }
}

///|
/// Raw interface address (`0` once released); keep `self` alive while it is used
/// (`defer keep_alive_com(p)`).
pub fn ComPtr::raw(self : ComPtr) -> UInt64 {
  win32_com_raw_ffi(self)
}

///|
/// `true` once released (or when wrapping NULL).
pub fn ComPtr::is_null(self : ComPtr) -> Bool {
  win32_com_is_null_ffi(self) != 0
}

///|
/// Increment the COM reference count (`IUnknown::AddRef`) and return a new
/// owned `ComPtr`.
pub fn ComPtr::clone(self : ComPtr) -> ComPtr {
  win32_com_clone_ffi(self)
}

///|
/// Deterministically release the COM pointer (`IUnknown::Release`).
/// Idempotent: subsequent calls return `0U`.
pub fn ComPtr::release(self : ComPtr) -> UInt32 {
  win32_com_release_ffi(self)
}

///|
/// `IUnknown::QueryInterface` (vtable slot 0) via zero-heap-allocation C stack out-slot.
pub fn ComPtr::query_interface(
  self : ComPtr,
  iid : Guid,
) -> ComPtr raise Win32Failure {
  let iid_bytes = iid.to_bytes()
  let raw = win32_com_qi_raw_ffi(self, iid_bytes)
  if raw == 0UL {
    raise_hresult(win32_last_com_hr_ffi())
  }
  win32_com_wrap_ffi(raw)
}

///|
/// Allocate a thread-local 8-byte COM out-parameter slot (16-deep TLS stack
/// with heap fallback for deep re-entrancy) to avoid per-call `FixedArray`
/// heap allocations in generated `*_checked` COM methods.
pub fn com_out_slot_alloc() -> UInt64 {
  win32_com_out_slot_alloc_ffi()
}

///|
/// Release a slot obtained from `com_out_slot_alloc` in LIFO `defer` order.
pub fn com_out_slot_free(addr : UInt64) -> Unit {
  win32_com_out_slot_free_ffi(addr)
}

///|
/// Read an 8-byte unsigned value from a `com_out_slot_alloc` slot.
pub fn com_out_slot_read_u64(addr : UInt64) -> UInt64 {
  win32_com_out_slot_read_u64_ffi(addr)
}

///|
/// Read an 8-byte signed `Int64` from a `com_out_slot_alloc` slot.
pub fn com_out_slot_read_i64(addr : UInt64) -> Int64 {
  win32_com_out_slot_read_u64_ffi(addr).reinterpret_as_int64()
}

///|
/// Read a 4-byte `UInt32` from a `com_out_slot_alloc` slot.
pub fn com_out_slot_read_u32(addr : UInt64) -> UInt32 {
  win32_com_out_slot_read_u64_ffi(addr).to_uint()
}

///|
/// Read a 4-byte `Int32` from a `com_out_slot_alloc` slot.
pub fn com_out_slot_read_i32(addr : UInt64) -> Int32 {
  win32_com_out_slot_read_u64_ffi(addr).to_uint().reinterpret_as_int()
}

///|
/// Read a 2-byte `UInt16` from a `com_out_slot_alloc` slot.
pub fn com_out_slot_read_u16(addr : UInt64) -> UInt16 {
  win32_com_out_slot_read_u64_ffi(addr).to_uint().to_uint16()
}

///|
/// Read a 2-byte `Int16` from a `com_out_slot_alloc` slot.
pub fn com_out_slot_read_i16(addr : UInt64) -> Int16 {
  Int16::from_int(
    win32_com_out_slot_read_u64_ffi(addr).to_uint().reinterpret_as_int() <<
    16 >>
    16,
  )
}

///|
/// Read a 4-byte `Float` from a `com_out_slot_alloc` slot.
pub fn com_out_slot_read_f32(addr : UInt64) -> Float {
  win32_com_out_slot_read_f32_ffi(addr)
}

///|
/// Read an 8-byte `Double` from a `com_out_slot_alloc` slot.
pub fn com_out_slot_read_f64(addr : UInt64) -> Double {
  win32_com_out_slot_read_f64_ffi(addr)
}

///|
/// Call vtable `slot` taking a single trailing `void **` out-parameter on the C
/// stack and return the wrapped `+1` `ComPtr` (zero MoonBit heap allocation).
pub fn ComPtr::call_out_ptr_0(
  self : ComPtr,
  slot : Int32,
) -> ComPtr raise Win32Failure {
  let raw = win32_com_call_out_ptr_0_ffi(self, slot)
  if raw == 0UL {
    raise_hresult(win32_last_com_hr_ffi())
  }
  win32_com_wrap_ffi(raw)
}

///|
/// Call vtable `slot` with 1 input argument + trailing `void **` C stack out-slot.
pub fn ComPtr::call_out_ptr_1(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
) -> ComPtr raise Win32Failure {
  let raw = win32_com_call_out_ptr_1_ffi(self, slot, a0)
  if raw == 0UL {
    raise_hresult(win32_last_com_hr_ffi())
  }
  win32_com_wrap_ffi(raw)
}

///|
/// Call vtable `slot` with 2 input arguments + trailing `void **` C stack out-slot.
pub fn ComPtr::call_out_ptr_2(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
) -> ComPtr raise Win32Failure {
  let raw = win32_com_call_out_ptr_2_ffi(self, slot, a0, a1)
  if raw == 0UL {
    raise_hresult(win32_last_com_hr_ffi())
  }
  win32_com_wrap_ffi(raw)
}

///|
/// Call vtable `slot` with no arguments besides `this`, releasing the MoonBit GIL;
/// returns the 32-bit result (`HRESULT` for most methods).
pub fn ComPtr::call0(self : ComPtr, slot : Int32) -> Int32 {
  win32_com_call_0_ffi(self, slot)
}

///|
/// Call vtable `slot` with 1 integer/pointer argument (see `call0`).
pub fn ComPtr::call1(self : ComPtr, slot : Int32, a0 : UInt64) -> Int32 {
  win32_com_call_1_ffi(self, slot, a0)
}

///|
/// Call vtable `slot` with 2 integer/pointer arguments (see `call0`).
pub fn ComPtr::call2(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
) -> Int32 {
  win32_com_call_2_ffi(self, slot, a0, a1)
}

///|
/// Call vtable `slot` with 3 integer/pointer arguments (see `call0`).
pub fn ComPtr::call3(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
) -> Int32 {
  win32_com_call_3_ffi(self, slot, a0, a1, a2)
}

///|
/// Call vtable `slot` with 4 integer/pointer arguments (see `call0`).
pub fn ComPtr::call4(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
) -> Int32 {
  win32_com_call_4_ffi(self, slot, a0, a1, a2, a3)
}

///|
/// Call vtable `slot` with 5 integer/pointer arguments (see `call0`).
pub fn ComPtr::call5(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
) -> Int32 {
  win32_com_call_5_ffi(self, slot, a0, a1, a2, a3, a4)
}

///|
/// Call vtable `slot` with 6 integer/pointer arguments (see `call0`).
pub fn ComPtr::call6(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
) -> Int32 {
  win32_com_call_6_ffi(self, slot, a0, a1, a2, a3, a4, a5)
}

///|
/// Call vtable `slot` with 7 integer/pointer arguments (see `call0`).
pub fn ComPtr::call7(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
) -> Int32 {
  win32_com_call_7_ffi(self, slot, a0, a1, a2, a3, a4, a5, a6)
}

///|
/// Call vtable `slot` with 8 integer/pointer arguments (see `call0`).
pub fn ComPtr::call8(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
  a7 : UInt64,
) -> Int32 {
  win32_com_call_8_ffi(self, slot, a0, a1, a2, a3, a4, a5, a6, a7)
}

///|
/// Call vtable `slot` with 9 integer/pointer arguments (see `call0`).
pub fn ComPtr::call9(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
  a7 : UInt64,
  a8 : UInt64,
) -> Int32 {
  win32_com_call_9_ffi(self, slot, a0, a1, a2, a3, a4, a5, a6, a7, a8)
}

///|
/// Call vtable `slot` with 10 integer/pointer arguments (see `call0`).
pub fn ComPtr::call10(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
  a7 : UInt64,
  a8 : UInt64,
  a9 : UInt64,
) -> Int32 {
  win32_com_call_10_ffi(self, slot, a0, a1, a2, a3, a4, a5, a6, a7, a8, a9)
}

///|
/// Call vtable `slot` with 11 integer/pointer arguments (see `call0`).
pub fn ComPtr::call11(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
  a7 : UInt64,
  a8 : UInt64,
  a9 : UInt64,
  a10 : UInt64,
) -> Int32 {
  win32_com_call_11_ffi(self, slot, a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10)
}

///|
/// Call vtable `slot` with 12 integer/pointer arguments (see `call0`).
pub fn ComPtr::call12(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
  a7 : UInt64,
  a8 : UInt64,
  a9 : UInt64,
  a10 : UInt64,
  a11 : UInt64,
) -> Int32 {
  win32_com_call_12_ffi(
    self, slot, a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11,
  )
}

///|
/// `callf_i64` for vtable methods with up to 12 arguments (`a6`..`a11` are
/// MSVC x64 stack slots; pad unused args with `0UL`).
pub fn ComPtr::callf12_i64(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
  a7 : UInt64,
  a8 : UInt64,
  a9 : UInt64,
  a10 : UInt64,
  a11 : UInt64,
  fp_mask : Int32,
) -> Int64 {
  win32_com_callf12_i64_ffi(
    self, slot, a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, fp_mask,
  )
}

///|
/// `callf_f32` for vtable methods with up to 12 arguments.
pub fn ComPtr::callf12_f32(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
  a7 : UInt64,
  a8 : UInt64,
  a9 : UInt64,
  a10 : UInt64,
  a11 : UInt64,
  fp_mask : Int32,
) -> Float {
  win32_com_callf12_f32_ffi(
    self, slot, a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, fp_mask,
  )
}

///|
/// `callf_f64` for vtable methods with up to 12 arguments.
pub fn ComPtr::callf12_f64(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  a6 : UInt64,
  a7 : UInt64,
  a8 : UInt64,
  a9 : UInt64,
  a10 : UInt64,
  a11 : UInt64,
  fp_mask : Int32,
) -> Double {
  win32_com_callf12_f64_ffi(
    self, slot, a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, fp_mask,
  )
}

///|
/// Pointer identity on the raw interface address. COM identity rules say two
/// interface pointers name the same object only if their `IUnknown` pointers
/// match; compare `query_interface(iid_iunknown())` results for that.
pub impl Eq for ComPtr with fn equal(self, other) {
  self.raw() == other.raw()
}

///|
pub extend ComPtr with Eq::{equal, not_equal}

///|
/// Hash of the raw interface address (consistent with `Eq`).
pub impl Hash for ComPtr with fn hash_combine(self, hasher) {
  hasher.combine_uint64(self.raw())
}

///|
pub extend ComPtr with Hash::{hash_combine, hash}

///|
/// `ComPtr(0x1f2e3d40)`.
pub impl Show for ComPtr with fn output(self, logger) {
  logger.write_string("ComPtr(0x\{self.raw().to_string(radix=16)})")
}

///|
pub extend ComPtr with Show::{output, to_string}

///|
pub impl @debug.Debug for ComPtr with fn to_repr(self) {
  @debug.Repr::ctor("ComPtr", [
    (None, @debug.Repr::literal("0x\{self.raw().to_string(radix=16)}")),
  ])
}

///|
pub extend ComPtr with @debug.Debug::{to_repr}

///|
/// Number of currently live (non-null, unreleased) `ComPtr` wrappers.
pub fn live_com_ptrs() -> Int64 {
  win32_live_com_ptrs_ffi()
}

///|
/// Prevent Perceus from dropping `p` (running `IUnknown::Release`) before this
/// point. Use after calling a COM/WinRT method that consumed `p.raw()`.
pub fn keep_alive_com(p : ComPtr) -> Unit {
  win32_keep_alive_com_ffi(p)
}

///|
/// Raw argument bits of a `Float` for `callf_*` (IEEE bits in the low 32 bits).
pub fn f32_arg(x : Float) -> UInt64 {
  x.reinterpret_as_uint().to_uint64()
}

///|
/// Raw argument bits of a `Double` for `callf_*`.
pub fn f64_arg(x : Double) -> UInt64 {
  x.reinterpret_as_uint64()
}

///|
/// Float-capable vtable call returning the raw 64-bit integer register
/// (truncate for `HRESULT`/`UInt32` returns). `a0`..`a5` are raw argument
/// bits (use `f32_arg` / `f64_arg` for floating args; pad unused args with
/// `0UL`); bit `i` of `fp_mask` marks `a_i` as `Float`/`Double`.
pub fn ComPtr::callf_i64(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  fp_mask : Int32,
) -> Int64 {
  win32_com_callf_i64_ffi(self, slot, a0, a1, a2, a3, a4, a5, fp_mask)
}

///|
/// Like `callf_i64` for methods returning `FLOAT` (`r4`).
pub fn ComPtr::callf_f32(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  fp_mask : Int32,
) -> Float {
  win32_com_callf_f32_ffi(self, slot, a0, a1, a2, a3, a4, a5, fp_mask)
}

///|
extern "C" fn win32_is_arm64_ffi() -> Int32 = "win32_is_arm64"

///|
/// `true` when the native C runtime was compiled for ARM64 (`_M_ARM64` / `__aarch64__`).
pub fn is_arm64() -> Bool {
  win32_is_arm64_ffi() != 0
}

///|
/// Win32 `PROPERTYKEY` / `DEVPROPKEY` (20 bytes: 16-byte `fmtid` GUID + 4-byte `pid`).
pub const SIZEOF_PROPERTYKEY : Int32 = 20

///|
pub(all) struct PropertyKey {
  fmtid : Guid
  pid : UInt32
}

///|
pub extend PropertyKey with Eq::{equal, not_equal}

///|
pub impl Eq for PropertyKey with fn equal(self, other) {
  self.fmtid == other.fmtid && self.pid == other.pid
}

///|
pub impl Hash for PropertyKey with fn hash_combine(self, hasher) {
  hasher.combine(self.fmtid)
  hasher.combine_uint(self.pid)
}

///|
pub extend PropertyKey with Hash::{hash_combine, hash}

///|
pub impl Show for PropertyKey with fn output(self, logger) {
  logger.write_string("PropertyKey(\{self.fmtid}, \{self.pid})")
}

///|
pub extend PropertyKey with Show::{output, to_string}

///|
pub impl @debug.Debug for PropertyKey with fn to_repr(self) {
  @debug.Repr::ctor("PropertyKey", [
    (Some("fmtid"), @debug.Repr::string(self.fmtid.to_string())),
    (Some("pid"), @debug.Repr::string(self.pid.to_string())),
  ])
}

///|
pub extend PropertyKey with @debug.Debug::{to_repr}

///|
pub fn PropertyKey::new(fmtid : Guid, pid : UInt32) -> PropertyKey {
  { fmtid, pid, }
}

///|
pub fn PropertyKey::to_bytes(self : PropertyKey) -> Bytes {
  let buf = FixedArray::make(20, b'\x00')
  let g = self.fmtid.to_bytes()
  for i in 0..<16 {
    buf[i] = g[i]
  }
  write_u32_le(buf, 16, self.pid)
  Bytes::from_array(buf)
}

///|
pub fn PropertyKey::from_bytes(b : Bytes, off~ : Int32 = 0) -> PropertyKey? {
  if off < 0 || off + 20 > b.length() {
    return None
  }
  let slice = Bytes::makei(16, i => b[off + i])
  match Guid::from_bytes(slice) {
    Some(fmtid) => Some({ fmtid, pid: read_u32_le(b, off + 16), })
    None => None
  }
}

///|
/// Trait implemented by COM/WinRT objects and wrappers exposing a borrowed `ComPtr`.
pub(open) trait AsComPtr {
  fn as_com_ptr(Self) -> ComPtr
  fn tap(Self, (Self) -> Unit) -> Self = _
}

///|
impl AsComPtr with fn tap(self, f) {
  f(self)
  self
}

///|
/// Side-effect chaining helper (supports `raise?` closures).
pub fn[T] tap(x : T, f : (T) -> Unit raise?) -> T raise? {
  f(x)
  x
}

///|
pub impl AsComPtr for ComPtr with fn as_com_ptr(self) {
  self
}

///|
pub extend ComPtr with AsComPtr::{as_com_ptr, tap}

///|
/// Trait implemented by generated COM interface wrappers to enable generic
/// `com_cast` / `ComPtr::query_as[T]`.
pub(open) trait ComInterface {
  fn com_iid(Unit) -> Guid
  fn com_from_ptr(ComPtr) -> Self
}

///|
/// Trait implemented by typed COM / WinRT interface wrappers for generic
/// factory creation (`create_factory_as[T : IsComInterface]`) and queries.
pub(open) trait IsComInterface {
  fn iid() -> Guid
  fn from_com_ptr(ComPtr) -> Self
  fn as_com_ptr(Self) -> ComPtr
}

///|
/// Query a `ComPtr` for typed COM interface `T`.
pub fn[T : ComInterface] ComPtr::query_as(
  self : ComPtr,
) -> T raise Win32Failure {
  T::com_from_ptr(self.query_interface(T::com_iid(())))
}

///|
/// Query a `ComPtr` for typed COM interface `T : IsComInterface`.
pub fn[T : IsComInterface] ComPtr::query_interface_as(
  self : ComPtr,
) -> T raise Win32Failure {
  T::from_com_ptr(self.query_interface(T::iid()))
}

///|
/// Like `callf_i64` for methods returning `DOUBLE` (`r8`).
pub fn ComPtr::callf_f64(
  self : ComPtr,
  slot : Int32,
  a0 : UInt64,
  a1 : UInt64,
  a2 : UInt64,
  a3 : UInt64,
  a4 : UInt64,
  a5 : UInt64,
  fp_mask : Int32,
) -> Double {
  win32_com_callf_f64_ffi(self, slot, a0, a1, a2, a3, a4, a5, fp_mask)
}

///|
/// `CLSCTX_INPROC_SERVER` (`0x1`) for `co_create_instance`.
pub const CLSCTX_INPROC_SERVER : UInt32 = 0x1U

///|
/// `CLSCTX_ALL` (`0x17`) for `co_create_instance`.
pub const CLSCTX_ALL : UInt32 = 0x17U

///|
extern "C" fn win32_co_initialize_ex_ffi(dw_co_init : UInt32) -> Int32 = "win32_co_initialize_ex"

///|
extern "C" fn win32_co_uninitialize_ffi() -> Unit = "win32_co_uninitialize"

///|
#borrow(clsid16, iid16)
extern "C" fn win32_co_create_instance_raw_ffi(
  clsid16 : Bytes,
  clsctx : UInt32,
  iid16 : Bytes,
) -> UInt64 = "win32_co_create_instance_raw"

///|
/// Initialize COM on the current thread (`CoInitializeEx`).
/// `multithreaded=false` uses `COINIT_APARTMENTTHREADED` (`0x2U`),
/// `multithreaded=true` uses `COINIT_MULTITHREADED` (`0x0U`).
/// Both `S_OK` (`0`) and `S_FALSE` (`1`) succeed.
pub fn co_initialize_apartment(
  multithreaded~ : Bool = false,
) -> Unit raise Win32Failure {
  let flags = if multithreaded { 0x0U } else { 0x2U }
  let hr = win32_co_initialize_ex_ffi(flags)
  check_hresult(hr)
}

///|
/// Uninitialize COM on the current thread (`CoUninitialize`).
pub fn co_uninitialize() -> Unit {
  win32_co_uninitialize_ffi()
}

///|
/// Create a COM object via `CoCreateInstance(clsid, NULL, clsctx, iid)`.
pub fn co_create_instance(
  clsid : Guid,
  iid : Guid,
  clsctx~ : UInt32 = CLSCTX_ALL,
) -> ComPtr raise Win32Failure {
  let clsid_b = clsid.to_bytes()
  let iid_b = iid.to_bytes()
  let raw = win32_co_create_instance_raw_ffi(clsid_b, clsctx, iid_b)
  if raw == 0UL {
    raise_hresult(win32_last_com_hr_ffi())
  }
  win32_com_wrap_ffi(raw)
}
