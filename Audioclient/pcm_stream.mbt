///|
/// - **Overlay**: raii-async
///
/// Native float32 interleaved PCM output stream over WASAPI shared-mode render
/// (for 6-OS `AudioContext` backend parity), plus a deterministic mock mode
/// for host unit tests. Zero new static `.lib` links (`ole32.dll`/`avrt.dll`
/// resolved lazily on Windows).

///|
#derive(Eq, Debug)
pub(all) enum PcmStreamState {
  Created
  Running
  Suspended
  Closed
}

///|
pub extend PcmStreamState with Eq::{equal, not_equal}

///|
pub extend PcmStreamState with @debug.Debug::{to_repr}

///|
pub impl Show for PcmStreamState with fn output(self, logger) {
  let label = match self {
    Created => "Created"
    Running => "Running"
    Suspended => "Suspended"
    Closed => "Closed"
  }
  logger.write_string(label)
}

///|
pub extend PcmStreamState with Show::{output, to_string}

///|
/// Frame-clock & ring-buffer snapshot returned by `PcmOutputStream::clock()`.
#derive(Eq, Debug)
pub(all) struct AudioFrameClock {
  frames_written : UInt64
  frames_played : UInt64
  clock_position : UInt64
  clock_frequency : UInt64
  qpc_position : UInt64
  queued_frames : UInt32
  buffer_frames : UInt32
  sample_rate : UInt32
  channels : UInt32
  underruns : UInt64
}

///|
pub extend AudioFrameClock with Eq::{equal, not_equal}

///|
pub extend AudioFrameClock with @debug.Debug::{to_repr}

///|
/// Stream presentation time in seconds (`IAudioClock::GetPosition / GetFrequency`,
/// falling back to `frames_played / sample_rate`).
pub fn AudioFrameClock::current_time_sec(self : AudioFrameClock) -> Double {
  if self.clock_frequency > 0UL {
    self.clock_position.to_double() / self.clock_frequency.to_double()
  } else if self.sample_rate > 0U {
    self.frames_played.to_double() / self.sample_rate.to_double()
  } else {
    0.0
  }
}

///|
/// Estimated queued + endpoint latency in seconds.
pub fn AudioFrameClock::output_latency_sec(self : AudioFrameClock) -> Double {
  if self.sample_rate == 0U {
    0.0
  } else {
    (self.queued_frames.to_double() + self.buffer_frames.to_double()) /
    self.sample_rate.to_double()
  }
}

///|
type PcmStreamHandle

///|
#external
priv type NullablePcmStreamHandle

///|
#cfg(platform="windows")
#borrow(out_hr_4b)
extern "C" fn win32_pcm_open_ffi(
  sample_rate : UInt32,
  channels : UInt32,
  buffer_ms : UInt32,
  ring_frames : UInt32,
  out_hr_4b : FixedArray[Byte],
) -> NullablePcmStreamHandle = "win32_pcm_open"

///|
extern "C" fn win32_pcm_open_mock_ffi(
  sample_rate : UInt32,
  channels : UInt32,
  ring_frames : UInt32,
) -> NullablePcmStreamHandle = "win32_pcm_open_mock"

///|
#borrow(h)
extern "C" fn win32_pcm_is_null_ffi(h : NullablePcmStreamHandle) -> Bool = "win32_pcm_is_null"

///|
#borrow(h)
extern "C" fn win32_pcm_assume_stream_ffi(
  h : NullablePcmStreamHandle,
) -> PcmStreamHandle = "win32_pcm_assume_stream"

///|
#borrow(h)
extern "C" fn win32_pcm_ring_frames_ffi(h : PcmStreamHandle) -> UInt32 = "win32_pcm_ring_frames"

///|
#borrow(h, samples)
extern "C" fn win32_pcm_push_f32_ffi(
  h : PcmStreamHandle,
  samples : FixedArray[Float],
  frame_offset : Int32,
  frame_count : Int32,
) -> Int32 = "win32_pcm_push_f32"

///|
#borrow(h, buf)
extern "C" fn win32_pcm_push_f32_bytes_ffi(
  h : PcmStreamHandle,
  buf : Bytes,
  byte_len : Int32,
) -> Int32 = "win32_pcm_push_f32_bytes"

