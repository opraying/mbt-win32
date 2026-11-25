///|
/// - **Overlay**: stdlib-traits
///
/// `@io.BinaryReader` and `@io.BinaryWriter` adapters over WinRT
/// `IInputStream` and `IOutputStream` using `IBuffer` + `IBufferByteAccess`
/// (`{905a0fef-bc53-11df-8c49-001e4fc686da}`).

///|
const DEFAULT_STREAM_CHUNK_SIZE : Int32 = 65536

///|
/// `IBufferByteAccess` IID `{905a0fef-bc53-11df-8c49-001e4fc686da}`.
fn iid_ibuffer_byte_access() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0x905A0FEFU, 0xBC53, 0x11DF, b'\x8C', b'\x49', b'\x00', b'\x1E', b'\x4F', b'\xC6',
    b'\x86', b'\xDA',
  )
}

///|
/// Obtain the raw backing byte address of an `IBuffer` via `IBufferByteAccess::Buffer` (slot 3).
fn buffer_byte_ptr(buf : IBuffer) -> UInt64 raise @Win32Runtime.Win32Failure {
  let access = buf.as_com().query_interface(iid_ibuffer_byte_access())
  defer ignore(access.release())
  let out8 = FixedArray::make(8, b'\x00')
  let hr = access.call1(3, @Win32Runtime.fixed_bytes_ptr(out8))
  @Win32Runtime.check_hresult(hr)
  let ptr = @Win32Runtime.read_u64_le_fixed(out8, 0)
  if ptr == 0UL {
    @Win32Runtime.raise_hresult(0x80004003U.reinterpret_as_int())
  }
  ptr
}

///|
fn default_alloc_buffer(
  cap : Int32,
) -> IBuffer raise @Win32Runtime.Win32Failure {
  let factory = buffer_factory()
  defer factory.release()
  factory.create(cap.reinterpret_as_uint())
}

///|
priv struct BufferScratch {
  alloc : (Int32) -> IBuffer raise @Win32Runtime.Win32Failure
  mut buf : IBuffer?
  mut cap : Int32
}

///|
fn BufferScratch::new(
  alloc : (Int32) -> IBuffer raise @Win32Runtime.Win32Failure,
) -> BufferScratch {
  { alloc, buf: None, cap: 0, }
}

///|
fn BufferScratch::ensure(
  self : BufferScratch,
  needed : Int32,
) -> IBuffer raise @Win32Runtime.Win32Failure {
  if self.buf is Some(b) && self.cap >= needed {
    return b
  }
  self.release()
  let b = (self.alloc)(needed)
  self.buf = Some(b)
  self.cap = needed
  b
}

///|
fn BufferScratch::release(self : BufferScratch) -> Unit {
  if self.buf is Some(b) {
    b.release()
    self.buf = None
    self.cap = 0
  }
}

///|
fn clamp_chunk_size(chunk_size : Int32) -> Int32 {
  if chunk_size < 1 {
    1
  } else {
    chunk_size
  }
}

///|
/// Asynchronous `@io.BinaryReader` adapter over a WinRT `IInputStream`.
pub struct WinRtStreamReader {
  priv stream : IInputStream
  priv ctrl : @io.BinaryReaderController
  priv chunk_size : Int32
  priv scratch : BufferScratch
}

///|
fn WinRtStreamReader::with_allocator(
  stream : IInputStream,
  chunk_size : Int32,
  alloc : (Int32) -> IBuffer raise @Win32Runtime.Win32Failure,
) -> WinRtStreamReader {
  {
    stream: IInputStream::from_com(stream.as_com().clone()),
    ctrl: @io.BinaryReaderController(),
    chunk_size: clamp_chunk_size(chunk_size),
    scratch: BufferScratch::new(alloc),
  }
}

///|
/// Create a `WinRtStreamReader` over `stream` (takes an independent COM reference;
/// call `release()` / `close()` when finished).
pub fn WinRtStreamReader::new(
  stream : IInputStream,
  chunk_size~ : Int32 = DEFAULT_STREAM_CHUNK_SIZE,
) -> WinRtStreamReader {
  WinRtStreamReader::with_allocator(stream, chunk_size, default_alloc_buffer)
}

///|
/// Release the internal scratch `IBuffer` and cloned `IInputStream` reference.
/// Idempotent.
pub fn WinRtStreamReader::release(self : WinRtStreamReader) -> Unit {
  self.scratch.release()
  self.stream.release()
}

///|
/// Alias for `release()`.
pub fn WinRtStreamReader::close(self : WinRtStreamReader) -> Unit {
  self.release()
}

///|
pub impl @io.BinaryReader for WinRtStreamReader

///|
impl @io.BinaryReaderImpl for WinRtStreamReader with fn name(_self) {
  "@Windows_Storage_Streams.WinRtStreamReader"
}

///|
impl @io.BinaryReaderImpl for WinRtStreamReader with fn get_controller(self) {
  self.ctrl
}

