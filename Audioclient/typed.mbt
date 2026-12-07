///|
/// - **Overlay**: raii-async
///
/// Typed helpers over Audioclient (WASAPI `IAudioClient` / `IAudioRenderClient`).
/// Every returned interface is owned (+1): call `.release()` when done.
/// Durations are `REFERENCE_TIME` (100 ns units).

///|
/// `REFERENCE_TIME` units per millisecond.
pub const REFTIMES_PER_MILLISEC : Int64 = 10000L

///|
/// `AUDCLNT_E_DEVICE_INVALIDATED` (endpoint removed / disabled).
pub const AUDCLNT_E_DEVICE_INVALIDATED : Int32 = -2004287484 // 0x88890004

///|
/// `AUDCLNT_E_NOT_INITIALIZED`.
pub const AUDCLNT_E_NOT_INITIALIZED : Int32 = -2004287487 // 0x88890001

///|
/// `E_POINTER`: a COM out-param came back null despite success.
fn e_pointer() -> Int32 {
  0x80004003U.reinterpret_as_int()
}

///|
/// `IMMDevice::Activate(IID_IAudioClient, CLSCTX_ALL)`.
pub fn activate_audio_client(
  device : @Mmdeviceapi.IMMDevice,
) -> IAudioClient raise @Win32Runtime.Win32Failure {
  IAudioClient::from_com_ptr(device.activate_interface(iid_i_audio_client()))
}

///|
/// `IAudioClient::GetService(T::iid())` returning a typed service interface
/// (e.g. `IAudioRenderClient`, `IAudioCaptureClient`, `ISimpleAudioVolume`).
pub fn[T : @Win32Runtime.IsComInterface] IAudioClient::get_service_as(
  self : IAudioClient,
) -> T raise @Win32Runtime.Win32Failure {
  let iid_b = T::iid().to_bytes()
  defer @Win32Runtime.keep_alive(iid_b)
  T::from_com_ptr(self.get_service_checked(@Win32Runtime.bytes_ptr(iid_b)))
}

///|
/// Decoded `WAVEFORMATEX` / `WAVEFORMATEXTENSIBLE` (see `MixFormat::from_bytes`).
pub struct MixFormat {
  /// `wFormatTag` (`WAVE_FORMAT_PCM` / `WAVE_FORMAT_IEEE_FLOAT` / `WAVE_FORMAT_EXTENSIBLE`).
  format_tag : UInt32
  channels : UInt32
  sample_rate : UInt32
  avg_bytes_per_sec : UInt32
  block_align : UInt32
  bits_per_sample : UInt32
  /// `wValidBitsPerSample` (extensible) or `bits_per_sample`.
  valid_bits_per_sample : UInt32
  /// `dwChannelMask` (extensible) or `0`.
  channel_mask : UInt32
  /// `SubFormat` (extensible only).
  sub_format : @Win32Runtime.Guid?
  /// IEEE float samples (tag or `KSDATAFORMAT_SUBTYPE_IEEE_FLOAT`).
  is_float : Bool
  /// The raw native struct (`18 + cbSize` bytes), suitable for `Initialize`.
  raw : Bytes
}

