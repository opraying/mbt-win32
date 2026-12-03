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
  @Win32Runtime.ptr_read_into_fixed(raw_ptr, dst, offset, copy_len)
  @Win32Runtime.keep_alive_com(out_buf.as_com())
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

///|
/// Configured chunk size (in bytes) used by this `WinRtStreamReader`.
pub fn WinRtStreamReader::chunk_size(self : WinRtStreamReader) -> Int32 {
  self.chunk_size
}

///|
/// Configured chunk size (in bytes) used by this `WinRtStreamWriter`.
pub fn WinRtStreamWriter::chunk_size(self : WinRtStreamWriter) -> Int32 {
  self.chunk_size
}

///|
/// Copy the valid bytes (`0..<self.length()`) of an `IBuffer` via
/// `IBufferByteAccess` into a fresh `Bytes`.
pub fn IBuffer::to_bytes(
  self : IBuffer,
) -> Bytes raise @Win32Runtime.Win32Failure {
  let n = self.length().reinterpret_as_int()
  if n <= 0 {
    return b""
  }
  let raw_ptr = buffer_byte_ptr(self)
  let out = @Win32Runtime.ptr_read_bytes(raw_ptr, n)
  @Win32Runtime.keep_alive_com(self.as_com())
  out
}

///|
/// Copy valid bytes from an `IBuffer` directly into `dst` starting at `offset`
/// without allocating an intermediate `Bytes`. Returns the number of bytes
/// copied (clamped to `dst.length() - offset`).
pub fn IBuffer::read_into(
  self : IBuffer,
  dst : FixedArray[Byte],
  offset~ : Int32 = 0,
) -> Int32 raise @Win32Runtime.Win32Failure {
  if offset < 0 || offset >= dst.length() {
    return 0
  }
  let n = self.length().reinterpret_as_int()
  if n <= 0 {
    return 0
  }
  let avail = dst.length() - offset
  let copy_len = if n < avail { n } else { avail }
  let raw_ptr = buffer_byte_ptr(self)
  @Win32Runtime.ptr_read_into_fixed(raw_ptr, dst, offset, copy_len)
  @Win32Runtime.keep_alive_com(self.as_com())
  copy_len
}

///|
/// Write `data` (`BytesView`) directly into an `IBuffer`'s backing store via
/// `IBufferByteAccess` and update `self.set_length(data.length())`. Raises
/// `E_INVALIDARG` (`0x80070057`) if `data.length()` exceeds `self.capacity()`.
pub fn IBuffer::write_bytes(
  self : IBuffer,
  data : BytesView,
) -> Unit raise @Win32Runtime.Win32Failure {
  let n = data.length()
  let cap = self.capacity().reinterpret_as_int()
  if n > cap {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int())
  }
  if n > 0 {
    let raw_ptr = buffer_byte_ptr(self)
    @Win32Runtime.ptr_write_bytes_view(raw_ptr, data)
    @Win32Runtime.keep_alive_com(self.as_com())
  }
  self.set_length(n.reinterpret_as_uint())
}

///|
/// Decode the valid bytes of an `IBuffer` as UTF-8 (lossy on invalid bytes).
pub fn IBuffer::as_string_utf8(
  self : IBuffer,
) -> String raise @Win32Runtime.Win32Failure {
  let raw = self.to_bytes()
  @Win32Runtime.from_cstr_slice(raw, raw.length())
}

///|
/// Reset the `IBuffer`'s valid length to `0` without reallocating its backing store.
pub fn IBuffer::clear(self : IBuffer) -> Unit raise @Win32Runtime.Win32Failure {
  self.set_length(0U)
}

///|
/// Allocate a new WinRT `Buffer` sized to `data.length()` and populate it from
/// `data` (`BytesView`). Caller owns the returned `IBuffer` (`release()` when done).
pub fn buffer_from_bytes(
  data : BytesView,
) -> IBuffer raise @Win32Runtime.Win32Failure {
  let buf = default_alloc_buffer(data.length())
  errdefer buf.release()
  buf.write_bytes(data)
  buf
}

///|
/// Wrap this `IInputStream` as a `@io.BinaryReader` (`WinRtStreamReader`).
pub fn IInputStream::to_binary_reader(
  self : IInputStream,
  chunk_size~ : Int32 = DEFAULT_STREAM_CHUNK_SIZE,
) -> WinRtStreamReader {
  WinRtStreamReader::new(self, chunk_size~)
}

///|
/// Wrap this `IOutputStream` as a `@io.BinaryWriter` (`WinRtStreamWriter`).
pub fn IOutputStream::to_binary_writer(
  self : IOutputStream,
  chunk_size~ : Int32 = DEFAULT_STREAM_CHUNK_SIZE,
) -> WinRtStreamWriter {
  WinRtStreamWriter::new(self, chunk_size~)
}

///|
/// Run `f` with a scoped `WinRtStreamReader` over `stream`, deterministically
/// releasing the reader and its scratch `IBuffer` on return or error.
pub fn[T] with_stream_reader(
  stream : IInputStream,
  f : (WinRtStreamReader) -> T raise?,
  chunk_size~ : Int32 = DEFAULT_STREAM_CHUNK_SIZE,
) -> T raise? {
  let reader = WinRtStreamReader::new(stream, chunk_size~)
  defer reader.release()
  f(reader)
}

///|
/// Run `f` with a scoped `WinRtStreamWriter` over `stream`, deterministically
/// releasing the writer and its scratch `IBuffer` on return or error.
pub fn[T] with_stream_writer(
  stream : IOutputStream,
  f : (WinRtStreamWriter) -> T raise?,
  chunk_size~ : Int32 = DEFAULT_STREAM_CHUNK_SIZE,
) -> T raise? {
  let writer = WinRtStreamWriter::new(stream, chunk_size~)
  defer writer.release()
  f(writer)
}

///|
/// Read all remaining bytes from `stream` asynchronously using a scoped
/// `WinRtStreamReader`.
pub async fn read_all_bytes_async(
  stream : IInputStream,
  chunk_size~ : Int32 = DEFAULT_STREAM_CHUNK_SIZE,
) -> Bytes {
  let reader = WinRtStreamReader::new(stream, chunk_size~)
  defer reader.release()
  reader.read_all()
}

///|
/// Copy all remaining bytes from `src` to `dst` asynchronously, flushing `dst`
/// on completion, and return the total byte count copied.
pub async fn copy_stream_async(
  src : IInputStream,
  dst : IOutputStream,
  chunk_size~ : Int32 = DEFAULT_STREAM_CHUNK_SIZE,
) -> Int64 {
  let reader = WinRtStreamReader::new(src, chunk_size~)
  defer reader.release()
  let writer = WinRtStreamWriter::new(dst, chunk_size~)
  defer writer.release()
  let mut total = 0L
  while true {
    match reader.read() {
      None => break
      Some(chunk) => {
        writer.write(chunk[:])
        total = total + chunk.length().to_int64()
      }
    }
  }
  writer.flush_partial_data()
  total
}
