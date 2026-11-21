///|
/// Typed helpers over Endpointvolume (`IAudioEndpointVolume`). Read-only
/// queries only: nothing here changes the system volume. Every returned
/// interface is owned (+1): call `.release()` when done.

///|
/// `E_POINTER`: a COM out-param came back null despite success.
fn e_pointer() -> Int32 {
  0x80004003U.reinterpret_as_int()
}

///|
/// `IMMDevice::Activate(IID_IAudioEndpointVolume, CLSCTX_ALL)`.
pub fn activate_endpoint_volume(
  device : @Mmdeviceapi.IMMDevice,
) -> IAudioEndpointVolume raise @Win32Runtime.Win32Failure {
  let p = device.activate_interface(
    iid_i_audio_endpoint_volume(),
    ctx=@Combaseapi.CLSCTX_ALL,
  )
  if p.raw() == 0UL {
    @Win32Runtime.raise_hresult(e_pointer())
  }
  IAudioEndpointVolume::from_com_ptr(p)
}

///|
fn read_f32_out(
  f : (UInt64) -> Int32,
) -> Float raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(4, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  @Win32Runtime.check_hresult(f(@Win32Runtime.bytes_ptr(out)))
  @Win32Runtime.read_f32_le(out, 0)
}

///|
fn read_u32_out(
  f : (UInt64) -> Int32,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(4, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  @Win32Runtime.check_hresult(f(@Win32Runtime.bytes_ptr(out)))
  @Win32Runtime.read_u32_le(out, 0)
}

///|
/// `IAudioEndpointVolume::GetMasterVolumeLevelScalar` (0.0 ..= 1.0).
pub fn IAudioEndpointVolume::master_scalar(
  self : IAudioEndpointVolume,
) -> Float raise @Win32Runtime.Win32Failure {
  read_f32_out(fn(p) { self.get_master_volume_level_scalar(p) })
}

///|
/// `IAudioEndpointVolume::GetMasterVolumeLevel` (decibels).
pub fn IAudioEndpointVolume::master_db(
  self : IAudioEndpointVolume,
) -> Float raise @Win32Runtime.Win32Failure {
  read_f32_out(fn(p) { self.get_master_volume_level(p) })
}

///|
/// `IAudioEndpointVolume::GetMute`.
pub fn IAudioEndpointVolume::is_muted(
  self : IAudioEndpointVolume,
) -> Bool raise @Win32Runtime.Win32Failure {
  read_u32_out(fn(p) { self.get_mute(p) }) != 0U
}

///|
/// `IAudioEndpointVolume::GetChannelCount`.
pub fn IAudioEndpointVolume::channels(
  self : IAudioEndpointVolume,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  read_u32_out(fn(p) { self.get_channel_count(p) })
}

///|
/// `IAudioEndpointVolume::GetVolumeRange`: `(min_db, max_db, increment_db)`.
pub fn IAudioEndpointVolume::range_db(
  self : IAudioEndpointVolume,
) -> (Float, Float, Float) raise @Win32Runtime.Win32Failure {
  let buf = Bytes::make(12, b'\x00')
  defer @Win32Runtime.keep_alive(buf)
  let base = @Win32Runtime.bytes_ptr(buf)
  let hr = self.get_volume_range(
    base,
    @Win32Runtime.ptr_offset(base, 4),
    @Win32Runtime.ptr_offset(base, 8),
  )
  @Win32Runtime.check_hresult(hr)
  (
    @Win32Runtime.read_f32_le(buf, 0),
    @Win32Runtime.read_f32_le(buf, 4),
    @Win32Runtime.read_f32_le(buf, 8),
  )
}

///|
/// Snapshot of an endpoint's volume state.
pub struct EndpointVolumeInfo {
  scalar : Float
  db : Float
  muted : Bool
  channels : UInt32
}

///|
/// Read-only volume snapshot of `device` (activates and releases
/// `IAudioEndpointVolume`).
pub fn endpoint_volume_info(
  device : @Mmdeviceapi.IMMDevice,
) -> EndpointVolumeInfo raise @Win32Runtime.Win32Failure {
  let v = activate_endpoint_volume(device)
  defer ignore(v.release())
  {
    scalar: v.master_scalar(),
    db: v.master_db(),
    muted: v.is_muted(),
    channels: v.channels(),
  }
}