///|
/// Decode a native `WAVEFORMATEX` (optionally `WAVEFORMATEXTENSIBLE`) buffer.
pub fn MixFormat::from_bytes(
  raw : Bytes,
) -> MixFormat raise @Win32Runtime.Win32Failure {
  if raw.length() < SIZEOF_WAVEFORMATEX {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int()) // E_INVALIDARG
  }
  let tag = @Win32Runtime.read_u16_le(raw, OFF_WAVEFORMATEX_wFormatTag).to_uint()
  let bits = @Win32Runtime.read_u16_le(raw, OFF_WAVEFORMATEX_wBitsPerSample).to_uint()
  let extensible = tag == WAVE_FORMAT_EXTENSIBLE && raw.length() >= 40
  let (valid, mask, sub) = if extensible {
    (
      @Win32Runtime.read_u16_le(raw, 18).to_uint(),
      @Win32Runtime.read_u32_le(raw, 20),
      @Win32Runtime.Guid::from_bytes(raw[24:40].to_owned()),
    )
  } else {
    (bits, 0U, None)
  }
  let is_float = tag == WAVE_FORMAT_IEEE_FLOAT ||
    (extensible && @Win32Runtime.read_u32_le(raw, 24) == WAVE_FORMAT_IEEE_FLOAT)
  {
    format_tag: tag,
    channels: @Win32Runtime.read_u16_le(raw, OFF_WAVEFORMATEX_nChannels).to_uint(),
    sample_rate: @Win32Runtime.read_u32_le(raw, OFF_WAVEFORMATEX_nSamplesPerSec),
    avg_bytes_per_sec: @Win32Runtime.read_u32_le(
      raw,
      OFF_WAVEFORMATEX_nAvgBytesPerSec,
    ),
    block_align: @Win32Runtime.read_u16_le(raw, OFF_WAVEFORMATEX_nBlockAlign).to_uint(),
    bits_per_sample: bits,
    valid_bits_per_sample: valid,
    channel_mask: mask,
    sub_format: sub,
    is_float,
    raw,
  }
}

///|
#cfg(platform="windows")
fn co_task_free(p : UInt64) -> Unit {
  @Combaseapi.co_task_mem_free(p)
}

///|
#cfg(not(platform="windows"))
fn co_task_free(p : UInt64) -> Unit {
  ignore(p)
  ignore(@Combaseapi.CLSCTX_ALL)
}

///|
/// `IAudioClient::GetMixFormat`: copies the shared-mode mix format out of the
/// `CoTaskMemAlloc`'d struct (then frees it) and decodes it.
pub fn IAudioClient::mix_format(
  self : IAudioClient,
) -> MixFormat raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  let hr = self.get_mix_format(@Win32Runtime.bytes_ptr(out))
  @Win32Runtime.check_hresult(hr)
  let p = @Win32Runtime.read_u64_le(out, 0)
  if p == 0UL {
    @Win32Runtime.raise_hresult(e_pointer())
  }
  let cb = @Win32Runtime.ptr_read_u16(
    @Win32Runtime.ptr_offset(p, OFF_WAVEFORMATEX_cbSize),
  ).to_int()
  let tag = @Win32Runtime.ptr_read_u16(p).to_uint()
  let size = if tag == WAVE_FORMAT_PCM { 16 } else { SIZEOF_WAVEFORMATEX + cb }
  let raw = @Win32Runtime.ptr_read_bytes(p, size)
  co_task_free(p)
  // Normalize a 16-byte PCMWAVEFORMAT to a full WAVEFORMATEX (cbSize = 0).
  let raw = if raw.length() < SIZEOF_WAVEFORMATEX {
    let b = FixedArray::make(SIZEOF_WAVEFORMATEX, b'\x00')
    for i in 0..<raw.length() {
      b[i] = raw[i]
    }
    Bytes::from_array(b)
  } else {
    raw
  }
  MixFormat::from_bytes(raw)
}

