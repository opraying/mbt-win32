///|
/// Windows runtime foundation smoke:
/// - `with_wide_cstr` / `from_wide_slice` with real `*W` APIs (`GetTempPathW`)
/// - `OwnedHandle` RAII wrapper over real `CreateEventW` / `CloseHandle`
/// - `SystemTime` & `FileTime` codecs over `GetSystemTime` / `GetSystemTimeAsFileTime`
/// - `Win32Failure` structured error handling
#cfg(platform="windows")
fn run_smoke() -> Unit raise @Win32Runtime.Win32Failure {
  // 1. UTF-16LE roundtrip with real Win32 GetTempPathW
  let buf = Bytes::make(520, b'\x00')
  let units = @Fileapi.get_temp_path_w(260U, @Win32Runtime.bytes_ptr(buf))
  @Win32Runtime.keep_alive(buf)
  let temp_dir = @Win32Runtime.from_wide_slice(buf, units.reinterpret_as_int())
  println("GetTempPathW=\{temp_dir}")

  // 2. OwnedHandle over real CreateEventW + SetEvent + WaitForSingleObject + close()
  let before = @Win32Runtime.live_handles()
  let raw_ev = @Win32Runtime.with_wide_cstr("Local\\mbt_win32_runtime_smoke", name_p => {
    @Synchapi.create_event_w(
      @Win32Runtime.null_ptr(),
      @Foundation.TRUE,
      @Foundation.FALSE,
      name_p,
    )
  })
  let ev = @Win32Runtime.OwnedHandle::from_raw_checked(raw_ev)
  println(
    "OwnedHandle raw=\{ev.raw()} live=\{@Win32Runtime.live_handles() - before}",
  )
  @Win32Runtime.check_win32_bool(@Synchapi.set_event_sys(ev.raw()))
  let w = @Synchapi.wait_for_single_object(ev.raw(), 0U)
  println(
    "WaitForSingleObject=\{w} (WAIT_OBJECT_0=\{@Foundation.WAIT_OBJECT_0})",
  )
  match ev.close() {
    Ok(_) =>
      println(
        "OwnedHandle::close ok, live=\{@Win32Runtime.live_handles() - before}",
      )
    Err(e) => abort("OwnedHandle::close failed: \{e}")
  }

  // 3. Named value structs: SystemTime & FileTime
  let st_bytes = @Sysinfoapi.system_time_bytes()
  match @Win32Runtime.SystemTime::from_bytes(st_bytes) {
    Some(st) =>
      println(
        "SystemTime=\{st.year}-\{st.month}-\{st.day} \{st.hour}:\{st.minute}:\{st.second}",
      )
    None => abort("SystemTime decode failed")
  }
  let ft_bytes = @Sysinfoapi.system_time_as_file_time_bytes()
  match @Win32Runtime.FileTime::from_bytes(ft_bytes) {
    Some(ft) => println("FileTime u64=\{ft.to_u64()}")
    None => abort("FileTime decode failed")
  }

  // 4. Non-kernel32 prebuild link: user32.lib (GetSystemMetrics)
  let cx = @Winuser.get_system_metrics(0)
  let cy = @Winuser.get_system_metrics(1)
  println("Winuser GetSystemMetrics=\{cx}x\{cy}")

  // 5. Real Windows COM roundtrip via ole32.lib (CoInitialize + CreateBindCtx + ComPtr QI/AddRef/Release)
  @Win32Runtime.check_hresult(@Objbase.co_initialize(@Win32Runtime.null_ptr()))
  let ppbc = Bytes::make(8, b'\x00')
  @Win32Runtime.check_hresult(@Objbase.create_bind_ctx(0U, ppbc))
  let raw_bc = @Win32Runtime.read_u64_le(ppbc, 0)
  let bc = match @Win32Runtime.ComPtr::from_raw(raw_bc) {
    Some(p) => p
    None => abort("CreateBindCtx returned null")
  }
  let unk = bc.query_interface(@Win32Runtime.iid_iunknown())
  let rc1 = unk.release()
  let rc2 = bc.release()
  println(
    "COM CreateBindCtx QI(IUnknown)+Release ok: raw=\{raw_bc} rc1=\{rc1} rc2=\{rc2}",
  )
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit raise @Win32Runtime.Win32Failure {
  let _ = @Foundation.TRUE
  let _ = @Fileapi.WIN32_PACKAGE
  let _ = @Synchapi.WIN32_PACKAGE
  let _ = @Sysinfoapi.WIN32_PACKAGE
  let _ = @Winuser.WIN32_PACKAGE
  let _ = @Objbase.WIN32_PACKAGE
  @Win32Runtime.check_hresult(0)
  println("runtime_smoke: run on Windows (MSVC + vcvars64)")
}

///|
fn main {
  run_smoke() catch {
    e => abort("runtime_smoke failed: \{e}")
  }
}
