// Typed helpers for Windows.Security.Cryptography (hand-written; the generator
// skips WinRT array parameters, so CreateFromByteArray / CopyToByteArray are
// projected here by vtable slot).

///|
/// `CryptographicBuffer.CreateFromByteArray(value)` (statics vtable slot 9):
/// a new `IBuffer` holding a copy of `data`.
pub fn ICryptographicBufferStatics::create_from_bytes(
  self : ICryptographicBufferStatics,
  data : Bytes,
) -> @Windows_Storage_Streams.IBuffer raise @Win32Runtime.Win32Failure {
  let out = FixedArray::make(8, b'\x00')
  let hr = self
    .as_com()
    .call3(
      9,
      data.length().to_uint64(),
      @Win32Runtime.bytes_ptr(data),
      @Win32Runtime.fixed_bytes_ptr(out),
    )
  @Win32Runtime.keep_alive(data)
  @Win32Runtime.check_hresult(hr)
  let raw = @Win32Runtime.read_u64_le(Bytes::from_array(out), 0)
  match @Win32Runtime.ComPtr::from_raw(raw) {
    Some(p) => @Windows_Storage_Streams.IBuffer::from_com(p)
    None => @Win32Runtime.raise_hresult(0x80004003)
  }
}

///|
/// `CryptographicBuffer.CopyToByteArray(buffer)` (statics vtable slot 10):
/// the buffer contents; the COM-task-allocated array is freed here.
#cfg(platform="windows")
pub fn ICryptographicBufferStatics::copy_to_bytes(
  self : ICryptographicBufferStatics,
  buffer : @Windows_Storage_Streams.IBuffer,
) -> Bytes raise @Win32Runtime.Win32Failure {
  let len_out = FixedArray::make(8, b'\x00')
  let ptr_out = FixedArray::make(8, b'\x00')
  let hr = self
    .as_com()
    .call3(
      10,
      buffer.as_com().raw(),
      @Win32Runtime.fixed_bytes_ptr(len_out),
      @Win32Runtime.fixed_bytes_ptr(ptr_out),
    )
  @Win32Runtime.check_hresult(hr)
  let len = @Win32Runtime.read_i32_le(Bytes::from_array(len_out), 0)
  let p = @Win32Runtime.read_u64_le(Bytes::from_array(ptr_out), 0)
  if p == 0UL {
    return b""
  }
  let data = @Win32Runtime.ptr_read_bytes(p, len)
  @Combaseapi.co_task_mem_free(p)
  data
}

///|
#cfg(not(platform="windows"))
pub fn ICryptographicBufferStatics::copy_to_bytes(
  self : ICryptographicBufferStatics,
  buffer : @Windows_Storage_Streams.IBuffer,
) -> Bytes raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(buffer)
  ignore(@Combaseapi.WIN32_PACKAGE)
  @Win32Runtime.raise_hresult(0x80004001)
}