///|
/// `IAudioClient::Initialize(AUDCLNT_SHAREMODE_SHARED, flags, buffer, 0, fmt, NULL)`.
/// `buffer_duration` is in 100 ns units (`100 * REFTIMES_PER_MILLISEC` = 100 ms).
pub fn IAudioClient::initialize_shared(
  self : IAudioClient,
  format : MixFormat,
  buffer_duration : Int64,
  stream_flags~ : UInt32 = 0U,
) -> Unit raise @Win32Runtime.Win32Failure {
  let raw = format.raw
  defer @Win32Runtime.keep_alive(raw)
  let hr = self.initialize(
    AUDCLNT_SHAREMODE_SHARED,
    stream_flags,
    buffer_duration,
    0L,
    @Win32Runtime.bytes_ptr(raw),
    @Win32Runtime.null_ptr(),
  )
  @Win32Runtime.check_hresult(hr)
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
/// `IAudioClient::GetBufferSize` (frames).
pub fn IAudioClient::buffer_frames(
  self : IAudioClient,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  read_u32_out(fn(p) { self.get_buffer_size(p) })
}

///|
/// `IAudioClient::GetCurrentPadding` (frames queued but not yet played).
pub fn IAudioClient::padding_frames(
  self : IAudioClient,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  read_u32_out(fn(p) { self.get_current_padding(p) })
}

///|
/// `IAudioClient::GetDevicePeriod`: `(default, minimum)` in 100 ns units.
pub fn IAudioClient::device_period(
  self : IAudioClient,
) -> (Int64, Int64) raise @Win32Runtime.Win32Failure {
  let def = Bytes::make(8, b'\x00')
  let min = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(def)
  defer @Win32Runtime.keep_alive(min)
  let hr = self.get_device_period(
    @Win32Runtime.bytes_ptr(def),
    @Win32Runtime.bytes_ptr(min),
  )
  @Win32Runtime.check_hresult(hr)
  (@Win32Runtime.read_i64_le(def, 0), @Win32Runtime.read_i64_le(min, 0))
}

///|
/// `IAudioClient::GetService(IID_IAudioRenderClient)`.
pub fn IAudioClient::render_client(
  self : IAudioClient,
) -> IAudioRenderClient raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  let iid = iid_i_audio_render_client().to_bytes()
  defer @Win32Runtime.keep_alive(out)
  defer @Win32Runtime.keep_alive(iid)
  let hr = self.get_service(
    @Win32Runtime.bytes_ptr(iid),
    @Win32Runtime.bytes_ptr(out),
  )
  @Win32Runtime.check_hresult(hr)
  match IAudioRenderClient::from_raw(@Win32Runtime.read_u64_le(out, 0)) {
    Some(rc) => rc
    None => @Win32Runtime.raise_hresult(e_pointer())
  }
}

///|
/// `IAudioClient::Start`.
pub fn IAudioClient::start_stream(
  self : IAudioClient,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(self.start())
}

///|
/// `IAudioClient::Stop` (`S_FALSE` when already stopped is success).
pub fn IAudioClient::stop_stream(
  self : IAudioClient,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(self.stop())
}

///|
/// `IAudioRenderClient::GetBuffer(frames)`: address of the endpoint buffer
/// (`frames * block_align` bytes); must be followed by `commit_frames`.
pub fn IAudioRenderClient::buffer_ptr(
  self : IAudioRenderClient,
  frames : UInt32,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  let hr = self.get_buffer(frames, @Win32Runtime.bytes_ptr(out))
  @Win32Runtime.check_hresult(hr)
  @Win32Runtime.read_u64_le(out, 0)
}

///|
/// `IAudioRenderClient::ReleaseBuffer(frames, flags)` (`AUDCLNT_BUFFERFLAGS_*`).
pub fn IAudioRenderClient::commit_frames(
  self : IAudioRenderClient,
  frames : UInt32,
  flags~ : UInt32 = 0U,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(self.release_buffer(frames, flags))
}

///|
/// Queue `frames` frames of silence: `GetBuffer` + `ReleaseBuffer(SILENT)`
/// (the buffer contents are ignored by the engine, nothing audible is written).
pub fn IAudioRenderClient::write_silence(
  self : IAudioRenderClient,
  frames : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  if frames == 0U {
    return
  }
  ignore(self.buffer_ptr(frames))
  self.commit_frames(
    frames,
    flags=AUDCLNT_BUFFERFLAGS_SILENT.reinterpret_as_uint(),
  )
}
// ---------------------------------------------------------------------------
// Wave 9: capture client, session volume, event-driven render, loopback capture
// ---------------------------------------------------------------------------

///|
/// `IAudioClient::GetService(iid)` -> owned interface pointer.
fn IAudioClient::service_ptr(
  self : IAudioClient,
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  let iid_b = iid.to_bytes()
  defer @Win32Runtime.keep_alive(out)
  defer @Win32Runtime.keep_alive(iid_b)
  let hr = self.get_service(
    @Win32Runtime.bytes_ptr(iid_b),
    @Win32Runtime.bytes_ptr(out),
  )
  @Win32Runtime.check_hresult(hr)
  match @Win32Runtime.ComPtr::from_raw(@Win32Runtime.read_u64_le(out, 0)) {
    Some(p) => p
    None => @Win32Runtime.raise_hresult(e_pointer())
  }
}