///|
impl @io.BinaryReaderImpl for WinRtStreamReader with fn raw_read_impl(
  self,
  dst,
  offset~,
  max_len~,
) {
  if max_len <= 0 {
    return 0
  }
  if self.stream.as_com().is_null() {
    @Win32Runtime.raise_hresult(0x80070006U.reinterpret_as_int())
  }
  let want = if max_len < self.chunk_size { max_len } else { self.chunk_size }
  let buf = self.scratch.ensure(want)
  buf.set_length(0U)
  let out_buf = self.stream.read_async(
    buf,
    want.reinterpret_as_uint(),
    InputStreamOptions::partial(),
  )
  defer out_buf.release()
  let n = out_buf.length().reinterpret_as_int()
  if n <= 0 {
    return 0
  }
  let copy_len = if n > max_len { max_len } else { n }
  let raw_ptr = buffer_byte_ptr(out_buf)
  let data = @Win32Runtime.ptr_read_bytes(raw_ptr, copy_len)
  @Win32Runtime.keep_alive_com(out_buf.as_com())
  dst.blit_from_bytes(offset, data, 0, copy_len)
  copy_len
}

///|
pub extend WinRtStreamReader with @io.BinaryReader::{
  read_into,
  read,
  read_at_least,
  peek,
  peek_at_least,
  read_exactly,
  drop_exactly,
  peek_exactly,
  read_all,
  drop_all,
  read_until,
  peek_until,
}

///|
/// Asynchronous `@io.BinaryWriter` adapter over a WinRT `IOutputStream`.
pub struct WinRtStreamWriter {
  priv stream : IOutputStream
  priv ctrl : @io.BinaryWriterController
  priv chunk_size : Int32
  priv scratch : BufferScratch
}

///|
fn WinRtStreamWriter::with_allocator(
  stream : IOutputStream,
  chunk_size : Int32,
  alloc : (Int32) -> IBuffer raise @Win32Runtime.Win32Failure,
) -> WinRtStreamWriter {
  {
    stream: IOutputStream::from_com(stream.as_com().clone()),
    ctrl: @io.BinaryWriterController(),
    chunk_size: clamp_chunk_size(chunk_size),
    scratch: BufferScratch::new(alloc),
  }
}

///|
/// Create a `WinRtStreamWriter` over `stream` (takes an independent COM reference;
/// call `release()` / `close()` when finished).
pub fn WinRtStreamWriter::new(
  stream : IOutputStream,
  chunk_size~ : Int32 = DEFAULT_STREAM_CHUNK_SIZE,
) -> WinRtStreamWriter {
  WinRtStreamWriter::with_allocator(stream, chunk_size, default_alloc_buffer)
}

///|
/// Release the internal scratch `IBuffer` and cloned `IOutputStream` reference.
/// Idempotent.
pub fn WinRtStreamWriter::release(self : WinRtStreamWriter) -> Unit {
  self.scratch.release()
  self.stream.release()
}

///|
/// Alias for `release()`.
pub fn WinRtStreamWriter::close(self : WinRtStreamWriter) -> Unit {
  self.release()
}

///|
pub impl @io.BinaryWriter for WinRtStreamWriter

///|
impl @io.BinaryWriterImpl for WinRtStreamWriter with fn name(_self) {
  "@Windows_Storage_Streams.WinRtStreamWriter"
}

///|
impl @io.BinaryWriterImpl for WinRtStreamWriter with fn get_controller(self) {
  self.ctrl
}

///|
impl @io.BinaryWriterImpl for WinRtStreamWriter with fn raw_write_impl(
  self,
  buf,
  offset~,
  len~,
) {
  if len <= 0 {
    return 0
  }
  if self.stream.as_com().is_null() {
    @Win32Runtime.raise_hresult(0x80070006U.reinterpret_as_int())
  }
  let chunk = if len < self.chunk_size { len } else { self.chunk_size }
  let ibuf = self.scratch.ensure(chunk)
  let raw_ptr = buffer_byte_ptr(ibuf)
  @Win32Runtime.ptr_write_bytes_view(raw_ptr, buf[offset:offset + chunk])
  @Win32Runtime.keep_alive_com(ibuf.as_com())
  ibuf.set_length(chunk.reinterpret_as_uint())
  let written = self.stream.write_async(ibuf).reinterpret_as_int()
  if written <= 0 {
    @Win32Runtime.raise_hresult(0x80004005U.reinterpret_as_int())
  }
  written
}

///|
impl @io.BinaryWriterImpl for WinRtStreamWriter with fn flush_partial_data(self) {
  if self.stream.as_com().is_null() {
    @Win32Runtime.raise_hresult(0x80070006U.reinterpret_as_int())
  }
  ignore(self.stream.flush_async())
}

///|
pub extend WinRtStreamWriter with @io.BinaryWriter::{
  write,
  write_reader,
  flush_partial_data,
}