///|
#borrow(h)
extern "C" fn win32_pcm_start_ffi(h : PcmStreamHandle) -> Int32 = "win32_pcm_start"

///|
#borrow(h)
extern "C" fn win32_pcm_suspend_ffi(h : PcmStreamHandle) -> Int32 = "win32_pcm_suspend"

///|
#borrow(h)
extern "C" fn win32_pcm_resume_ffi(h : PcmStreamHandle) -> Int32 = "win32_pcm_resume"

///|
#borrow(h)
extern "C" fn win32_pcm_close_ffi(h : PcmStreamHandle) -> Unit = "win32_pcm_close"

///|
#borrow(h)
extern "C" fn win32_pcm_state_ffi(h : PcmStreamHandle) -> Int32 = "win32_pcm_state"

///|
#borrow(h)
extern "C" fn win32_pcm_clear_buffer_ffi(h : PcmStreamHandle) -> Unit = "win32_pcm_clear_buffer"

///|
#borrow(h, out_64b)
extern "C" fn win32_pcm_query_clock_ffi(
  h : PcmStreamHandle,
  out_64b : FixedArray[Byte],
) -> Int32 = "win32_pcm_query_clock"

///|
#borrow(h, out_buf)
extern "C" fn win32_pcm_drain_mock_bytes_ffi(
  h : PcmStreamHandle,
  max_frames : Int32,
  out_buf : FixedArray[Byte],
) -> Int32 = "win32_pcm_drain_mock_bytes"

///|
extern "C" fn win32_pcm_live_streams_ffi() -> Int64 = "win32_pcm_live_streams"

///|
/// Native float32 interleaved PCM output stream backed by WASAPI shared-mode render.
pub struct PcmOutputStream {
  priv handle : PcmStreamHandle
  priv sample_rate : UInt32
  priv channels : UInt32
  priv is_mock : Bool
}

///|
/// Number of currently live (unclosed) `PcmOutputStream` instances.
pub fn live_pcm_streams() -> Int64 {
  win32_pcm_live_streams_ffi()
}

///|
/// Open a real WASAPI shared-mode float32 interleaved PCM render stream on the
/// default console audio endpoint. Off Windows, raises `RequiresWindows`.
#cfg(platform="windows")
pub fn PcmOutputStream::open(
  sample_rate~ : UInt32 = 48000U,
  channels~ : UInt32 = 2U,
  buffer_ms~ : UInt32 = 40U,
  ring_frames~ : UInt32 = 0U,
) -> PcmOutputStream raise @Win32Runtime.Win32Failure {
  let out_hr = FixedArray::make(4, b'\x00')
  let raw = win32_pcm_open_ffi(
    sample_rate, channels, buffer_ms, ring_frames, out_hr,
  )
  let hr = @Win32Runtime.read_i32_le_fixed(out_hr, 0)
  @Win32Runtime.keep_alive_fixed(out_hr)
  if win32_pcm_is_null_ffi(raw) {
    @Win32Runtime.check_hresult(hr)
    @Win32Runtime.raise_hresult(e_pointer())
  }
  let handle = win32_pcm_assume_stream_ffi(raw)
  @Win32Runtime.check_hresult(hr)
  { handle, sample_rate, channels, is_mock: false, }
}

///|
#cfg(not(platform="windows"))
pub fn PcmOutputStream::open(
  sample_rate~ : UInt32 = 48000U,
  channels~ : UInt32 = 2U,
  buffer_ms~ : UInt32 = 40U,
  ring_frames~ : UInt32 = 0U,
) -> PcmOutputStream raise @Win32Runtime.Win32Failure {
  ignore(sample_rate)
  ignore(channels)
  ignore(buffer_ms)
  ignore(ring_frames)
  raise @Win32Runtime.requires_windows(
    "Audioclient.PcmOutputStream::open", 17763,
  )
}

