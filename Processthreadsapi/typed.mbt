///|
/// - **Overlay**: c-procedural
///
/// Typed helpers over Processthreadsapi sys bindings.

///|
/// Return the pseudo-handle for the current process (`GetCurrentProcess`).
#cfg(platform="windows")
pub fn current_process() -> UInt64 {
  get_current_process()
}

///|
#cfg(not(platform="windows"))
pub fn current_process() -> UInt64 {
  0UL
}

///|
/// Return the calling process identifier (`GetCurrentProcessId`).
#cfg(platform="windows")
pub fn current_process_id() -> UInt32 {
  get_current_process_id()
}

///|
#cfg(not(platform="windows"))
pub fn current_process_id() -> UInt32 {
  0U
}

///|
/// Return the pseudo-handle for the calling thread (`GetCurrentThread`).
#cfg(platform="windows")
pub fn current_thread() -> UInt64 {
  get_current_thread()
}

///|
#cfg(not(platform="windows"))
pub fn current_thread() -> UInt64 {
  0UL
}

///|
/// Return the calling thread identifier (`GetCurrentThreadId`).
#cfg(platform="windows")
pub fn current_thread_id() -> UInt32 {
  get_current_thread_id()
}

///|
#cfg(not(platform="windows"))
pub fn current_thread_id() -> UInt32 {
  0U
}

///|
/// Return the process identifier for `process` (`GetProcessId`).
#cfg(platform="windows")
pub fn process_id(process : UInt64) -> UInt32 {
  get_process_id(process)
}

///|
#cfg(not(platform="windows"))
pub fn process_id(process : UInt64) -> UInt32 {
  ignore(process)
  0U
}

///|
/// `TLS_OUT_OF_INDEXES` (`0xFFFFFFFF`) is treated as failure.
#cfg(platform="windows")
pub fn alloc_tls() -> Result[UInt32, @Win32Runtime.Win32Error] {
  let i = tls_alloc()
  if i == 0xFFFFFFFFU {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(i)
  }
}

///|
#cfg(not(platform="windows"))
pub fn alloc_tls() -> Result[UInt32, @Win32Runtime.Win32Error] {
  Ok(0U)
}

