///|
/// Typed helpers over Dxgi sys bindings (`dxgi.lib`).
/// Note: `iid_idxgi_object`, `iid_idxgi_factory`, `iid_idxgi_factory1`,
/// `iid_idxgi_adapter`, `iid_idxgi_adapter1` and
/// `IDXGIObject` / `IDXGIFactory` / `IDXGIFactory1` / `IDXGIAdapter` / `IDXGIAdapter1`
/// are auto-projected in `dxgi.generated.mbt`.

///|
/// `IID_IDXGIFactory2` = `{50c83a1c-e072-4c48-87b0-3630fa36a6d0}`.
pub fn iid_idxgi_factory2() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0x50c83a1cU,
    0xe072,
    0x4c48,
    b'\x87',
    b'\xb0',
    b'\x36',
    b'\x30',
    b'\xfa',
    b'\x36',
    b'\xa6',
    b'\xd0',
  )
}

///|
#cfg(platform="windows")
pub fn create_factory(
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  let hr = create_dxgi_factory(iid.to_bytes(), out)
  @Win32Runtime.check_hresult(hr)
  match @Win32Runtime.ComPtr::from_raw(@Win32Runtime.read_u64_le(out, 0)) {
    Some(p) => p
    None => {
      @Win32Runtime.check_hresult(0x80004003U.reinterpret_as_int())
      abort("unreachable")
    }
  }
}

///|
#cfg(not(platform="windows"))
pub fn create_factory(
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  ignore(iid)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
  abort("unreachable")
}

///|
#cfg(platform="windows")
pub fn create_factory1(
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  let hr = create_dxgi_factory1(iid.to_bytes(), out)
  @Win32Runtime.check_hresult(hr)
  match @Win32Runtime.ComPtr::from_raw(@Win32Runtime.read_u64_le(out, 0)) {
    Some(p) => p
    None => {
      @Win32Runtime.check_hresult(0x80004003U.reinterpret_as_int())
      abort("unreachable")
    }
  }
}

///|
#cfg(not(platform="windows"))
pub fn create_factory1(
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  ignore(iid)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
  abort("unreachable")
}

///|
#cfg(platform="windows")
pub fn create_factory2(
  flags : UInt,
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  let hr = create_dxgi_factory2(flags, iid.to_bytes(), out)
  @Win32Runtime.check_hresult(hr)
  match @Win32Runtime.ComPtr::from_raw(@Win32Runtime.read_u64_le(out, 0)) {
    Some(p) => p
    None => {
      @Win32Runtime.check_hresult(0x80004003U.reinterpret_as_int())
      abort("unreachable")
    }
  }
}

///|
#cfg(not(platform="windows"))
pub fn create_factory2(
  flags : UInt,
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  ignore(flags)
  ignore(iid)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
  abort("unreachable")
}