///|
/// `IAudioClient::GetService(IID_IAudioCaptureClient)` (capture or loopback
/// streams only).
pub fn IAudioClient::capture_client(
  self : IAudioClient,
) -> IAudioCaptureClient raise @Win32Runtime.Win32Failure {
  IAudioCaptureClient::from_com_ptr(
    self.service_ptr(iid_i_audio_capture_client()),
  )
}

///|
/// `IAudioClient::GetService(IID_ISimpleAudioVolume)`: the volume of this
/// client's audio session (requires an initialized client).
pub fn IAudioClient::simple_volume(
  self : IAudioClient,
) -> ISimpleAudioVolume raise @Win32Runtime.Win32Failure {
  ISimpleAudioVolume::from_com_ptr(
    self.service_ptr(iid_i_simple_audio_volume()),
  )
}

///|
/// `IAudioClient::SetEventHandle`: signal `event` whenever a buffer period is
/// ready (stream initialized with `AUDCLNT_STREAMFLAGS_EVENTCALLBACK`). The
/// caller keeps ownership of `event` and must keep it open while streaming.
pub fn IAudioClient::bind_event(
  self : IAudioClient,
  event : @Win32Runtime.OwnedHandle,
) -> Unit raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_handle(event)
  @Win32Runtime.check_hresult(self.set_event_handle(event.raw()))
}

///|
/// `ISimpleAudioVolume::GetMasterVolume` (session level, 0.0 ..= 1.0).
pub fn ISimpleAudioVolume::master_volume(
  self : ISimpleAudioVolume,
) -> Float raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(4, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  @Win32Runtime.check_hresult(
    self.get_master_volume(@Win32Runtime.bytes_ptr(out)),
  )
  @Win32Runtime.read_f32_le(out, 0)
}

///|
/// `ISimpleAudioVolume::GetMute` (session mute state).
pub fn ISimpleAudioVolume::is_muted(
  self : ISimpleAudioVolume,
) -> Bool raise @Win32Runtime.Win32Failure {
  read_u32_out(fn(p) { self.get_mute(p) }) != 0U
}

///|
/// `IAudioCaptureClient::GetNextPacketSize` (frames; 0 = no packet ready).
pub fn IAudioCaptureClient::next_packet_frames(
  self : IAudioCaptureClient,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  read_u32_out(fn(p) { self.get_next_packet_size(p) })
}

///|
/// One captured packet from `IAudioCaptureClient::GetBuffer`. `data` points
/// into the endpoint buffer (`frames * block_align` bytes) and is valid only
/// until `release_packet`.
pub struct CapturePacket {
  data : UInt64
  frames : UInt32
  /// `AUDCLNT_BUFFERFLAGS_*` bits.
  flags : UInt32
  device_position : UInt64
  qpc_position : UInt64
}

///|
/// `AUDCLNT_BUFFERFLAGS_SILENT`: treat the packet as silence (ignore `data`).
pub fn CapturePacket::is_silent(self : CapturePacket) -> Bool {
  (self.flags & AUDCLNT_BUFFERFLAGS_SILENT.reinterpret_as_uint()) != 0U
}

///|
/// `AUDCLNT_BUFFERFLAGS_DATA_DISCONTINUITY` (glitch before this packet).
pub fn CapturePacket::is_discontinuity(self : CapturePacket) -> Bool {
  (self.flags & AUDCLNT_BUFFERFLAGS_DATA_DISCONTINUITY.reinterpret_as_uint()) !=
  0U
}