///|
#cfg(platform="windows")
#deprecated("use `tls_free`")
pub fn free_tls(
  dw_tls_index : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(tls_free_sys(dw_tls_index))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `tls_free`")
pub fn free_tls(
  dw_tls_index : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_tls_index)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `tls_set_value`")
pub fn set_tls(
  dw_tls_index : UInt32,
  lp_tls_value : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(tls_set_value_sys(dw_tls_index, lp_tls_value))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `tls_set_value`")
pub fn set_tls(
  dw_tls_index : UInt32,
  lp_tls_value : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dw_tls_index)
  ignore(lp_tls_value)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_exit_code_process`")
pub fn exit_code(
  h_process : UInt64,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  let buf = Bytes::make(4, 0)
  match
    @Win32Runtime.result_from_bool(get_exit_code_process_sys(h_process, buf)) {
    Ok(_) => Ok(@Win32Runtime.read_u32_le(buf, 0))
    Err(e) => Err(e)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_exit_code_process`")
pub fn exit_code(
  h_process : UInt64,
) -> Result[UInt32, @Win32Runtime.Win32Error] {
  ignore(h_process)
  Ok(0U)
}

///|
#cfg(platform="windows")
#deprecated("use `terminate_process`")
pub fn terminate(
  h_process : UInt64,
  u_exit_code : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(terminate_process_sys(h_process, u_exit_code))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `terminate_process`")
pub fn terminate(
  h_process : UInt64,
  u_exit_code : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  ignore(u_exit_code)
  Ok(())
}

///| Child process + stdout capture (Win32Failure)

///|
#cfg(platform="windows")
const ERROR_BROKEN_PIPE_PT : UInt32 = 109U

///|
#cfg(platform="windows")
const INFINITE_PT : UInt32 = 0xFFFFFFFFU

///|
/// Run `cmdline` (a full `CreateProcessW` command line, e.g. `"cmd.exe /c echo hi"`),
/// capture its stdout through an anonymous pipe, wait for it to exit, and return
/// `(exit_code, stdout_bytes)`. stdin/stderr are inherited from the parent.
/// Every handle (pipe ends, process, thread) is closed before returning, also on failure.
#cfg(platform="windows")
pub fn run_command_capture(
  cmdline : String,
) -> (Int32, Bytes) raise @Win32Runtime.Win32Failure {
  // 1. Inheritable anonymous pipe.
  let sa = FixedArray::make(SIZEOF_SECURITY_ATTRIBUTES, b'\x00')
  @Win32Runtime.write_u32_le(
    sa,
    OFF_SECURITY_ATTRIBUTES_nLength,
    SIZEOF_SECURITY_ATTRIBUTES.reinterpret_as_uint(),
  )
  @Win32Runtime.write_u32_le(sa, OFF_SECURITY_ATTRIBUTES_bInheritHandle, 1U)
  let sa_b = Bytes::from_array(sa)
  let rd8 = Bytes::make(8, 0)
  let wr8 = Bytes::make(8, 0)
  let ok = @Namedpipeapi.create_pipe_sys(
    rd8,
    wr8,
    @Win32Runtime.bytes_ptr(sa_b),
    0U,
  )
  @Win32Runtime.keep_alive(sa_b)
  @Win32Runtime.check_win32_bool(ok)
  let read_h = @Win32Runtime.OwnedHandle::from_raw_checked(
    @Win32Runtime.read_u64_le(rd8, 0),
  )
  defer {
    let _ = read_h.close()
  }
  let write_h = @Win32Runtime.OwnedHandle::from_raw_checked(
    @Win32Runtime.read_u64_le(wr8, 0),
  )
  defer {
    let _ = write_h.close()
  }
  // 2. Parent's read end must not leak into the child.
  @Win32Runtime.check_win32_bool(
    @Handleapi.set_handle_information(
      read_h.raw(),
      @Handleapi.HANDLE_FLAG_INHERIT,
      0,
    ),
  )
  // 3. STARTUPINFOW with redirected stdout.
  let si = FixedArray::make(SIZEOF_STARTUPINFOW, b'\x00')
  @Win32Runtime.write_u32_le(
    si,
    OFF_STARTUPINFOW_cb,
    SIZEOF_STARTUPINFOW.reinterpret_as_uint(),
  )
  @Win32Runtime.write_u32_le(si, OFF_STARTUPINFOW_dwFlags, STARTF_USESTDHANDLES)
  @Win32Runtime.write_u64_le(
    si,
    OFF_STARTUPINFOW_hStdInput,
    @Processenv.get_std_handle_sys(0xFFFFFFF6U), // STD_INPUT_HANDLE ((DWORD)-10)
  )
  @Win32Runtime.write_u64_le(si, OFF_STARTUPINFOW_hStdOutput, write_h.raw())
  @Win32Runtime.write_u64_le(
    si,
    OFF_STARTUPINFOW_hStdError,
    @Processenv.get_std_handle_sys(0xFFFFFFF4U), // STD_ERROR_HANDLE ((DWORD)-12)
  )
  let si_b = Bytes::from_array(si)
  let pi = Bytes::make(SIZEOF_PROCESS_INFORMATION, 0)
  // lpCommandLine must be writable: a fresh UTF-16 buffer, pinned across the call.
  let cmd = @Win32Runtime.to_wide_cstr(cmdline)
  let created = create_process_w(
    @Win32Runtime.null_ptr(),
    @Win32Runtime.bytes_ptr(cmd),
    @Win32Runtime.null_ptr(),
    @Win32Runtime.null_ptr(),
    1,
    CREATE_NO_WINDOW,
    @Win32Runtime.null_ptr(),
    @Win32Runtime.null_ptr(),
    si_b,
    pi,
  )
  @Win32Runtime.keep_alive(cmd)
  @Win32Runtime.check_win32_bool(created)
  let proc_h = @Win32Runtime.OwnedHandle::from_raw_checked(
    @Win32Runtime.read_u64_le(pi, OFF_PROCESS_INFORMATION_hProcess),
  )
  defer {
    let _ = proc_h.close()
  }
  let thread_h = @Win32Runtime.OwnedHandle::from_raw_checked(
    @Win32Runtime.read_u64_le(pi, OFF_PROCESS_INFORMATION_hThread),
  )
  let _ = thread_h.close()
  // 4. Close our copy of the write end so ReadFile sees EOF when the child exits.
  match write_h.close() {
    Ok(_) => ()
    Err(e) => {
      @Win32Runtime.set_last_error(e)
      @Win32Runtime.check_win32_bool(0)
    }
  }
  // 5. Drain stdout.
  let out : Array[Byte] = []
  let chunk = Bytes::make(4096, 0)
  let n_read = Bytes::make(4, 0)
  while true {
    let r = @Fileapi.read_file(
      read_h.raw(),
      @Win32Runtime.bytes_ptr(chunk),
      4096U,
      @Win32Runtime.bytes_ptr(n_read),
      @Win32Runtime.null_ptr(),
    )
    @Win32Runtime.keep_alive(chunk)
    @Win32Runtime.keep_alive(n_read)
    if r == 0 {
      let err = @Win32Runtime.get_last_error()
      if err == ERROR_BROKEN_PIPE_PT {
        break
      }
      @Win32Runtime.set_last_error(err)
      @Win32Runtime.check_win32_bool(0)
    }
    let n = @Win32Runtime.read_u32_le(n_read, 0).reinterpret_as_int()
    if n == 0 {
      break
    }
    for i in 0..<n {
      out.push(chunk[i])
    }
  }
  // 6. Wait + exit code.
  let w = @Synchapi.wait_for_single_object(proc_h.raw(), INFINITE_PT)
  if w == 0xFFFFFFFFU { // WAIT_FAILED
    @Win32Runtime.check_win32_bool(0)
  }
  let code = Bytes::make(4, 0)
  @Win32Runtime.check_win32_bool(get_exit_code_process_sys(proc_h.raw(), code))
  let captured = FixedArray::make(out.length(), b'\x00')
  for i in 0..<out.length() {
    captured[i] = out[i]
  }
  (
    @Win32Runtime.read_u32_le(code, 0).reinterpret_as_int(),
    Bytes::from_array(captured),
  )
}

///|
#cfg(not(platform="windows"))
pub fn run_command_capture(
  cmdline : String,
) -> (Int32, Bytes) raise @Win32Runtime.Win32Failure {
  ignore(cmdline)
  let _ = STARTF_USESTDHANDLES
  let _ = CREATE_NO_WINDOW
  let _ = @Handleapi.HANDLE_FLAG_INHERIT
  let _ = @Namedpipeapi.WIN32_PACKAGE
  let _ = @Synchapi.WIN32_PACKAGE
  let _ = @Processenv.WIN32_PACKAGE
  let _ = @Fileapi.WIN32_PACKAGE
  @Win32Runtime.set_last_error(50U) // ERROR_NOT_SUPPORTED
  @Win32Runtime.check_win32_bool(0)
  (0, Bytes::make(0, 0))
}

///| System CPU times (Win32Failure)

///|
/// `GetSystemTimes` result, each in 100 ns units summed over all processors.
pub(all) struct SystemTimes {
  idle : UInt64
  kernel : UInt64 // includes idle time
  user : UInt64
}

///|
#cfg(platform="windows")
pub fn system_times() -> SystemTimes raise @Win32Runtime.Win32Failure {
  let idle = Bytes::make(8, 0)
  let kernel = Bytes::make(8, 0)
  let user = Bytes::make(8, 0)
  let ok = get_system_times(
    @Win32Runtime.bytes_ptr(idle),
    @Win32Runtime.bytes_ptr(kernel),
    @Win32Runtime.bytes_ptr(user),
  )
  @Win32Runtime.keep_alive(idle)
  @Win32Runtime.keep_alive(kernel)
  @Win32Runtime.keep_alive(user)
  @Win32Runtime.check_win32_bool(ok)
  {
    idle: @Win32Runtime.read_u64_le(idle, 0),
    kernel: @Win32Runtime.read_u64_le(kernel, 0),
    user: @Win32Runtime.read_u64_le(user, 0),
  }
}

///|
#cfg(not(platform="windows"))
pub fn system_times() -> SystemTimes raise @Win32Runtime.Win32Failure {
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// Open an existing process (`OpenProcess`) as an RAII `OwnedHandle`.
/// Default access is `PROCESS_SYNCHRONIZE | PROCESS_QUERY_LIMITED_INFORMATION` (`0x00101000`).
#cfg(platform="windows")
pub fn open_process_owned(
  pid : UInt32,
  desired_access~ : UInt32 = 0x00101000U,
  inherit_handle~ : Bool = false,
) -> @Win32Runtime.OwnedHandle raise @Win32Runtime.Win32Failure {
  let raw = open_process(
    desired_access,
    if inherit_handle {
      1
    } else {
      0
    },
    pid,
  )
  @Win32Runtime.OwnedHandle::from_raw_checked(raw)
}

///|
#cfg(not(platform="windows"))
pub fn open_process_owned(
  pid : UInt32,
  desired_access~ : UInt32 = 0x00101000U,
  inherit_handle~ : Bool = false,
) -> @Win32Runtime.OwnedHandle raise @Win32Runtime.Win32Failure {
  ignore(pid)
  ignore(desired_access)
  ignore(inherit_handle)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// Open the access token associated with `process` (`OpenProcessToken`) as an
/// RAII `OwnedHandle`. Default access is `TOKEN_QUERY` (`0x0008`).
#cfg(platform="windows")
pub fn open_process_token_owned(
  process : @Win32Runtime.OwnedHandle,
  desired_access~ : UInt32 = 0x0008U,
) -> @Win32Runtime.OwnedHandle raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, 0)
  defer @Win32Runtime.keep_alive(out)
  @Win32Runtime.check_win32_bool(
    open_process_token(process.raw(), desired_access, out),
  )
  @Win32Runtime.OwnedHandle::from_raw_checked(@Win32Runtime.read_u64_le(out, 0))
}

///|
#cfg(not(platform="windows"))
pub fn open_process_token_owned(
  process : @Win32Runtime.OwnedHandle,
  desired_access~ : UInt32 = 0x0008U,
) -> @Win32Runtime.OwnedHandle raise @Win32Runtime.Win32Failure {
  ignore(process)
  ignore(desired_access)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// Query the priority class of `process` (`GetPriorityClass`), raising on failure.
#cfg(platform="windows")
pub fn process_priority_class(
  process : @Win32Runtime.OwnedHandle,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_handle(process)
  let cls = get_priority_class(process.raw())
  if cls == 0U {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  cls
}

///|
#cfg(not(platform="windows"))
pub fn process_priority_class(
  process : @Win32Runtime.OwnedHandle,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  ignore(process)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// Set the priority class of `process` (`SetPriorityClass`), raising on failure.
#cfg(platform="windows")
pub fn set_process_priority_class(
  process : @Win32Runtime.OwnedHandle,
  priority_class : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  defer @Win32Runtime.keep_alive_handle(process)
  @Win32Runtime.check_win32_bool(
    set_priority_class(process.raw(), priority_class),
  )
}

///|
#cfg(not(platform="windows"))
pub fn set_process_priority_class(
  process : @Win32Runtime.OwnedHandle,
  priority_class : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(process)
  ignore(priority_class)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}