///|
/// Open a deterministic in-memory mock PCM output stream (cross-platform, for
/// host unit tests and offline audio graph verification).
pub fn PcmOutputStream::open_mock(
  sample_rate~ : UInt32 = 48000U,
  channels~ : UInt32 = 2U,
  ring_frames~ : UInt32 = 4096U,
) -> PcmOutputStream raise @Win32Runtime.Win32Failure {
  if sample_rate == 0U || channels == 0U || channels > 8U || ring_frames == 0U {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
  }
  let raw = win32_pcm_open_mock_ffi(sample_rate, channels, ring_frames)
  if win32_pcm_is_null_ffi(raw) {
    @Win32Runtime.raise_hresult(0x8007000EU.reinterpret_as_int())
  }
  let handle = win32_pcm_assume_stream_ffi(raw)
  { handle, sample_rate, channels, is_mock: true, }
}

///|
/// Capacity (in frames) of the software PCM ring buffer.
pub fn PcmOutputStream::ring_frames(self : PcmOutputStream) -> UInt32 {
  win32_pcm_ring_frames_ffi(self.handle)
}

///|
pub fn PcmOutputStream::sample_rate(self : PcmOutputStream) -> UInt32 {
  self.sample_rate
}

///|
pub fn PcmOutputStream::channels(self : PcmOutputStream) -> UInt32 {
  self.channels
}

///|
pub fn PcmOutputStream::is_mock(self : PcmOutputStream) -> Bool {
  self.is_mock
}

///|
pub fn PcmOutputStream::state(self : PcmOutputStream) -> PcmStreamState {
  match win32_pcm_state_ffi(self.handle) {
    0 => Created
    1 => Running
    2 => Suspended
    _ => Closed
  }
}

///|
/// Push interleaved `Float` frames into the render ring buffer. Returns the
/// number of frames actually queued (may be less than requested if the ring is full).
pub fn PcmOutputStream::push_f32_samples(
  self : PcmOutputStream,
  samples : FixedArray[Float],
  frame_offset~ : Int32 = 0,
  frame_count~ : Int32 = -1,
) -> Int32 raise @Win32Runtime.Win32Failure {
  let ch = self.channels.reinterpret_as_int()
  if frame_offset < 0 || ch <= 0 {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
  }
  let total_frames = samples.length() / ch
  if frame_offset > total_frames {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
  }
  let avail_frames = total_frames - frame_offset
  let want = if frame_count < 0 {
    avail_frames
  } else if frame_count > avail_frames {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
    0
  } else {
    frame_count
  }
  let wrote = win32_pcm_push_f32_ffi(self.handle, samples, frame_offset, want)
  if wrote == -2 {
    @Win32Runtime.raise_hresult(AUDCLNT_E_NOT_INITIALIZED)
  } else if wrote < 0 {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
  }
  wrote
}

///|
/// Convenience helper pushing an `ArrayView[Float]` of interleaved samples.
pub fn PcmOutputStream::push_f32_array(
  self : PcmOutputStream,
  samples : ArrayView[Float],
) -> Int32 raise @Win32Runtime.Win32Failure {
  let fixed = FixedArray::makei(samples.length(), i => samples[i])
  self.push_f32_samples(fixed)
}

///|
/// Push raw little-endian IEEE float32 interleaved PCM bytes.
pub fn PcmOutputStream::push_f32_bytes(
  self : PcmOutputStream,
  pcm_bytes : Bytes,
) -> Int32 raise @Win32Runtime.Win32Failure {
  let wrote = win32_pcm_push_f32_bytes_ffi(
    self.handle,
    pcm_bytes,
    pcm_bytes.length(),
  )
  if wrote == -2 {
    @Win32Runtime.raise_hresult(AUDCLNT_E_NOT_INITIALIZED)
  } else if wrote < 0 {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
  }
  wrote
}

///|
pub fn PcmOutputStream::start(
  self : PcmOutputStream,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(win32_pcm_start_ffi(self.handle))
}

///|
pub fn PcmOutputStream::suspend(
  self : PcmOutputStream,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(win32_pcm_suspend_ffi(self.handle))
}

///|
pub fn PcmOutputStream::resume_stream(
  self : PcmOutputStream,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(win32_pcm_resume_ffi(self.handle))
}

///|
pub fn PcmOutputStream::clear_buffer(self : PcmOutputStream) -> Unit {
  win32_pcm_clear_buffer_ffi(self.handle)
}

///|
pub fn PcmOutputStream::close(self : PcmOutputStream) -> Unit {
  win32_pcm_close_ffi(self.handle)
}

