///|
/// Typed helpers over Mmdeviceapi (`IMMDeviceEnumerator`, `IMMDeviceCollection`,
/// `IMMDevice`, `IPropertyStore`). Every returned interface is owned (+1):
/// call `.release()` when done. COM must be initialized on the calling thread.

///|
/// `CLSID_MMDeviceEnumerator` = `{bcde0395-e52f-467c-8e3d-c4579291692e}`.
pub fn clsid_mm_device_enumerator() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0xBCDE0395U, 0xE52F, 0x467C, b'\x8E', b'\x3D', b'\xC4', b'\x57', b'\x92', b'\x91',
    b'\x69', b'\x2E',
  )
}

///|
/// `E_NOTFOUND` = `HRESULT_FROM_WIN32(ERROR_NOT_FOUND)`: no endpoint for the
/// requested data flow / role (`GetDefaultAudioEndpoint`).
pub const E_NOTFOUND : Int32 = -2147023728 // 0x80070490

///|
/// `STGM_READ` access for `IMMDevice::OpenPropertyStore`.
pub const STGM_READ : UInt32 = 0U

///|
/// `VT_LPWSTR` PROPVARIANT tag.
pub const VT_LPWSTR : UInt16 = 31

///|
/// `VT_EMPTY` PROPVARIANT tag.
pub const VT_EMPTY : UInt16 = 0

///|
/// Byte size of a `PROPERTYKEY` (`GUID fmtid` + `DWORD pid`).
pub const SIZEOF_PROPERTYKEY : Int32 = 20

///|
/// Encode a `PROPERTYKEY` (`fmtid`, `pid`) as its 20-byte native layout.
pub fn property_key(fmtid : @Win32Runtime.Guid, pid : UInt32) -> Bytes {
  let buf = FixedArray::make(SIZEOF_PROPERTYKEY, b'\x00')
  let g = fmtid.to_bytes()
  for i in 0..<16 {
    buf[i] = g[i]
  }
  @Win32Runtime.write_u32_le(buf, 16, pid)
  Bytes::from_array(buf)
}

///|
/// `PKEY_Device_FriendlyName` = `{a45c254e-df1c-4efd-8020-67d146a850e0}, 14`.
pub fn pkey_device_friendly_name() -> Bytes {
  property_key(
    @Win32Runtime.Guid::new(
      0xA45C254EU, 0xDF1C, 0x4EFD, b'\x80', b'\x20', b'\x67', b'\xD1', b'\x46', b'\xA8',
      b'\x50', b'\xE0',
    ),
    14U,
  )
}

///|
/// `E_POINTER`: a COM out-param came back null despite success.
fn e_pointer() -> Int32 {
  0x80004003U.reinterpret_as_int()
}

///|
/// Read the interface pointer left in an 8-byte out buffer after `hr`.
fn take_out_ptr(
  hr : Int32,
  out : Bytes,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(hr)
  match @Win32Runtime.ComPtr::from_raw(@Win32Runtime.read_u64_le(out, 0)) {
    Some(p) => p
    None => @Win32Runtime.raise_hresult(e_pointer())
  }
}

///|
/// `CoCreateInstance(CLSID_MMDeviceEnumerator, IID_IMMDeviceEnumerator)`.
pub fn device_enumerator_new() -> IMMDeviceEnumerator raise @Win32Runtime.Win32Failure {
  IMMDeviceEnumerator::from_com_ptr(
    @Combaseapi.create_instance(
      clsid_mm_device_enumerator(),
      iid_imm_device_enumerator(),
    ),
  )
}

///|
/// `IMMDeviceEnumerator::EnumAudioEndpoints(flow, state_mask)`
/// (`ERender` / `ECapture` / `EAll`, `DEVICE_STATE_*`).
pub fn IMMDeviceEnumerator::endpoints(
  self : IMMDeviceEnumerator,
  flow : Int32,
  state_mask : UInt32,
) -> IMMDeviceCollection raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  let hr = self.enum_audio_endpoints(
    flow,
    state_mask,
    @Win32Runtime.bytes_ptr(out),
  )
  IMMDeviceCollection::from_com_ptr(take_out_ptr(hr, out))
}