///|
/// `IAudioCaptureClient::GetBuffer`: the next packet, or `None` when the
/// buffer is empty (`AUDCLNT_S_BUFFER_EMPTY`). Every `Some` must be followed
/// by `release_packet(packet.frames)`.
pub fn IAudioCaptureClient::read_packet(
  self : IAudioCaptureClient,
) -> CapturePacket? raise @Win32Runtime.Win32Failure {
  let data = Bytes::make(8, b'\x00')
  let frames = Bytes::make(4, b'\x00')
  let flags = Bytes::make(4, b'\x00')
  let dev = Bytes::make(8, b'\x00')
  let qpc = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(data)
  defer @Win32Runtime.keep_alive(frames)
  defer @Win32Runtime.keep_alive(flags)
  defer @Win32Runtime.keep_alive(dev)
  defer @Win32Runtime.keep_alive(qpc)
  let hr = self.get_buffer(
    @Win32Runtime.bytes_ptr(data),
    @Win32Runtime.bytes_ptr(frames),
    @Win32Runtime.bytes_ptr(flags),
    @Win32Runtime.bytes_ptr(dev),
    @Win32Runtime.bytes_ptr(qpc),
  )
  @Win32Runtime.check_hresult(hr)
  if hr == AUDCLNT_S_BUFFER_EMPTY {
    return None
  }
  Some({
    data: @Win32Runtime.read_u64_le(data, 0),
    frames: @Win32Runtime.read_u32_le(frames, 0),
    flags: @Win32Runtime.read_u32_le(flags, 0),
    device_position: @Win32Runtime.read_u64_le(dev, 0),
    qpc_position: @Win32Runtime.read_u64_le(qpc, 0),
  })
}

///|
/// `IAudioCaptureClient::ReleaseBuffer(frames)` for the last `read_packet`.
pub fn IAudioCaptureClient::release_packet(
  self : IAudioCaptureClient,
  frames : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(self.release_buffer(frames))
}

///|
/// Running totals of a `CaptureSession` (see `CaptureSession::poll`).
pub struct CaptureStats {
  mut packets : Int32
  mut frames : UInt64
  mut silent_packets : Int32
  mut silent_frames : UInt64
  mut discontinuities : Int32
}

///|
/// Shared-mode capture stream (`IAudioClient` + `IAudioCaptureClient`),
/// optionally loopback on a render endpoint. Polling-driven: call `poll`
/// at least once per buffer duration while started. `close` releases every
/// COM object (idempotent).
pub struct CaptureSession {
  client : IAudioClient
  capture : IAudioCaptureClient
  format : MixFormat
  buffer_frames : UInt32
  loopback : Bool
  stats : CaptureStats
  mut started : Bool
  mut closed : Bool
}

///|
/// Open a shared-mode capture stream on `device` in its mix format.
/// `loopback=true` requires a *render* endpoint and records what it plays
/// (`AUDCLNT_STREAMFLAGS_LOOPBACK`); otherwise `device` must be a capture
/// endpoint. `buffer_duration` is in 100 ns units (default 200 ms).
pub fn CaptureSession::open(
  device : @Mmdeviceapi.IMMDevice,
  loopback~ : Bool = false,
  buffer_duration~ : Int64 = 200L * REFTIMES_PER_MILLISEC,
) -> CaptureSession raise @Win32Runtime.Win32Failure {
  let client = activate_audio_client(device)
  errdefer ignore(client.release())
  let format = client.mix_format()
  client.initialize_shared(
    format,
    buffer_duration,
    stream_flags=if loopback { AUDCLNT_STREAMFLAGS_LOOPBACK } else { 0U },
  )
  let buffer_frames = client.buffer_frames()
  let capture = client.capture_client()
  {
    client,
    capture,
    format,
    buffer_frames,
    loopback,
    stats: {
      packets: 0,
      frames: 0UL,
      silent_packets: 0,
      silent_frames: 0UL,
      discontinuities: 0,
    },
    started: false,
    closed: false,
  }
}

///|
/// Loopback capture of the default console render endpoint; `None` when the
/// machine has no render device.
pub fn CaptureSession::open_default_loopback() -> CaptureSession? raise @Win32Runtime.Win32Failure {
  match @Mmdeviceapi.default_render_device() {
    None => None
    Some(dev) => {
      defer ignore(dev.release())
      Some(CaptureSession::open(dev, loopback=true))
    }
  }
}

