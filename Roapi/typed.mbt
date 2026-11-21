///|
/// Typed helpers over Roapi sys bindings (`runtimeobject.lib`).

///|
pub const RO_INIT_SINGLETHREADED : Int32 = 0

///|
pub const RO_INIT_MULTITHREADED : Int32 = 1

///|
#cfg(platform="windows")
#borrow(instance)
extern "C" fn ro_activate_instance_ffi(
  activatable_class_id : UInt64,
  instance : FixedArray[Byte],
) -> Int32 = "RoActivateInstance"

///|
#cfg(platform="windows")
#borrow(iid, factory)
extern "C" fn ro_get_activation_factory_ffi(
  activatable_class_id : UInt64,
  iid : Bytes,
  factory : FixedArray[Byte],
) -> Int32 = "RoGetActivationFactory"

///|
#cfg(platform="windows")
pub fn ro_init_sta() -> Unit raise @Win32Runtime.Win32Failure {
  let hr = ro_initialize(RO_INIT_SINGLETHREADED)
  @Win32Runtime.check_hresult(hr)
}

///|
#cfg(not(platform="windows"))
pub fn ro_init_sta() -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
}

///|
#cfg(platform="windows")
pub fn ro_init_mta() -> Unit raise @Win32Runtime.Win32Failure {
  let hr = ro_initialize(RO_INIT_MULTITHREADED)
  @Win32Runtime.check_hresult(hr)
}

///|
#cfg(not(platform="windows"))
pub fn ro_init_mta() -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
}

///|
#cfg(platform="windows")
pub fn ro_uninit() -> Unit {
  ro_uninitialize()
}

///|
#cfg(not(platform="windows"))
pub fn ro_uninit() -> Unit {
  ()
}

///|
/// Activate a WinRT runtime class by full class name (e.g.
/// `"Windows.Foundation.Collections.PropertySet"`), returning an owned
/// `IInspectable` `ComPtr`.
#cfg(platform="windows")
pub fn ro_activate_instance(
  class_id : String,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let hstr = @Win32Runtime.HString::from_string(class_id)
  defer hstr.delete()
  let out8 = FixedArray::make(8, b'\x00')
  let hr = ro_activate_instance_ffi(hstr.raw_ptr(), out8)
  @Win32Runtime.check_hresult(hr)
  let raw = @Win32Runtime.read_u64_le(Bytes::from_array(out8), 0)
  match @Win32Runtime.ComPtr::from_raw(raw) {
    Some(ptr) => ptr
    None => {
      @Win32Runtime.check_hresult(0x80004003U.reinterpret_as_int())
      abort("unreachable")
    }
  }
}

///|
#cfg(not(platform="windows"))
pub fn ro_activate_instance(
  class_id : String,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  ignore(class_id)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
  abort("unreachable")
}

///|
/// Retrieve the WinRT activation factory for `class_id` implementing `iid`,
/// returning an owned `ComPtr`.
#cfg(platform="windows")
pub fn ro_get_activation_factory(
  class_id : String,
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let hstr = @Win32Runtime.HString::from_string(class_id)
  defer hstr.delete()
  let iid_bytes = iid.to_bytes()
  let out8 = FixedArray::make(8, b'\x00')
  let hr = ro_get_activation_factory_ffi(hstr.raw_ptr(), iid_bytes, out8)
  @Win32Runtime.check_hresult(hr)
  let raw = @Win32Runtime.read_u64_le(Bytes::from_array(out8), 0)
  match @Win32Runtime.ComPtr::from_raw(raw) {
    Some(ptr) => ptr
    None => {
      @Win32Runtime.check_hresult(0x80004003U.reinterpret_as_int())
      abort("unreachable")
    }
  }
}

///|
#cfg(not(platform="windows"))
pub fn ro_get_activation_factory(
  class_id : String,
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  ignore(class_id)
  ignore(iid)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
  abort("unreachable")
}

///|
/// Call `IInspectable::GetRuntimeClassName` (vtable slot 4), adopt the
/// returned `HSTRING` via `HString::from_raw`, decode it to a `String`, and
/// deterministically delete the `HSTRING`.
pub fn inspectable_runtime_class_name(
  obj : @Win32Runtime.ComPtr,
) -> String raise @Win32Runtime.Win32Failure {
  let out8 = FixedArray::make(8, b'\x00')
  let hr = obj.call1(4, @Win32Runtime.fixed_bytes_ptr(out8))
  @Win32Runtime.check_hresult(hr)
  let raw_hstr = @Win32Runtime.read_u64_le(Bytes::from_array(out8), 0)
  let hstr = @Win32Runtime.HString::from_raw(raw_hstr)
  defer hstr.delete()
  hstr.to_string()
}