///|
/// Query the current frame-clock & ring-buffer snapshot.
pub fn PcmOutputStream::clock(
  self : PcmOutputStream,
) -> AudioFrameClock raise @Win32Runtime.Win32Failure {
  let out = FixedArray::make(64, b'\x00')
  let hr = win32_pcm_query_clock_ffi(self.handle, out)
  @Win32Runtime.check_hresult(hr)
  let snap : AudioFrameClock = {
    frames_written: @Win32Runtime.read_u64_le_fixed(out, 0),
    frames_played: @Win32Runtime.read_u64_le_fixed(out, 8),
    clock_position: @Win32Runtime.read_u64_le_fixed(out, 16),
    clock_frequency: @Win32Runtime.read_u64_le_fixed(out, 24),
    qpc_position: @Win32Runtime.read_u64_le_fixed(out, 32),
    queued_frames: @Win32Runtime.read_u32_le_fixed(out, 40),
    buffer_frames: @Win32Runtime.read_u32_le_fixed(out, 44),
    sample_rate: @Win32Runtime.read_u32_le_fixed(out, 48),
    channels: @Win32Runtime.read_u32_le_fixed(out, 52),
    underruns: @Win32Runtime.read_u64_le_fixed(out, 56),
  }
  @Win32Runtime.keep_alive_fixed(out)
  snap
}

///|
pub fn PcmOutputStream::queued_frames(
  self : PcmOutputStream,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  self.clock().queued_frames
}

///|
/// Current presentation time in seconds (`AudioFrameClock::current_time_sec`).
pub fn PcmOutputStream::current_time(
  self : PcmOutputStream,
) -> Double raise @Win32Runtime.Win32Failure {
  self.clock().current_time_sec()
}

///|
/// Drain up to `max_frames` interleaved float32 frames from a mock stream
/// (advancing `frames_played` and `clock_position`). Returns empty `Bytes` on
/// real WASAPI streams or when suspended/empty.
pub fn PcmOutputStream::drain_mock_f32_bytes(
  self : PcmOutputStream,
  max_frames : Int32,
) -> Bytes {
  if !self.is_mock || max_frames <= 0 {
    return Bytes::make(0, b'\x00')
  }
  let frame_bytes = self.channels.reinterpret_as_int() * 4
  let safe_max = if max_frames > 1048576 { 1048576 } else { max_frames }
  let buf = FixedArray::make(safe_max * frame_bytes, b'\x00')
  let got = win32_pcm_drain_mock_bytes_ffi(self.handle, safe_max, buf)
  if got <= 0 {
    @Win32Runtime.keep_alive_fixed(buf)
    return Bytes::make(0, b'\x00')
  }
  let nbytes = got * frame_bytes
  let res = Bytes::makei(nbytes, i => buf[i])
  @Win32Runtime.keep_alive_fixed(buf)
  res
}

///|
#cfg(platform="windows")
#borrow(out_hr_4b)
extern "C" fn win32_pcm_input_open_ffi(
  sample_rate : UInt32,
  channels : UInt32,
  buffer_ms : UInt32,
  ring_frames : UInt32,
  out_hr_4b : FixedArray[Byte],
) -> NullablePcmStreamHandle = "win32_pcm_input_open"

///|
extern "C" fn win32_pcm_input_open_mock_ffi(
  sample_rate : UInt32,
  channels : UInt32,
  ring_frames : UInt32,
) -> NullablePcmStreamHandle = "win32_pcm_input_open_mock"

///|
#borrow(h, samples)
extern "C" fn win32_pcm_input_inject_mock_f32_ffi(
  h : PcmStreamHandle,
  samples : FixedArray[Float],
  frame_offset : Int32,
  frame_count : Int32,
) -> Int32 = "win32_pcm_input_inject_mock_f32"

///|
#borrow(h, out_samples)
extern "C" fn win32_pcm_input_pull_f32_ffi(
  h : PcmStreamHandle,
  out_samples : FixedArray[Float],
  frame_offset : Int32,
  frame_count : Int32,
) -> Int32 = "win32_pcm_input_pull_f32"