///|
fn CaptureSession::check_open(
  self : CaptureSession,
) -> Unit raise @Win32Runtime.Win32Failure {
  if self.closed {
    @Win32Runtime.raise_hresult(AUDCLNT_E_NOT_INITIALIZED)
  }
}

///|
/// `IAudioClient::Start`.
pub fn CaptureSession::start(
  self : CaptureSession,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.check_open()
  self.client.start_stream()
  self.started = true
}

///|
/// `IAudioClient::Stop`.
pub fn CaptureSession::stop(
  self : CaptureSession,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.check_open()
  self.client.stop_stream()
  self.started = false
}

///|
/// Drain every ready packet (`GetNextPacketSize` / `GetBuffer` /
/// `ReleaseBuffer`), calling `on_packet` before each release and updating
/// `stats`. Returns the frames read by this call.
pub fn CaptureSession::poll(
  self : CaptureSession,
  on_packet? : (CapturePacket) -> Unit,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  self.check_open()
  let mut total = 0UL
  while self.capture.next_packet_frames() > 0U {
    match self.capture.read_packet() {
      None => break
      Some(p) => {
        if on_packet is Some(f) {
          f(p)
        }
        self.capture.release_packet(p.frames)
        let n = p.frames.to_uint64()
        total = total + n
        self.stats.packets += 1
        self.stats.frames = self.stats.frames + n
        if p.is_silent() {
          self.stats.silent_packets += 1
          self.stats.silent_frames = self.stats.silent_frames + n
        }
        if p.is_discontinuity() {
          self.stats.discontinuities += 1
        }
      }
    }
  }
  total
}

///|
/// Start (if needed), poll every `interval_ms` (GIL-released sleep) for
/// about `duration_ms`, then stop. Returns the session's `stats`.
pub fn CaptureSession::capture_for(
  self : CaptureSession,
  duration_ms : UInt32,
  interval_ms~ : UInt32 = 10U,
) -> CaptureStats raise @Win32Runtime.Win32Failure {
  if !self.started {
    self.start()
  }
  let step = if interval_ms == 0U { 1U } else { interval_ms }
  let mut elapsed = 0U
  while elapsed < duration_ms {
    @Synchapi.sleep_ms(step)
    elapsed = elapsed + step
    ignore(self.poll())
  }
  self.stop()
  ignore(self.poll())
  self.stats
}

///|
/// Stop (best effort) and release the capture + audio clients. Idempotent.
pub fn CaptureSession::close(self : CaptureSession) -> Unit {
  if self.closed {
    return
  }
  self.closed = true
  if self.started {
    ignore(self.client.stop())
    self.started = false
  }
  ignore(self.capture.release())
  ignore(self.client.release())
}

///|
/// Event-driven shared-mode render stream
/// (`AUDCLNT_STREAMFLAGS_EVENTCALLBACK` + `SetEventHandle` on an auto-reset
/// `@Synchapi.Event`). Call `service` in a loop while started: it blocks
/// (GIL released) on the event and refills the free part of the buffer.
/// `close` releases the COM objects and the event (idempotent).
pub struct RenderSession {
  client : IAudioClient
  render : IAudioRenderClient
  event : @Synchapi.Event
  format : MixFormat
  buffer_frames : UInt32
  mut frames_written : UInt64
  mut periods : Int32
  mut started : Bool
  mut closed : Bool
}

///|
/// Open an event-driven shared-mode render stream on `device` in its mix
/// format. `buffer_duration` is in 100 ns units (default 40 ms; the engine
/// may round it up to its period).
pub fn RenderSession::open(
  device : @Mmdeviceapi.IMMDevice,
  buffer_duration~ : Int64 = 40L * REFTIMES_PER_MILLISEC,
) -> RenderSession raise @Win32Runtime.Win32Failure {
  let client = activate_audio_client(device)
  errdefer ignore(client.release())
  let event = @Synchapi.Event::new(false, false)
  errdefer event.close()
  let format = client.mix_format()
  client.initialize_shared(
    format,
    buffer_duration,
    stream_flags=AUDCLNT_STREAMFLAGS_EVENTCALLBACK,
  )
  client.bind_event(event.handle())
  let buffer_frames = client.buffer_frames()
  let render = client.render_client()
  {
    client,
    render,
    event,
    format,
    buffer_frames,
    frames_written: 0UL,
    periods: 0,
    started: false,
    closed: false,
  }
}

