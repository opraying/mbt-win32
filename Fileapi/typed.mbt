///|
/// - **Overlay**: c-procedural
///
/// Typed helpers over Fileapi sys bindings.
#cfg(platform="windows")
#deprecated("use `delete_file`")
pub fn try_delete_file_a(
  path_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(path_z)
  @Win32Runtime.result_from_bool(delete_file_a(@Win32Runtime.cstr_ptr(path_z)))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `delete_file`")
pub fn try_delete_file_a(
  path_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(path_z)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `delete_file`")
pub fn try_delete_file_w(
  path_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(path_z)
  @Win32Runtime.result_from_bool(
    delete_file_w(@Win32Runtime.wide_cstr_ptr(path_z)),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `delete_file`")
pub fn try_delete_file_w(
  path_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(path_z)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_file_attributes`")
pub fn try_get_file_attributes_a(path_z : Bytes) -> UInt32 {
  defer @Win32Runtime.keep_alive(path_z)
  get_file_attributes_a(@Win32Runtime.cstr_ptr(path_z))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_file_attributes`")
pub fn try_get_file_attributes_a(path_z : Bytes) -> UInt32 {
  ignore(path_z)
  0xFFFFFFFFU
}

///|
#cfg(platform="windows")
#deprecated("use `get_file_attributes`")
pub fn try_get_file_attributes_w(path_z : Bytes) -> UInt32 {
  defer @Win32Runtime.keep_alive(path_z)
  get_file_attributes_w(@Win32Runtime.wide_cstr_ptr(path_z))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_file_attributes`")
pub fn try_get_file_attributes_w(path_z : Bytes) -> UInt32 {
  ignore(path_z)
  0xFFFFFFFFU
}

///|
/// Flush file buffers for `h_file` (`FlushFileBuffers`).
#cfg(platform="windows")
pub fn flush(h_file : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(flush_file_buffers_sys(h_file))
}

///|
#cfg(not(platform="windows"))
pub fn flush(h_file : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_file)
  Ok(())
}

///|
/// Close a directory find handle (`FindClose`).
#cfg(platform="windows")
pub fn close_find(
  h_find_file : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(find_close_sys(h_find_file))
}

///|
#cfg(not(platform="windows"))
pub fn close_find(
  h_find_file : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_find_file)
  Ok(())
}

///|
/// Flush file buffers (`FlushFileBuffers`), raising `Win32Failure` on error.
pub fn flush_checked(h_file : UInt64) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.unwrap_win32(flush(h_file))
}

///|
/// Close a find handle (`FindClose`), raising `Win32Failure` on error.
pub fn close_find_checked(
  h_find_file : UInt64,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.unwrap_win32(close_find(h_find_file))
}

///|
/// Query the file type (`FILE_TYPE_*`) of `h_file` (`GetFileType`).
#cfg(platform="windows")
pub fn file_type(h_file : UInt64) -> UInt32 {
  get_file_type(h_file)
}

///|
#cfg(not(platform="windows"))
pub fn file_type(h_file : UInt64) -> UInt32 {
  ignore(h_file)
  0
}

///|
/// Return whether the file APIs operate in the ANSI code page (`AreFileApisANSI`).
#cfg(platform="windows")
pub fn are_ansi() -> Bool {
  @Win32Runtime.bool_from_win32(are_file_apis_ansi())
}

///|
#cfg(not(platform="windows"))
pub fn are_ansi() -> Bool {
  false
}

///|
#cfg(platform="windows")
#deprecated("use `create_file`")
pub fn try_create_file_w(
  path_z : Bytes,
  dw_desired_access : UInt32,
  dw_share_mode : UInt32,
  dw_creation_disposition : UInt32,
  dw_flags_and_attributes : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(path_z)
  let h = create_file_w(
    @Win32Runtime.wide_cstr_ptr(path_z),
    dw_desired_access,
    dw_share_mode,
    @Win32Runtime.null_ptr(),
    dw_creation_disposition,
    dw_flags_and_attributes,
    0UL,
  )
  @Win32Runtime.result_from_handle(h)
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_file`")
pub fn try_create_file_w(
  path_z : Bytes,
  dw_desired_access : UInt32,
  dw_share_mode : UInt32,
  dw_creation_disposition : UInt32,
  dw_flags_and_attributes : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(path_z)
  ignore(dw_desired_access)
  ignore(dw_share_mode)
  ignore(dw_creation_disposition)
  ignore(dw_flags_and_attributes)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `create_directory`")
pub fn try_create_directory_w(
  path_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(path_z)
  @Win32Runtime.result_from_bool(
    create_directory_w(
      @Win32Runtime.wide_cstr_ptr(path_z),
      @Win32Runtime.null_ptr(),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `create_directory`")
pub fn try_create_directory_w(
  path_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(path_z)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `remove_directory`")
pub fn try_remove_directory_w(
  path_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(path_z)
  @Win32Runtime.result_from_bool(
    remove_directory_w(@Win32Runtime.wide_cstr_ptr(path_z)),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `remove_directory`")
pub fn try_remove_directory_w(
  path_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(path_z)
  Ok(())
}

///|
/// Truncate or extend `h_file` to the current file pointer (`SetEndOfFile`).
#cfg(platform="windows")
pub fn set_end(h_file : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(set_end_of_file_sys(h_file))
}

///|
#cfg(not(platform="windows"))
pub fn set_end(h_file : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_file)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn temp_path_string() -> String {
  let cap = 262
  let buf = FixedArray::make(cap * 2, b'\x00')
  let n = get_temp_path_w(
    cap.reinterpret_as_uint(),
    @Win32Runtime.fixed_bytes_ptr(buf),
  )
  if n == 0U {
    return ""
  }
  let len = n.reinterpret_as_int()
  if len < cap {
    return @Win32Runtime.from_wide_fixed_slice(buf, len)
  }
  let buf2 = FixedArray::make((len + 1) * 2, b'\x00')
  let n2 = get_temp_path_w(
    (len + 1).reinterpret_as_uint(),
    @Win32Runtime.fixed_bytes_ptr(buf2),
  )
  if n2 == 0U {
    ""
  } else {
    @Win32Runtime.from_wide_fixed_slice(buf2, n2.reinterpret_as_int())
  }
}

///|
#cfg(not(platform="windows"))
pub fn temp_path_string() -> String {
  ""
}

///|
#cfg(platform="windows")
pub fn file_attributes(path : String) -> UInt32 {
  @Win32Runtime.with_wide_cstr(path, fn(ptr) { get_file_attributes_w(ptr) })
}

///|
#cfg(not(platform="windows"))
pub fn file_attributes(path : String) -> UInt32 {
  ignore(path)
  0xFFFFFFFFU
}

///|
#cfg(platform="windows")
pub fn create_file_owned(
  path : String,
  dw_desired_access : UInt32,
  dw_share_mode : UInt32,
  dw_creation_disposition : UInt32,
  dw_flags_and_attributes : UInt32,
) -> @Win32Runtime.OwnedHandle raise @Win32Runtime.Win32Failure {
  let h = @Win32Runtime.with_wide_cstr(path, fn(ptr) {
    create_file_w(
      ptr,
      dw_desired_access,
      dw_share_mode,
      @Win32Runtime.null_ptr(),
      dw_creation_disposition,
      dw_flags_and_attributes,
      0UL,
    )
  })
  @Win32Runtime.OwnedHandle::from_raw_checked(h)
}

///|
#cfg(not(platform="windows"))
pub fn create_file_owned(
  path : String,
  dw_desired_access : UInt32,
  dw_share_mode : UInt32,
  dw_creation_disposition : UInt32,
  dw_flags_and_attributes : UInt32,
) -> @Win32Runtime.OwnedHandle raise @Win32Runtime.Win32Failure {
  ignore(path)
  ignore(dw_desired_access)
  ignore(dw_share_mode)
  ignore(dw_creation_disposition)
  ignore(dw_flags_and_attributes)
  @Win32Runtime.OwnedHandle::from_raw_checked(0UL)
}

///|
const IO_CHUNK : Int32 = 65536

///|
/// `INVALID_FILE_ATTRIBUTES`.
const INVALID_FILE_ATTRIBUTES : UInt32 = 0xFFFFFFFFU

///|
const FILE_FLAG_OVERLAPPED_RAW : UInt32 = 0x40000000U

///|
const ERROR_HANDLE_EOF_RAW : UInt32 = 38U

///|
const ERROR_BROKEN_PIPE_RAW : UInt32 = 109U

///|
const ERROR_IO_PENDING_RAW : UInt32 = 997U

///|
#cfg(not(platform="windows"))
const ERROR_NOT_SUPPORTED_RAW : UInt32 = 50U

///|
/// Raise `Win32ErrorCode(code)` (`Win32Failure` is read-only outside Win32Runtime).
fn[T] file_fail(code : UInt32) -> T raise @Win32Runtime.Win32Failure {
  @Win32Runtime.set_last_error(code)
  @Win32Runtime.check_win32_bool(0)
  abort("unreachable")
}

///|
fn close_checked(
  h : @Win32Runtime.OwnedHandle,
) -> Unit raise @Win32Runtime.Win32Failure {
  match h.close() {
    Ok(_) => ()
    Err(code) => file_fail(code)
  }
}

///|
/// Zeroed 32-byte `OVERLAPPED` with `Offset`/`OffsetHigh` set to `offset`.
/// Keep it alive (and unmoved) until the I/O it describes completes.
pub fn new_overlapped(offset : UInt64) -> Bytes {
  let arr = FixedArray::make(SIZEOF_OVERLAPPED, b'\x00')
  @Win32Runtime.write_u64_le(arr, OFF_OVERLAPPED_Anonymous, offset)
  Bytes::from_array(arr)
}

///|
/// Synchronously write all of `data` (`BytesView`) to `h` (`WriteFile`, NULL OVERLAPPED)
/// without an intermediate copy. Returns the byte count written (== `data.length()`).
#cfg(platform="windows")
pub fn write_handle_view(
  h : UInt64,
  data : BytesView,
) -> Int32 raise @Win32Runtime.Win32Failure {
  let backing = data.data()
  defer @Win32Runtime.keep_alive(backing)
  let base = @Win32Runtime.ptr_offset(
    @Win32Runtime.bytes_ptr(backing),
    data.start_offset(),
  )
  let total = data.length()
  let mut done = 0
  while done < total {
    let want = if total - done > IO_CHUNK { IO_CHUNK } else { total - done }
    let n = Bytes::make(4, b'\x00')
    let ok = write_file(
      h,
      @Win32Runtime.ptr_offset(base, done),
      want.reinterpret_as_uint(),
      @Win32Runtime.bytes_ptr(n),
      0UL,
    )
    @Win32Runtime.keep_alive(n)
    @Win32Runtime.keep_alive(backing)
    @Win32Runtime.check_win32_bool(ok)
    let wrote = @Win32Runtime.read_u32_le(n, 0).reinterpret_as_int()
    if wrote == 0 {
      break
    }
    done = done + wrote
  }
  done
}

///|
#cfg(not(platform="windows"))
pub fn write_handle_view(
  h : UInt64,
  data : BytesView,
) -> Int32 raise @Win32Runtime.Win32Failure {
  ignore(h)
  ignore(data)
  file_fail(ERROR_NOT_SUPPORTED_RAW)
}

///|
/// Synchronously write all of `data` to `h` (`WriteFile`, NULL OVERLAPPED).
/// Returns the byte count written (== `data.length()`).
pub fn write_handle(
  h : UInt64,
  data : Bytes,
) -> Int32 raise @Win32Runtime.Win32Failure {
  write_handle_view(h, data[:])
}

///|
/// One synchronous `ReadFile` of up to `max` bytes. Returns an empty `Bytes`
/// at end of stream (0 bytes read, `ERROR_HANDLE_EOF`, or `ERROR_BROKEN_PIPE`
/// when the pipe writer has closed); other failures raise.
#cfg(platform="windows")
pub fn read_handle(
  h : UInt64,
  max : Int32,
) -> Bytes raise @Win32Runtime.Win32Failure {
  let buf = Bytes::make(if max > 0 { max } else { 1 }, b'\x00')
  let n = Bytes::make(4, b'\x00')
  let ok = read_file(
    h,
    @Win32Runtime.bytes_ptr(buf),
    buf.length().reinterpret_as_uint(),
    @Win32Runtime.bytes_ptr(n),
    0UL,
  )
  @Win32Runtime.keep_alive(n)
  @Win32Runtime.keep_alive(buf)
  if ok == 0 {
    let err = @Win32Runtime.get_last_error()
    if err == ERROR_BROKEN_PIPE_RAW || err == ERROR_HANDLE_EOF_RAW {
      return Bytes::make(0, b'\x00')
    }
    file_fail(err)
  }
  let got = @Win32Runtime.read_u32_le(n, 0).reinterpret_as_int()
  buf[0:got].to_owned()
}

///|
#cfg(not(platform="windows"))
pub fn read_handle(
  h : UInt64,
  max : Int32,
) -> Bytes raise @Win32Runtime.Win32Failure {
  ignore(h)
  ignore(max)
  ignore(ERROR_BROKEN_PIPE_RAW)
  ignore(ERROR_HANDLE_EOF_RAW)
  file_fail(ERROR_NOT_SUPPORTED_RAW)
}

///|
/// Read from `h` until end of stream (see `read_handle`).
pub fn read_handle_to_end(h : UInt64) -> Bytes raise @Win32Runtime.Win32Failure {
  let acc : Array[Byte] = []
  while true {
    let chunk = read_handle(h, IO_CHUNK)
    if chunk.length() == 0 {
      break
    }
    for b in chunk {
      acc.push(b)
    }
  }
  Bytes::from_array(acc)
}

///|
/// Start an overlapped `WriteFile` on a handle opened with
/// `FILE_FLAG_OVERLAPPED` (see `open_overlapped`). `overlapped` comes from
/// `new_overlapped(offset)`. Returns `true` if it completed immediately,
/// `false` if pending (`ERROR_IO_PENDING`); other failures raise. In both
/// cases a completion packet is queued if `h` is associated with an IOCP.
/// The caller must keep `data` and `overlapped` alive until completion.
#cfg(platform="windows")
pub fn write_handle_overlapped(
  h : UInt64,
  data : Bytes,
  overlapped : Bytes,
) -> Bool raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive(data)
  defer @Win32Runtime.keep_alive(overlapped)
  let n = Bytes::make(4, b'\x00')
  let ok = write_file(
    h,
    @Win32Runtime.bytes_ptr(data),
    data.length().reinterpret_as_uint(),
    @Win32Runtime.bytes_ptr(n),
    @Win32Runtime.bytes_ptr(overlapped),
  )
  @Win32Runtime.keep_alive(n)
  if ok != 0 {
    return true
  }
  let err = @Win32Runtime.get_last_error()
  if err == ERROR_IO_PENDING_RAW {
    false
  } else {
    file_fail(err)
  }
}

///|
#cfg(not(platform="windows"))
pub fn write_handle_overlapped(
  h : UInt64,
  data : Bytes,
  overlapped : Bytes,
) -> Bool raise @Win32Runtime.Win32Failure {
  ignore(h)
  ignore(data)
  ignore(overlapped)
  ignore(ERROR_IO_PENDING_RAW)
  file_fail(ERROR_NOT_SUPPORTED_RAW)
}

///|
/// Open `path` read/write with `FILE_FLAG_OVERLAPPED` (for IOCP use).
/// `create = true` → `CREATE_ALWAYS`, else `OPEN_EXISTING`.
pub fn open_overlapped(
  path : String,
  create : Bool,
) -> @Win32Runtime.OwnedHandle raise @Win32Runtime.Win32Failure {
  let disposition = if create {
    @Foundation.CREATE_ALWAYS
  } else {
    @Foundation.OPEN_EXISTING
  }
  create_file_owned(
    path,
    @Foundation.GENERIC_READ | @Foundation.GENERIC_WRITE,
    @Foundation.FILE_SHARE_READ,
    disposition,
    FILE_FLAG_OVERLAPPED_RAW | @Foundation.FILE_ATTRIBUTE_NORMAL,
  )
}

///|
/// Create/truncate `path` and write `data` (`BytesView`) without an intermediate copy.
pub fn write_file_bytes_view(
  path : String,
  data : BytesView,
) -> Unit raise @Win32Runtime.Win32Failure {
  let h = create_file_owned(
    path,
    @Foundation.GENERIC_WRITE,
    0,
    @Foundation.CREATE_ALWAYS,
    @Foundation.FILE_ATTRIBUTE_NORMAL,
  )
  defer ignore(h.close())
  let wrote = write_handle_view(h.raw(), data)
  if wrote != data.length() {
    // ERROR_WRITE_FAULT (29): short write without an error code.
    file_fail(29U)
  }
  close_checked(h)
}

///|
/// Create/truncate `path` and write `data` to it.
pub fn write_file_bytes(
  path : String,
  data : Bytes,
) -> Unit raise @Win32Runtime.Win32Failure {
  write_file_bytes_view(path, data[:])
}

///|
/// Read the whole file at `path`.
pub fn read_file_bytes(path : String) -> Bytes raise @Win32Runtime.Win32Failure {
  let h = create_file_owned(
    path,
    @Foundation.GENERIC_READ,
    @Foundation.FILE_SHARE_READ,
    @Foundation.OPEN_EXISTING,
    @Foundation.FILE_ATTRIBUTE_NORMAL,
  )
  defer ignore(h.close())
  let data = read_handle_to_end(h.raw())
  close_checked(h)
  data
}

///|
/// `true` if `path` names an existing file or directory
/// (`GetFileAttributesW != INVALID_FILE_ATTRIBUTES`).
pub fn file_exists(path : String) -> Bool {
  file_attributes(path) != INVALID_FILE_ATTRIBUTES
}

///| Logical drives + free space (Win32Failure)

///|
/// `GetDiskFreeSpaceExW` result in bytes.
pub(all) struct DiskSpace {
  free_to_caller : UInt64
  total : UInt64
  total_free : UInt64
}

///|
/// Bitmask of available drives (`GetLogicalDrives`; bit 0 = `A:`).
#cfg(platform="windows")
pub fn logical_drive_mask() -> UInt32 raise @Win32Runtime.Win32Failure {
  let m = get_logical_drives()
  if m == 0U {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  m
}

///|
#cfg(not(platform="windows"))
pub fn logical_drive_mask() -> UInt32 raise @Win32Runtime.Win32Failure {
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// Root paths of the available drives, e.g. `["C:\\", "D:\\"]` (`GetLogicalDriveStringsW`).
#cfg(platform="windows")
pub fn logical_drives() -> Array[String] raise @Win32Runtime.Win32Failure {
  let mut cap = get_logical_drive_strings_w(0U, @Win32Runtime.null_ptr())
  if cap == 0U {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  for _attempt in 0..<4 {
    let buf = Bytes::make(cap.reinterpret_as_int() * 2 + 2, 0)
    let n = get_logical_drive_strings_w(cap, @Win32Runtime.bytes_ptr(buf))
    @Win32Runtime.keep_alive(buf)
    if n == 0U {
      @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
    }
    if n > cap {
      cap = n
      continue
    }
    // Double-NUL-terminated list of NUL-terminated strings.
    let all = @Win32Runtime.from_wide_slice(buf, n.reinterpret_as_int())
    let out : Array[String] = []
    let sb = StringBuilder()
    for ch in all {
      if ch == '\u{0}' {
        let s = sb.to_string()
        if s.length() > 0 {
          out.push(s)
        }
        sb.reset()
      } else {
        sb.write_char(ch)
      }
    }
    let tail = sb.to_string()
    if tail.length() > 0 {
      out.push(tail)
    }
    return out
  }
  @Win32Runtime.raise_win32_error(234U) // ERROR_MORE_DATA
}

///|
#cfg(not(platform="windows"))
pub fn logical_drives() -> Array[String] raise @Win32Runtime.Win32Failure {
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// Free / total space of the volume containing `path` (`GetDiskFreeSpaceExW`).
#cfg(platform="windows")
pub fn disk_free(path : String) -> DiskSpace raise @Win32Runtime.Win32Failure {
  let caller = Bytes::make(8, 0)
  let total = Bytes::make(8, 0)
  let free = Bytes::make(8, 0)
  let ok = @Win32Runtime.with_wide_cstr(path, p => {
    get_disk_free_space_ex_w(
      p,
      @Win32Runtime.bytes_ptr(caller),
      @Win32Runtime.bytes_ptr(total),
      @Win32Runtime.bytes_ptr(free),
    )
  })
  @Win32Runtime.keep_alive(caller)
  @Win32Runtime.keep_alive(total)
  @Win32Runtime.keep_alive(free)
  @Win32Runtime.check_win32_bool(ok)
  {
    free_to_caller: @Win32Runtime.read_u64_le(caller, 0),
    total: @Win32Runtime.read_u64_le(total, 0),
    total_free: @Win32Runtime.read_u64_le(free, 0),
  }
}

///|
#cfg(not(platform="windows"))
pub fn disk_free(path : String) -> DiskSpace raise @Win32Runtime.Win32Failure {
  ignore(path)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// `FILE_ATTRIBUTE_DIRECTORY` (`0x10`).
pub const FILE_ATTRIBUTE_DIRECTORY : UInt32 = 0x00000010U

///|
/// `FILE_ATTRIBUTE_REPARSE_POINT` (`0x400`).
pub const FILE_ATTRIBUTE_REPARSE_POINT : UInt32 = 0x00000400U

///|
/// Entry returned by `read_dir` (`WIN32_FIND_DATAW`).
#derive(Eq, Debug)
pub(all) struct DirEntry {
  name : String
  is_dir : Bool
  attributes : UInt32
  size : UInt64
}

///|
pub extend DirEntry with Eq::{equal, not_equal}

///|
pub extend DirEntry with @debug.Debug::{to_repr}

///|
pub impl Show for DirEntry with fn output(self, logger) {
  logger.write_string(
    "DirEntry(name=\{self.name}, is_dir=\{self.is_dir}, size=\{self.size})",
  )
}

///|
pub extend DirEntry with Show::{output, to_string}

///|
fn decode_win32_find_entry(buf : Bytes) -> DirEntry {
  let off = OFF_WIN32_FIND_DATAW_cFileName
  let mut units = 0
  let max_units = LEN_WIN32_FIND_DATAW_cFileName
  while units < max_units && off + units * 2 + 1 < buf.length() {
    if buf[off + units * 2] == b'\x00' && buf[off + units * 2 + 1] == b'\x00' {
      break
    }
    units = units + 1
  }
  let name = if units == 0 {
    ""
  } else {
    @Win32Runtime.from_wide_bytes_view(buf[off:off + units * 2])
  }
  let attributes = @Win32Runtime.read_u32_le(
    buf,
    OFF_WIN32_FIND_DATAW_dwFileAttributes,
  )
  let hi = @Win32Runtime.read_u32_le(buf, OFF_WIN32_FIND_DATAW_nFileSizeHigh).to_uint64()
  let lo = @Win32Runtime.read_u32_le(buf, OFF_WIN32_FIND_DATAW_nFileSizeLow).to_uint64()
  {
    name,
    is_dir: (attributes & FILE_ATTRIBUTE_DIRECTORY) != 0U,
    attributes,
    size: (hi << 32) | lo,
  }
}

///|
/// Enumerate directory entries under `path` (`FindFirstFileW` / `FindNextFileW`),
/// always closing the search handle with `FindClose`. Skips `"."` and `".."`
/// unless `include_dots=true`.
#cfg(platform="windows")
pub fn read_dir(
  path : String,
  include_dots~ : Bool = false,
) -> Array[DirEntry] raise @Win32Runtime.Win32Failure {
  let pat = if path.has_suffix("\\") || path.has_suffix("/") {
    path + "*"
  } else {
    path + "\\*"
  }
  let buf = Bytes::make(SIZEOF_WIN32_FIND_DATAW, b'\x00')
  defer @Win32Runtime.keep_alive(buf)
  let h = @Win32Runtime.with_wide_cstr(pat, p => find_first_file_w(p, buf))
  if h == @Foundation.INVALID_HANDLE_VALUE {
    let err = @Win32Runtime.get_last_error()
    if err == 2U {
      // ERROR_FILE_NOT_FOUND (empty wildcard match)
      return []
    }
    @Win32Runtime.raise_win32_error(err)
  }
  defer (find_close(h) catch { _ => () })
  let entries : Array[DirEntry] = []
  while true {
    let e = decode_win32_find_entry(buf)
    if include_dots || (e.name != "." && e.name != "..") {
      entries.push(e)
    }
    if find_next_file_w(h, buf) == 0 {
      let err = @Win32Runtime.get_last_error()
      if err == 18U {
        // ERROR_NO_MORE_FILES
        break
      }
      @Win32Runtime.raise_win32_error(err)
    }
  }
  entries
}

///|
#cfg(not(platform="windows"))
pub fn read_dir(
  path : String,
  include_dots~ : Bool = false,
) -> Array[DirEntry] raise @Win32Runtime.Win32Failure {
  ignore(path)
  ignore(include_dots)
  let _ = decode_win32_find_entry
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
const FILETIME_UNIX_EPOCH_100NS : UInt64 = 116444736000000000UL

///|
/// File metadata returned by `file_attribute_data` (`WIN32_FILE_ATTRIBUTE_DATA`).
#derive(Eq, Debug)
pub(all) struct FileAttributeData {
  attributes : UInt32
  is_dir : Bool
  size : UInt64
  creation_time : UInt64
  last_access_time : UInt64
  last_write_time : UInt64
}

///|
pub extend FileAttributeData with Eq::{equal, not_equal}

///|
pub extend FileAttributeData with @debug.Debug::{to_repr}

///|
/// Convert `last_write_time` (Windows FILETIME 100ns ticks since 1601-01-01)
/// to Unix epoch milliseconds, clamping timestamps at or before 1970-01-01 to `0L`.
pub fn FileAttributeData::last_write_unix_ms(self : FileAttributeData) -> Int64 {
  if self.last_write_time <= FILETIME_UNIX_EPOCH_100NS {
    0L
  } else {
    let ms = (self.last_write_time - FILETIME_UNIX_EPOCH_100NS) / 10000UL
    if ms > 0x7FFFFFFFFFFFFFFFUL {
      0x7FFFFFFFFFFFFFFFL
    } else {
      ms.reinterpret_as_int64()
    }
  }
}

///|
fn decode_win32_file_attribute_data(buf : Bytes) -> FileAttributeData {
  let attributes = @Win32Runtime.read_u32_le(
    buf,
    OFF_WIN32_FILE_ATTRIBUTE_DATA_dwFileAttributes,
  )
  let creation_time = @Win32Runtime.read_u64_le(
    buf,
    OFF_WIN32_FILE_ATTRIBUTE_DATA_ftCreationTime,
  )
  let last_access_time = @Win32Runtime.read_u64_le(
    buf,
    OFF_WIN32_FILE_ATTRIBUTE_DATA_ftLastAccessTime,
  )
  let last_write_time = @Win32Runtime.read_u64_le(
    buf,
    OFF_WIN32_FILE_ATTRIBUTE_DATA_ftLastWriteTime,
  )
  let hi = @Win32Runtime.read_u32_le(
    buf,
    OFF_WIN32_FILE_ATTRIBUTE_DATA_nFileSizeHigh,
  ).to_uint64()
  let lo = @Win32Runtime.read_u32_le(
    buf,
    OFF_WIN32_FILE_ATTRIBUTE_DATA_nFileSizeLow,
  ).to_uint64()
  {
    attributes,
    is_dir: (attributes & FILE_ATTRIBUTE_DIRECTORY) != 0U,
    size: (hi << 32) | lo,
    creation_time,
    last_access_time,
    last_write_time,
  }
}

///|
/// Query file attributes, timestamps, and 64-bit size for `path`
/// (`GetFileAttributesExW` with `GetFileExInfoStandard`).
#cfg(platform="windows")
pub fn file_attribute_data(
  path : String,
) -> FileAttributeData raise @Win32Runtime.Win32Failure {
  let buf = Bytes::make(SIZEOF_WIN32_FILE_ATTRIBUTE_DATA, b'\x00')
  let ok = @Win32Runtime.with_wide_cstr(path, p => {
    get_file_attributes_ex_w(p, 0, @Win32Runtime.bytes_ptr(buf))
  })
  @Win32Runtime.keep_alive(buf)
  @Win32Runtime.check_win32_bool(ok)
  decode_win32_file_attribute_data(buf)
}

///|
#cfg(not(platform="windows"))
pub fn file_attribute_data(
  path : String,
) -> FileAttributeData raise @Win32Runtime.Win32Failure {
  ignore(path)
  let _ = decode_win32_file_attribute_data
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}