///|
/// `IMMDeviceEnumerator::GetDefaultAudioEndpoint(flow, role)`;
/// `None` when no such endpoint exists (`E_NOTFOUND`).
pub fn IMMDeviceEnumerator::default_endpoint(
  self : IMMDeviceEnumerator,
  flow : Int32,
  role : Int32,
) -> IMMDevice? raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  let hr = self.get_default_audio_endpoint(
    flow,
    role,
    @Win32Runtime.bytes_ptr(out),
  )
  if hr == E_NOTFOUND {
    return None
  }
  Some(IMMDevice::from_com_ptr(take_out_ptr(hr, out)))
}

///|
/// `IMMDeviceCollection::GetCount`.
pub fn IMMDeviceCollection::count(
  self : IMMDeviceCollection,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(4, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  @Win32Runtime.check_hresult(self.get_count(@Win32Runtime.bytes_ptr(out)))
  @Win32Runtime.read_u32_le(out, 0)
}

///|
/// `IMMDeviceCollection::Item(index)`.
pub fn IMMDeviceCollection::at(
  self : IMMDeviceCollection,
  index : UInt32,
) -> IMMDevice raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  let hr = self.item(index, @Win32Runtime.bytes_ptr(out))
  IMMDevice::from_com_ptr(take_out_ptr(hr, out))
}

///|
/// `IMMDevice::GetId` (endpoint ID string; freed with `CoTaskMemFree`).
pub fn IMMDevice::id(
  self : IMMDevice,
) -> String raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  let hr = self.get_id(@Win32Runtime.bytes_ptr(out))
  let s = @Combaseapi.take_co_task_wstr(@Win32Runtime.read_u64_le(out, 0))
  @Win32Runtime.check_hresult(hr)
  s
}

///|
/// `IMMDevice::GetState` (`DEVICE_STATE_*`).
pub fn IMMDevice::state(
  self : IMMDevice,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(4, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  @Win32Runtime.check_hresult(self.get_state(@Win32Runtime.bytes_ptr(out)))
  @Win32Runtime.read_u32_le(out, 0)
}

///|
/// `IMMDevice::OpenPropertyStore(STGM_READ)`.
pub fn IMMDevice::property_store(
  self : IMMDevice,
) -> IPropertyStore raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  let hr = self.open_property_store(STGM_READ, @Win32Runtime.bytes_ptr(out))
  IPropertyStore::from_com_ptr(take_out_ptr(hr, out))
}

///|
/// `IMMDevice::Activate(iid, ctx, NULL)`: returns the owned interface
/// (e.g. `IID_IAudioClient`). `ctx` defaults to `CLSCTX_ALL`.
pub fn IMMDevice::activate_interface(
  self : IMMDevice,
  iid : @Win32Runtime.Guid,
  ctx~ : UInt32 = @Combaseapi.CLSCTX_ALL,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  let iid_b = iid.to_bytes()
  defer @Win32Runtime.keep_alive(out)
  defer @Win32Runtime.keep_alive(iid_b)
  let hr = self.activate(
    @Win32Runtime.bytes_ptr(iid_b),
    ctx,
    @Win32Runtime.null_ptr(),
    @Win32Runtime.bytes_ptr(out),
  )
  take_out_ptr(hr, out)
}

///|
/// `IMMDevice` friendly name (`PKEY_Device_FriendlyName`); `""` when unset.
pub fn IMMDevice::friendly_name(
  self : IMMDevice,
) -> String raise @Win32Runtime.Win32Failure {
  let store = self.property_store()
  defer ignore(store.release())
  match store.get_string(pkey_device_friendly_name()) {
    Some(s) => s
    None => ""
  }
}

///|
/// `PropVariantClear` on a PROPVARIANT buffer (frees e.g. a `VT_LPWSTR` string).
#cfg(platform="windows")
fn prop_variant_free(pv : Bytes) -> Unit {
  ignore(prop_variant_clear(pv))
}

