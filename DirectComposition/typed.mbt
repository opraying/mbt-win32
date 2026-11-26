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
/// Create a typed DirectComposition factory/device interface `T`
/// (e.g. `IDCompositionDevice`) via `DCompositionCreateDevice`.
pub fn[T : @Win32Runtime.IsComInterface] create_factory_as(
  dxgi_device~ : UInt64 = 0UL,
) -> T raise @Win32Runtime.Win32Failure {
  T::from_com_ptr(create_device(dxgi_device, T::iid()))
}

///|
/// Create a typed DirectComposition device interface `T` via `DCompositionCreateDevice`.
pub fn[T : @Win32Runtime.IsComInterface] create_device_as(
  dxgi_device : UInt64,
) -> T raise @Win32Runtime.Win32Failure {
  T::from_com_ptr(create_device(dxgi_device, T::iid()))
}

///|
/// Create a typed DirectComposition device interface `T` (e.g. `IDCompositionDesktopDevice`,
/// `IDCompositionDevice2`) via `DCompositionCreateDevice2`.
pub fn[T : @Win32Runtime.IsComInterface] create_device2_as(
  rendering_device~ : UInt64 = 0UL,
) -> T raise @Win32Runtime.Win32Failure {
  T::from_com_ptr(create_device2(rendering_device, T::iid()))
}

///|
/// Create a typed DirectComposition device interface `T` (e.g. `IDCompositionDevice3`)
/// via `DCompositionCreateDevice3`.
pub fn[T : @Win32Runtime.IsComInterface] create_device3_as(
  rendering_device~ : UInt64 = 0UL,
) -> T raise @Win32Runtime.Win32Failure {
  T::from_com_ptr(create_device3(rendering_device, T::iid()))
}

///|
/// `DCompositionCreateDevice2(rendering_device, IID_IDCompositionDesktopDevice)`
/// returning a typed `IDCompositionDesktopDevice`.
#cfg(platform="windows")
pub fn create_desktop_device(
  rendering_device~ : UInt64 = 0UL,
) -> IDCompositionDesktopDevice raise @Win32Runtime.Win32Failure {
  IDCompositionDesktopDevice::from_com_ptr(
    create_device2(rendering_device, iid_id_composition_desktop_device()),
  )
}

///|
#cfg(not(platform="windows"))
pub fn create_desktop_device(
  rendering_device~ : UInt64 = 0UL,
) -> IDCompositionDesktopDevice raise @Win32Runtime.Win32Failure {
  ignore(rendering_device)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}

///|
/// Upcast `IDCompositionVisual3` to its ancestor interface `IDCompositionVisual`
/// (increments refcount).
pub fn IDCompositionVisual3::to_id_composition_visual(
  self : IDCompositionVisual3,
) -> IDCompositionVisual {
  IDCompositionVisual::from_com_ptr(self.as_com_ptr().clone())
}

///|
/// `IDCompositionVisual3::SetContent` accepting a `ComPtr` (kept alive for the call).
pub fn IDCompositionVisual3::set_content_com(
  self : IDCompositionVisual3,
  content : @Win32Runtime.ComPtr,
) -> Unit raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_com(content)
  self.set_content_checked(content.raw())
}

///|
fn dcomp_add_visual_simple(
  add_fn : (UInt64, Int32, UInt64) -> Int32,
  child : IDCompositionVisual,
  insert_above : Bool,
  reference : IDCompositionVisual?,
) -> Unit raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_com(child.as_com_ptr())
  let ref_ptr = match reference {
    Some(r) => r.raw_ptr()
    None => 0UL
  }
  let hr = add_fn(child.raw_ptr(), if insert_above { 1 } else { 0 }, ref_ptr)
  match reference {
    Some(r) => @Win32Runtime.keep_alive_com(r.as_com_ptr())
    None => ()
  }
  @Win32Runtime.check_hresult(hr)
}

///|
/// `IDCompositionVisual::AddVisual` with optional `reference` (`NULL` when `None`).
pub fn IDCompositionVisual::add_visual_simple(
  self : IDCompositionVisual,
  child : IDCompositionVisual,
  insert_above~ : Bool = false,
  reference? : IDCompositionVisual,
) -> Unit raise @Win32Runtime.Win32Failure {
  dcomp_add_visual_simple(
    fn(v, above, r) { self.add_visual(v, above, r) },
    child,
    insert_above,
    reference,
  )
}

///|
/// `IDCompositionVisual2::AddVisual` with optional `reference` (`NULL` when `None`).
pub fn IDCompositionVisual2::add_visual_simple(
  self : IDCompositionVisual2,
  child : IDCompositionVisual,
  insert_above~ : Bool = false,
  reference? : IDCompositionVisual,
) -> Unit raise @Win32Runtime.Win32Failure {
  dcomp_add_visual_simple(
    fn(v, above, r) { self.add_visual(v, above, r) },
    child,
    insert_above,
    reference,
  )
}

///|
/// `IDCompositionVisual3::AddVisual` with optional `reference` (`NULL` when `None`).
pub fn IDCompositionVisual3::add_visual_simple(
  self : IDCompositionVisual3,
  child : IDCompositionVisual,
  insert_above~ : Bool = false,
  reference? : IDCompositionVisual,
) -> Unit raise @Win32Runtime.Win32Failure {
  dcomp_add_visual_simple(
    fn(v, above, r) { self.add_visual(v, above, r) },
    child,
    insert_above,
    reference,
  )
}

///|
/// `IDCompositionSurface::BeginDraw` requesting `@D2d1.ID2D1DeviceContext`,
/// returning `(dc, offset_x, offset_y)`. Passes `NULL` for `updateRect` when
/// all four rect bounds are omitted; otherwise encodes a 16-byte `RECT`
/// (`{left, top, right, bottom}`, defaulting any omitted side to `0`).
pub fn IDCompositionSurface::begin_draw_d2d(
  self : IDCompositionSurface,
  left? : Int32,
  top? : Int32,
  right? : Int32,
  bottom? : Int32,
) -> (@D2d1.ID2D1DeviceContext, Int32, Int32) raise @Win32Runtime.Win32Failure {
  let iid_buf = @D2d1.iid_id2d1_device_context().to_bytes()
  let offset_buf = FixedArray::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(iid_buf)
  defer @Win32Runtime.keep_alive_fixed(offset_buf)
  let rect_opt : Bytes? = match (left, top, right, bottom) {
    (None, None, None, None) => None
    _ => {
      let r = FixedArray::make(16, b'\x00')
      @Win32Runtime.write_i32_le(r, 0, left.unwrap_or(0))
      @Win32Runtime.write_i32_le(r, 4, top.unwrap_or(0))
      @Win32Runtime.write_i32_le(r, 8, right.unwrap_or(0))
      @Win32Runtime.write_i32_le(r, 12, bottom.unwrap_or(0))
      Some(Bytes::from_array(r))
    }
  }
  defer @Win32Runtime.keep_alive_opt(rect_opt)
  let dc_ptr = self.begin_draw_checked(
    @Win32Runtime.bytes_ptr_opt(rect_opt),
    @Win32Runtime.bytes_ptr(iid_buf),
    @Win32Runtime.fixed_bytes_ptr(offset_buf),
  )
  let ox = @Win32Runtime.read_i32_le_fixed(offset_buf, 0)
  let oy = @Win32Runtime.read_i32_le_fixed(offset_buf, 4)
  (@D2d1.ID2D1DeviceContext::from_com_ptr(dc_ptr), ox, oy)
}
