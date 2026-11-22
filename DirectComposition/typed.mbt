///|
/// Typed helpers over DirectComposition sys bindings (`dcomp.lib`).

///|
#cfg(platform="windows")
fn dcomp_out_com(
  out : Bytes,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  match @Win32Runtime.ComPtr::from_raw(@Win32Runtime.read_u64_le(out, 0)) {
    Some(p) => p
    None => @Win32Runtime.raise_hresult(0x80004003U.reinterpret_as_int())
  }
}

///|
/// `DCompositionCreateDevice(dxgi_device, iid)` returning an owned `ComPtr`.
#cfg(platform="windows")
pub fn create_device(
  dxgi_device : UInt64,
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let iid_bytes = iid.to_bytes()
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(iid_bytes)
  defer @Win32Runtime.keep_alive(out)
  let hr = d_composition_create_device(dxgi_device, iid_bytes, out)
  @Win32Runtime.check_hresult(hr)
  dcomp_out_com(out)
}

///|
#cfg(not(platform="windows"))
pub fn create_device(
  dxgi_device : UInt64,
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  ignore(dxgi_device)
  ignore(iid)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}

///|
/// `DCompositionCreateDevice2(rendering_device, iid)` returning an owned `ComPtr`.
#cfg(platform="windows")
pub fn create_device2(
  rendering_device : UInt64,
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let iid_bytes = iid.to_bytes()
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(iid_bytes)
  defer @Win32Runtime.keep_alive(out)
  let hr = d_composition_create_device2(rendering_device, iid_bytes, out)
  @Win32Runtime.check_hresult(hr)
  dcomp_out_com(out)
}

///|
#cfg(not(platform="windows"))
pub fn create_device2(
  rendering_device : UInt64,
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  ignore(rendering_device)
  ignore(iid)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}

///|
/// `DCompositionCreateDevice3(rendering_device, iid)` returning an owned `ComPtr`.
#cfg(platform="windows")
pub fn create_device3(
  rendering_device : UInt64,
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let iid_bytes = iid.to_bytes()
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(iid_bytes)
  defer @Win32Runtime.keep_alive(out)
  let hr = d_composition_create_device3(rendering_device, iid_bytes, out)
  @Win32Runtime.check_hresult(hr)
  dcomp_out_com(out)
}

///|
#cfg(not(platform="windows"))
pub fn create_device3(
  rendering_device : UInt64,
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  ignore(rendering_device)
  ignore(iid)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}

///|
/// `DCompositionCreateDevice2(rendering_device, IID_IDCompositionDesktopDevice)`
/// returning a typed `IDCompositionDesktopDevice`.
#cfg(platform="windows")
pub fn create_desktop_device(
  rendering_device? : UInt64 = 0UL,
) -> IDCompositionDesktopDevice raise @Win32Runtime.Win32Failure {
  IDCompositionDesktopDevice::from_com_ptr(
    create_device2(rendering_device, iid_id_composition_desktop_device()),
  )
}

///|
#cfg(not(platform="windows"))
pub fn create_desktop_device(
  rendering_device? : UInt64 = 0UL,
) -> IDCompositionDesktopDevice raise @Win32Runtime.Win32Failure {
  ignore(rendering_device)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}