///|
#borrow(h)
extern "C" fn win32_pcm_input_available_frames_ffi(
  h : PcmStreamHandle,
) -> UInt32 = "win32_pcm_input_available_frames"

///|
/// Native float32 interleaved PCM capture stream backed by WASAPI shared-mode
/// capture (`eCapture` + `IAudioCaptureClient`), plus a cross-platform mock mode.
pub struct PcmInputStream {
  priv handle : PcmStreamHandle
  priv sample_rate : UInt32
  priv channels : UInt32
  priv is_mock : Bool
}

///|
/// Open a real WASAPI shared-mode float32 interleaved PCM capture stream on the
/// default console microphone endpoint. Off Windows, raises `RequiresWindows`.
#cfg(platform="windows")
pub fn PcmInputStream::open(
  sample_rate~ : UInt32 = 48000U,
  channels~ : UInt32 = 1U,
  buffer_ms~ : UInt32 = 40U,
  ring_frames~ : UInt32 = 0U,
) -> PcmInputStream raise @Win32Runtime.Win32Failure {
  let out_hr = FixedArray::make(4, b'\x00')
  let raw = win32_pcm_input_open_ffi(
    sample_rate, channels, buffer_ms, ring_frames, out_hr,
  )
  let hr = @Win32Runtime.read_i32_le_fixed(out_hr, 0)
  @Win32Runtime.keep_alive_fixed(out_hr)
  if win32_pcm_is_null_ffi(raw) {
    @Win32Runtime.check_hresult(hr)
    @Win32Runtime.raise_hresult(e_pointer())
  }
  let handle = win32_pcm_assume_stream_ffi(raw)
  @Win32Runtime.check_hresult(hr)
  { handle, sample_rate, channels, is_mock: false, }
}

///|
#cfg(not(platform="windows"))
pub fn PcmInputStream::open(
  sample_rate~ : UInt32 = 48000U,
  channels~ : UInt32 = 1U,
  buffer_ms~ : UInt32 = 40U,
  ring_frames~ : UInt32 = 0U,
) -> PcmInputStream raise @Win32Runtime.Win32Failure {
  ignore(sample_rate)
  ignore(channels)
  ignore(buffer_ms)
  ignore(ring_frames)
  raise @Win32Runtime.requires_windows(
    "Audioclient.PcmInputStream::open", 17763,
  )
}

///|
/// Open a cross-platform in-memory mock PCM capture stream for host testing.
pub fn PcmInputStream::open_mock(
  sample_rate~ : UInt32 = 48000U,
  channels~ : UInt32 = 1U,
  ring_frames~ : UInt32 = 4096U,
) -> PcmInputStream raise @Win32Runtime.Win32Failure {
  if sample_rate == 0U || channels == 0U || channels > 8U || ring_frames == 0U {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
  }
  let raw = win32_pcm_input_open_mock_ffi(sample_rate, channels, ring_frames)
  if win32_pcm_is_null_ffi(raw) {
    @Win32Runtime.raise_hresult(0x8007000EU.reinterpret_as_int())
  }
  let handle = win32_pcm_assume_stream_ffi(raw)
  { handle, sample_rate, channels, is_mock: true, }
}

///|
pub fn PcmInputStream::sample_rate(self : PcmInputStream) -> UInt32 {
  self.sample_rate
}

///|
pub fn PcmInputStream::channels(self : PcmInputStream) -> UInt32 {
  self.channels
}

///|
pub fn PcmInputStream::is_mock(self : PcmInputStream) -> Bool {
  self.is_mock
}

///|
pub fn PcmInputStream::state(self : PcmInputStream) -> PcmStreamState {
  match win32_pcm_state_ffi(self.handle) {
    0 => Created
    1 => Running
    2 => Suspended
    _ => Closed
  }
}

///|
/// Frames currently buffered in the capture ring waiting to be read.
pub fn PcmInputStream::available_read_frames(self : PcmInputStream) -> UInt32 {
  win32_pcm_input_available_frames_ffi(self.handle)
}

