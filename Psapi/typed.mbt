///|
/// Typed helpers over Psapi sys bindings (`K32*` KERNEL32 exports).
#cfg(platform="windows")
pub fn empty_working_set(
  h_process : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(k32_empty_working_set(h_process))
}

///|
#cfg(not(platform="windows"))
pub fn empty_working_set(
  h_process : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `k32_enum_processes`")
pub fn enum_processes(
  lpid_process : Bytes,
  lpcb_needed : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  let cb = lpid_process.length().reinterpret_as_uint()
  @Win32Runtime.result_from_bool(
    k32_enum_processes_sys(lpid_process, cb, lpcb_needed),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `k32_enum_processes`")
pub fn enum_processes(
  lpid_process : Bytes,
  lpcb_needed : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lpid_process)
  ignore(lpcb_needed)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `k32_enum_process_modules`")
pub fn enum_process_modules(
  h_process : UInt64,
  lph_module : Bytes,
  lpcb_needed : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  let cb = lph_module.length().reinterpret_as_uint()
  @Win32Runtime.result_from_bool(
    k32_enum_process_modules_sys(h_process, lph_module, cb, lpcb_needed),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `k32_enum_process_modules`")
pub fn enum_process_modules(
  h_process : UInt64,
  lph_module : Bytes,
  lpcb_needed : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  ignore(lph_module)
  ignore(lpcb_needed)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn process_memory_info(
  process : UInt64,
) -> Result[Bytes, @Win32Runtime.Win32Error] {
  let buf = Bytes::make(SIZEOF_PROCESS_MEMORY_COUNTERS, 0)
  match
    @Win32Runtime.result_from_bool(
      k32_get_process_memory_info(
        process,
        buf,
        SIZEOF_PROCESS_MEMORY_COUNTERS.reinterpret_as_uint(),
      ),
    ) {
    Ok(_) => Ok(buf)
    Err(e) => Err(e)
  }
}

///|
#cfg(not(platform="windows"))
pub fn process_memory_info(
  process : UInt64,
) -> Result[Bytes, @Win32Runtime.Win32Error] {
  ignore(process)
  Ok(Bytes::make(SIZEOF_PROCESS_MEMORY_COUNTERS, 0))
}

///|
#cfg(platform="windows")
pub fn module_information(
  h_process : UInt64,
  h_module : UInt64,
) -> Result[Bytes, @Win32Runtime.Win32Error] {
  let buf = Bytes::make(SIZEOF_MODULEINFO, 0)
  match
    @Win32Runtime.result_from_bool(
      k32_get_module_information(
        h_process,
        h_module,
        buf,
        SIZEOF_MODULEINFO.reinterpret_as_uint(),
      ),
    ) {
    Ok(_) => Ok(buf)
    Err(e) => Err(e)
  }
}

///|
#cfg(not(platform="windows"))
pub fn module_information(
  h_process : UInt64,
  h_module : UInt64,
) -> Result[Bytes, @Win32Runtime.Win32Error] {
  ignore(h_process)
  ignore(h_module)
  Ok(Bytes::make(SIZEOF_MODULEINFO, 0))
}

///|
#cfg(platform="windows")
pub fn initialize_ws_watch(
  h_process : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(k32_initialize_process_for_ws_watch(h_process))
}

///|
#cfg(not(platform="windows"))
pub fn initialize_ws_watch(
  h_process : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  Ok(())
}

///| Per-process queries by pid (Win32Failure)

///|
/// `PROCESS_MEMORY_COUNTERS` subset (bytes).
pub(all) struct ProcessMemory {
  page_fault_count : UInt32
  working_set : UInt64
  peak_working_set : UInt64
  pagefile_usage : UInt64
  peak_pagefile_usage : UInt64
}

///|
#cfg(platform="windows")
const PROCESS_QUERY_LIMITED_INFORMATION_PS : UInt32 = 0x1000U

///|
/// 4-byte little-endian `DWORD` in/out buffer.
#cfg(platform="windows")
fn u32_buf_ps(v : UInt32) -> Bytes {
  let a = FixedArray::make(4, b'\x00')
  @Win32Runtime.write_u32_le(a, 0, v)
  Bytes::from_array(a)
}

///|
/// `OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid)` as an owned handle.
#cfg(platform="windows")
fn open_query_limited(
  pid : UInt32,
) -> @Win32Runtime.OwnedHandle raise @Win32Runtime.Win32Failure {
  @Win32Runtime.OwnedHandle::from_raw_checked(
    @Processthreadsapi.open_process(
      PROCESS_QUERY_LIMITED_INFORMATION_PS,
      0,
      pid,
    ),
  )
}

///|
/// Full Win32 path of the executable of process `pid`
/// (`OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION)` + `QueryFullProcessImageNameW`).
#cfg(platform="windows")
pub fn process_image_path(
  pid : UInt32,
) -> String raise @Win32Runtime.Win32Failure {
  let h = open_query_limited(pid)
  defer {
    let _ = h.close()
  }
  let mut cap = 260U
  for _attempt in 0..<6 {
    let size = u32_buf_ps(cap)
    let buf = Bytes::make(cap.reinterpret_as_int() * 2, 0)
    let ok = @Winbase.query_full_process_image_name_w(
      h.raw(),
      0U,
      @Win32Runtime.bytes_ptr(buf),
      size,
    )
    @Win32Runtime.keep_alive(buf)
    if ok != 0 {
      let n = @Win32Runtime.read_u32_le(size, 0).reinterpret_as_int()
      return @Win32Runtime.from_wide_slice(buf, n)
    }
    let err = @Win32Runtime.get_last_error()
    if err != 122U { // ERROR_INSUFFICIENT_BUFFER
      @Win32Runtime.raise_win32_error(err)
    }
    cap = cap * 4U
  }
  @Win32Runtime.raise_win32_error(122U)
}

///|
#cfg(not(platform="windows"))
pub fn process_image_path(
  pid : UInt32,
) -> String raise @Win32Runtime.Win32Failure {
  ignore(pid)
  let _ = @Processthreadsapi.WIN32_PACKAGE
  let _ = @Winbase.WIN32_PACKAGE
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// Memory counters of process `pid` (`K32GetProcessMemoryInfo`).
#cfg(platform="windows")
pub fn process_memory(
  pid : UInt32,
) -> ProcessMemory raise @Win32Runtime.Win32Failure {
  let h = open_query_limited(pid)
  defer {
    let _ = h.close()
  }
  let buf = Bytes::make(SIZEOF_PROCESS_MEMORY_COUNTERS, 0)
  @Win32Runtime.check_win32_bool(
    k32_get_process_memory_info(
      h.raw(),
      buf,
      SIZEOF_PROCESS_MEMORY_COUNTERS.reinterpret_as_uint(),
    ),
  )
  {
    page_fault_count: @Win32Runtime.read_u32_le(
      buf,
      OFF_PROCESS_MEMORY_COUNTERS_PageFaultCount,
    ),
    working_set: @Win32Runtime.read_u64_le(
      buf,
      OFF_PROCESS_MEMORY_COUNTERS_WorkingSetSize,
    ),
    peak_working_set: @Win32Runtime.read_u64_le(
      buf,
      OFF_PROCESS_MEMORY_COUNTERS_PeakWorkingSetSize,
    ),
    pagefile_usage: @Win32Runtime.read_u64_le(
      buf,
      OFF_PROCESS_MEMORY_COUNTERS_PagefileUsage,
    ),
    peak_pagefile_usage: @Win32Runtime.read_u64_le(
      buf,
      OFF_PROCESS_MEMORY_COUNTERS_PeakPagefileUsage,
    ),
  }
}

///|
#cfg(not(platform="windows"))
pub fn process_memory(
  pid : UInt32,
) -> ProcessMemory raise @Win32Runtime.Win32Failure {
  ignore(pid)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}