///|
fn RenderSession::check_open(
  self : RenderSession,
) -> Unit raise @Win32Runtime.Win32Failure {
  if self.closed {
    @Win32Runtime.raise_hresult(AUDCLNT_E_NOT_INITIALIZED)
  }
}

///|
/// Fill `frames` frames: `fill(ptr, frames)` writes `frames * block_align`
/// bytes at `ptr` and returns `true`, or returns `false` for silence.
fn RenderSession::fill_frames(
  self : RenderSession,
  frames : UInt32,
  fill : ((UInt64, UInt32) -> Bool)?,
) -> Unit raise @Win32Runtime.Win32Failure {
  if frames == 0U {
    return
  }
  match fill {
    None => self.render.write_silence(frames)
    Some(f) => {
      let p = self.render.buffer_ptr(frames)
      let wrote = f(p, frames)
      self.render.commit_frames(
        frames,
        flags=if wrote {
          0U
        } else {
          AUDCLNT_BUFFERFLAGS_SILENT.reinterpret_as_uint()
        },
      )
    }
  }
  self.frames_written = self.frames_written + frames.to_uint64()
}

///|
/// Pre-fill the whole buffer with silence, then `IAudioClient::Start`.
pub fn RenderSession::start(
  self : RenderSession,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.check_open()
  let free = self.buffer_frames - self.client.padding_frames()
  self.fill_frames(free, None)
  self.client.start_stream()
  self.started = true
}

///|
/// Wait (GIL released) up to `timeout_ms` for the buffer event, then fill
/// the free frames (`buffer - padding`) via `fill` (default: silence).
/// Returns the frames written, or `None` when the wait timed out.
pub fn RenderSession::service(
  self : RenderSession,
  timeout_ms : UInt32,
  fill? : (UInt64, UInt32) -> Bool,
) -> UInt32? raise @Win32Runtime.Win32Failure {
  self.check_open()
  if !self.event.wait(timeout_ms) {
    return None
  }
  let free = self.buffer_frames - self.client.padding_frames()
  self.fill_frames(free, fill)
  self.periods += 1
  Some(free)
}

///|
/// Start (if needed) and `service` with silence for about `duration_ms`
/// (measured as `periods * device period`, capped by wall-clock waits),
/// then stop. Raises `ERROR_TIMEOUT` if the engine never signals.
pub fn RenderSession::render_silence_for(
  self : RenderSession,
  duration_ms : UInt32,
) -> Int32 raise @Win32Runtime.Win32Failure {
  if !self.started {
    self.start()
  }
  let (period, _) = self.client.device_period()
  let period_ms = (period / REFTIMES_PER_MILLISEC).to_int()
  let period_ms = if period_ms <= 0 { 10 } else { period_ms }
  let want = duration_ms.reinterpret_as_int() / period_ms + 1
  let start_periods = self.periods
  for _ in 0..<want {
    if self.service(500U) is None {
      @Win32Runtime.raise_win32_error(1460U) // ERROR_TIMEOUT
    }
  }
  self.stop()
  self.periods - start_periods
}

///|
/// `IAudioClient::Stop`.
pub fn RenderSession::stop(
  self : RenderSession,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.check_open()
  self.client.stop_stream()
  self.started = false
}

///|
/// Stop (best effort), release the render + audio clients and close the
/// event. Idempotent.
pub fn RenderSession::close(self : RenderSession) -> Unit {
  if self.closed {
    return
  }
  self.closed = true
  if self.started {
    ignore(self.client.stop())
    self.started = false
  }
  ignore(self.render.release())
  ignore(self.client.release())
  self.event.close()
}