///|
#cfg(not(platform="windows"))
fn prop_variant_free(pv : Bytes) -> Unit {
  ignore(pv)
}

///|
/// `IPropertyStore::GetValue(key)` read as a string: `Some` for `VT_LPWSTR`,
/// `None` for `VT_EMPTY` / other types. The PROPVARIANT is always cleared.
/// `key` is a 20-byte `PROPERTYKEY` (see `property_key`).
pub fn IPropertyStore::get_string(
  self : IPropertyStore,
  key : Bytes,
) -> String? raise @Win32Runtime.Win32Failure {
  if key.length() != SIZEOF_PROPERTYKEY {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int()) // E_INVALIDARG
  }
  let pv = Bytes::make(SIZEOF_PROPVARIANT, b'\x00')
  defer @Win32Runtime.keep_alive(pv)
  defer @Win32Runtime.keep_alive(key)
  let hr = self.get_value(
    @Win32Runtime.bytes_ptr(key),
    @Win32Runtime.bytes_ptr(pv),
  )
  @Win32Runtime.check_hresult(hr)
  let vt = @Win32Runtime.read_u16_le(pv, 0)
  let result = if vt == VT_LPWSTR {
    let p = @Win32Runtime.read_u64_le(pv, 8)
    if p == 0UL {
      Some("")
    } else {
      Some(@Win32Runtime.ptr_read_wide_cstr(p))
    }
  } else {
    None
  }
  prop_variant_free(pv)
  result
}

///|
/// One audio endpoint: `IMMDevice::GetId` + friendly name.
pub struct AudioEndpointInfo {
  id : String
  friendly_name : String
  state : UInt32
}

///|
/// Enumerate endpoints of `flow` matching `state_mask` (ID + friendly name).
pub fn IMMDeviceEnumerator::endpoint_infos(
  self : IMMDeviceEnumerator,
  flow : Int32,
  state_mask : UInt32,
) -> Array[AudioEndpointInfo] raise @Win32Runtime.Win32Failure {
  let coll = self.endpoints(flow, state_mask)
  defer ignore(coll.release())
  let n = coll.count()
  let infos = []
  for i in 0U..<n {
    let dev = coll.at(i)
    defer ignore(dev.release())
    infos.push({
      id: dev.id(),
      friendly_name: dev.friendly_name(),
      state: dev.state(),
    })
  }
  infos
}

///|
/// Active render endpoints (`EnumAudioEndpoints(eRender, DEVICE_STATE_ACTIVE)`).
/// An empty array means no audio output device (e.g. VM / remote session).
pub fn enumerate_render_devices() -> Array[AudioEndpointInfo] raise @Win32Runtime.Win32Failure {
  let en = device_enumerator_new()
  defer ignore(en.release())
  en.endpoint_infos(ERender, DEVICE_STATE_ACTIVE)
}

///|
/// Default console render endpoint, or `None` when there is none.
pub fn default_render_device() -> IMMDevice? raise @Win32Runtime.Win32Failure {
  let en = device_enumerator_new()
  defer ignore(en.release())
  en.default_endpoint(ERender, EConsole)
}

///|
/// Active capture endpoints (`EnumAudioEndpoints(eCapture, DEVICE_STATE_ACTIVE)`).
/// An empty array means no microphone / line-in (common on servers and VMs).
pub fn enumerate_capture_devices() -> Array[AudioEndpointInfo] raise @Win32Runtime.Win32Failure {
  let en = device_enumerator_new()
  defer ignore(en.release())
  en.endpoint_infos(ECapture, DEVICE_STATE_ACTIVE)
}

///|
/// Default console capture endpoint, or `None` when there is none.
pub fn default_capture_device() -> IMMDevice? raise @Win32Runtime.Win32Failure {
  let en = device_enumerator_new()
  defer ignore(en.release())
  en.default_endpoint(ECapture, EConsole)
}