///|
/// Inject interleaved float32 samples into the capture ring (mock/test loopback).
pub fn PcmInputStream::inject_mock_f32_samples(
  self : PcmInputStream,
  samples : FixedArray[Float],
  frame_offset~ : Int32 = 0,
  frame_count~ : Int32 = -1,
) -> Int32 raise @Win32Runtime.Win32Failure {
  let ch = self.channels.reinterpret_as_int()
  if frame_offset < 0 || ch <= 0 {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
  }
  let total_frames = samples.length() / ch
  if frame_offset > total_frames {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
  }
  let avail = total_frames - frame_offset
  let want = if frame_count < 0 {
    avail
  } else if frame_count > avail {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
    0
  } else {
    frame_count
  }
  let wrote = win32_pcm_input_inject_mock_f32_ffi(
    self.handle,
    samples,
    frame_offset,
    want,
  )
  if wrote == -2 {
    @Win32Runtime.raise_hresult(AUDCLNT_E_NOT_INITIALIZED)
  } else if wrote < 0 {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
  }
  wrote
}

///|
/// Pull up to `frame_count` captured interleaved float32 frames into `out`.
pub fn PcmInputStream::pull_f32_samples(
  self : PcmInputStream,
  out : FixedArray[Float],
  frame_offset~ : Int32 = 0,
  frame_count~ : Int32 = -1,
) -> Int32 raise @Win32Runtime.Win32Failure {
  let ch = self.channels.reinterpret_as_int()
  if frame_offset < 0 || ch <= 0 {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
  }
  let total_frames = out.length() / ch
  if frame_offset > total_frames {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
  }
  let avail = total_frames - frame_offset
  let want = if frame_count < 0 {
    avail
  } else if frame_count > avail {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
    0
  } else {
    frame_count
  }
  let got = win32_pcm_input_pull_f32_ffi(self.handle, out, frame_offset, want)
  if got == -2 {
    @Win32Runtime.raise_hresult(AUDCLNT_E_NOT_INITIALIZED)
  } else if got < 0 {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
  }
  got
}

///|
pub fn PcmInputStream::start(
  self : PcmInputStream,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(win32_pcm_start_ffi(self.handle))
}

///|
pub fn PcmInputStream::suspend(
  self : PcmInputStream,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(win32_pcm_suspend_ffi(self.handle))
}

///|
pub fn PcmInputStream::resume_stream(
  self : PcmInputStream,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(win32_pcm_resume_ffi(self.handle))
}

///|
pub fn PcmInputStream::clear_buffer(self : PcmInputStream) -> Unit {
  win32_pcm_clear_buffer_ffi(self.handle)
}

///|
pub fn PcmInputStream::close(self : PcmInputStream) -> Unit {
  win32_pcm_close_ffi(self.handle)
}

///|
/// Decoded interleaved float32 PCM audio returned by `decode_audio_bytes`.
#derive(Eq, Debug)
pub(all) struct DecodedAudioPcm {
  sample_rate : UInt32
  channels : UInt32
  frames : UInt32
  samples : FixedArray[Float]
}

///|
pub extend DecodedAudioPcm with Eq::{equal, not_equal}

///|
pub extend DecodedAudioPcm with @debug.Debug::{to_repr}

///|
#borrow(data, out_meta)
extern "C" fn win32_pcm_decode_audio_bytes_ffi(
  data : Bytes,
  offset : Int32,
  len : Int32,
  out_meta : FixedArray[Int32],
) -> FixedArray[Float] = "win32_pcm_decode_audio_bytes"

///|
/// Decode encoded audio bytes (built-in RIFF/WAVE on all hosts; MP3, AAC, M4A,
/// FLAC, WMA, etc. via lazy-loaded Media Foundation on Windows) into
/// interleaved float32 PCM samples.
pub fn decode_audio_bytes(
  data : BytesView,
) -> DecodedAudioPcm raise @Win32Runtime.Win32Failure {
  let backing = data.data()
  let meta : FixedArray[Int32] = [0, 0, 0, 0]
  let samples = win32_pcm_decode_audio_bytes_ffi(
    backing,
    data.start_offset(),
    data.length(),
    meta,
  )
  @Win32Runtime.keep_alive(backing)
  @Win32Runtime.check_hresult(meta[0])
  {
    sample_rate: meta[1].reinterpret_as_uint(),
    channels: meta[2].reinterpret_as_uint(),
    frames: meta[3].reinterpret_as_uint(),
    samples,
  }
}
