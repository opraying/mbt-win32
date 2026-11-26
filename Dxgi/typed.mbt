///|
/// Typed helpers over Dxgi sys bindings (`dxgi.lib`).
/// Note: `iid_idxgi_object`, `iid_idxgi_factory`, `iid_idxgi_factory1`,
/// `iid_idxgi_adapter`, `iid_idxgi_adapter1` and
/// `IDXGIObject` / `IDXGIFactory` / `IDXGIFactory1` / `IDXGIAdapter` / `IDXGIAdapter1`
/// are auto-projected in `dxgi.generated.mbt`.

// `iid_idxgi_factory2()` and `IDXGIFactory2` are auto-generated in `dxgi.generated.mbt`.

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
  flags : UInt32,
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
  flags : UInt32,
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  ignore(flags)
  ignore(iid)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
  abort("unreachable")
}

///|
/// Create a typed DXGI factory interface `T` (e.g. `IDXGIFactory`, `IDXGIFactory1`)
/// via `CreateDXGIFactory`.
pub fn[T : @Win32Runtime.IsComInterface] create_factory_as() -> T raise @Win32Runtime.Win32Failure {
  T::from_com_ptr(create_factory(T::iid()))
}

///|
/// Create a typed DXGI 1.1 factory interface `T` (e.g. `IDXGIFactory1`, `IDXGIFactory2`)
/// via `CreateDXGIFactory1`.
pub fn[T : @Win32Runtime.IsComInterface] create_factory1_as() -> T raise @Win32Runtime.Win32Failure {
  T::from_com_ptr(create_factory1(T::iid()))
}

///|
/// Create a typed DXGI 1.3+ factory interface `T` (e.g. `IDXGIFactory2`)
/// via `CreateDXGIFactory2`.
pub fn[T : @Win32Runtime.IsComInterface] create_factory2_as(
  flags : UInt32,
) -> T raise @Win32Runtime.Win32Failure {
  T::from_com_ptr(create_factory2(flags, T::iid()))
}
