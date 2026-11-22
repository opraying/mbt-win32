///|
/// Typed helpers over D3d11 sys bindings (`d3d11.lib`).

///|
/// Create a Direct3D 11 device + immediate context using default feature levels.
/// Returns `(device, immediate_context, chosen_feature_level)`.
#cfg(platform="windows")
pub fn create_device_default(
  driver_type : Int32,
  flags : UInt32,
) -> (@Win32Runtime.ComPtr, @Win32Runtime.ComPtr, Int32) raise @Win32Runtime.Win32Failure {
  let levels_arr = FixedArray::make(8, b'\x00')
  @Win32Runtime.write_u32_le(
    levels_arr,
    0,
    D3D_FEATURE_LEVEL_11_1.reinterpret_as_uint(),
  )
  @Win32Runtime.write_u32_le(
    levels_arr,
    4,
    D3D_FEATURE_LEVEL_11_0.reinterpret_as_uint(),
  )
  let levels = Bytes::from_array(levels_arr)
  defer @Win32Runtime.keep_alive(levels)
  let dev_out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(dev_out)
  let fl_out = Bytes::make(4, b'\x00')
  defer @Win32Runtime.keep_alive(fl_out)
  let ctx_out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(ctx_out)
  let hr = d3d11_create_device(
    0UL,
    driver_type,
    0UL,
    flags,
    @Win32Runtime.bytes_ptr(levels),
    2U,
    D3D11_SDK_VERSION,
    @Win32Runtime.bytes_ptr(dev_out),
    @Win32Runtime.bytes_ptr(fl_out),
    @Win32Runtime.bytes_ptr(ctx_out),
  )
  @Win32Runtime.check_hresult(hr)
  let dev = match
    @Win32Runtime.ComPtr::from_raw(@Win32Runtime.read_u64_le(dev_out, 0)) {
    Some(p) => p
    None => {
      @Win32Runtime.check_hresult(0x80004003U.reinterpret_as_int())
      abort("unreachable")
    }
  }
  let ctx = match
    @Win32Runtime.ComPtr::from_raw(@Win32Runtime.read_u64_le(ctx_out, 0)) {
    Some(p) => p
    None => {
      let _ = dev.release()
      @Win32Runtime.check_hresult(0x80004003U.reinterpret_as_int())
      abort("unreachable")
    }
  }
  let fl = @Win32Runtime.read_u32_le(fl_out, 0).reinterpret_as_int()
  (dev, ctx, fl)
}

///|
#cfg(not(platform="windows"))
pub fn create_device_default(
  driver_type : Int32,
  flags : UInt32,
) -> (@Win32Runtime.ComPtr, @Win32Runtime.ComPtr, Int32) raise @Win32Runtime.Win32Failure {
  ignore(driver_type)
  ignore(flags)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
  abort("unreachable")
}

///|
/// Create a Direct3D 11 device + immediate context with `D3D11_CREATE_DEVICE_BGRA_SUPPORT`,
/// falling back to `D3D_DRIVER_TYPE_WARP` when hardware creation fails.
#cfg(platform="windows")
pub fn create_bgra_device(
  driver_type? : Int32 = D3D_DRIVER_TYPE_HARDWARE,
) -> (ID3D11Device, ID3D11DeviceContext, Int32) raise @Win32Runtime.Win32Failure {
  let flags = D3D11_CREATE_DEVICE_BGRA_SUPPORT
  let (dev, ctx, fl) = try {
    create_device_default(driver_type, flags)
  } catch {
    err =>
      if driver_type != D3D_DRIVER_TYPE_WARP {
        create_device_default(D3D_DRIVER_TYPE_WARP, flags)
      } else {
        raise err
      }
  }
  (
    ID3D11Device::from_com_ptr(dev),
    ID3D11DeviceContext::from_com_ptr(ctx),
    fl,
  )
}

///|
#cfg(not(platform="windows"))
pub fn create_bgra_device(
  driver_type? : Int32 = D3D_DRIVER_TYPE_HARDWARE,
) -> (ID3D11Device, ID3D11DeviceContext, Int32) raise @Win32Runtime.Win32Failure {
  ignore(driver_type)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}
