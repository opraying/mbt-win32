///|
/// Typed helpers over Winsvc sys bindings.
#cfg(platform="windows")
#deprecated("use `close_service_handle`")
pub fn try_close_service_handle(
  h_sc_object : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(close_service_handle_sys(h_sc_object))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `close_service_handle`")
pub fn try_close_service_handle(
  h_sc_object : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_sc_object)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `control_service`")
pub fn try_control_service(
  h_service : UInt64,
  dw_control : UInt32,
  lp_service_status : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    control_service_sys(h_service, dw_control, lp_service_status),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `control_service`")
pub fn try_control_service(
  h_service : UInt64,
  dw_control : UInt32,
  lp_service_status : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_service)
  ignore(dw_control)
  ignore(lp_service_status)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `delete_service`")
pub fn try_delete_service(
  h_service : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(delete_service_sys(h_service))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `delete_service`")
pub fn try_delete_service(
  h_service : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_service)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_service_display_name`")
pub fn try_get_service_display_name_w(
  h_sc_manager : UInt64,
  lp_service_name : Bytes,
  lp_display_name : Bytes,
  lpcch_buffer : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_display_name)
  defer @Win32Runtime.keep_alive(lp_service_name)
  @Win32Runtime.result_from_bool(
    get_service_display_name_w(
      h_sc_manager,
      @Win32Runtime.wide_cstr_ptr(lp_service_name),
      @Win32Runtime.bytes_ptr(lp_display_name),
      lpcch_buffer,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_service_display_name`")
pub fn try_get_service_display_name_w(
  h_sc_manager : UInt64,
  lp_service_name : Bytes,
  lp_display_name : Bytes,
  lpcch_buffer : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_sc_manager)
  ignore(lp_service_name)
  ignore(lp_display_name)
  ignore(lpcch_buffer)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_service_key_name`")
pub fn try_get_service_key_name_w(
  h_sc_manager : UInt64,
  lp_display_name : Bytes,
  lp_service_name : Bytes,
  lpcch_buffer : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_service_name)
  defer @Win32Runtime.keep_alive(lp_display_name)
  @Win32Runtime.result_from_bool(
    get_service_key_name_w(
      h_sc_manager,
      @Win32Runtime.wide_cstr_ptr(lp_display_name),
      @Win32Runtime.bytes_ptr(lp_service_name),
      lpcch_buffer,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_service_key_name`")
pub fn try_get_service_key_name_w(
  h_sc_manager : UInt64,
  lp_display_name : Bytes,
  lp_service_name : Bytes,
  lpcch_buffer : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_sc_manager)
  ignore(lp_display_name)
  ignore(lp_service_name)
  ignore(lpcch_buffer)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `open_sc_manager`")
pub fn try_open_sc_manager_w(
  lp_machine_name : Bytes,
  lp_database_name : Bytes,
  dw_desired_access : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_machine_name)
  defer @Win32Runtime.keep_alive(lp_database_name)
  @Win32Runtime.result_from_handle(
    open_sc_manager_w(
      @Win32Runtime.wide_cstr_ptr(lp_machine_name),
      @Win32Runtime.wide_cstr_ptr(lp_database_name),
      dw_desired_access,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `open_sc_manager`")
pub fn try_open_sc_manager_w(
  lp_machine_name : Bytes,
  lp_database_name : Bytes,
  dw_desired_access : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lp_machine_name)
  ignore(lp_database_name)
  ignore(dw_desired_access)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `open_service`")
pub fn try_open_service_w(
  h_sc_manager : UInt64,
  lp_service_name : Bytes,
  dw_desired_access : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_service_name)
  @Win32Runtime.result_from_handle(
    open_service_w(
      h_sc_manager,
      @Win32Runtime.wide_cstr_ptr(lp_service_name),
      dw_desired_access,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `open_service`")
pub fn try_open_service_w(
  h_sc_manager : UInt64,
  lp_service_name : Bytes,
  dw_desired_access : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(h_sc_manager)
  ignore(lp_service_name)
  ignore(dw_desired_access)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `query_service_status`")
pub fn try_query_service_status(
  h_service : UInt64,
  lp_service_status : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    query_service_status_sys(h_service, lp_service_status),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `query_service_status`")
pub fn try_query_service_status(
  h_service : UInt64,
  lp_service_status : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_service)
  ignore(lp_service_status)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_service_status`")
pub fn try_set_service_status(
  h_service_status : UInt64,
  lp_service_status : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    set_service_status_sys(h_service_status, lp_service_status),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_service_status`")
pub fn try_set_service_status(
  h_service_status : UInt64,
  lp_service_status : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_service_status)
  ignore(lp_service_status)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `start_service_ctrl_dispatcher`")
pub fn try_start_service_ctrl_dispatcher_w(
  lp_service_start_table : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    start_service_ctrl_dispatcher_w(lp_service_start_table),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `start_service_ctrl_dispatcher`")
pub fn try_start_service_ctrl_dispatcher_w(
  lp_service_start_table : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lp_service_start_table)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `start_service`")
pub fn try_start_service_w(
  h_service : UInt64,
  dw_num_service_args : UInt32,
  lp_service_arg_vectors : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    start_service_w(h_service, dw_num_service_args, lp_service_arg_vectors),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `start_service`")
pub fn try_start_service_w(
  h_service : UInt64,
  dw_num_service_args : UInt32,
  lp_service_arg_vectors : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_service)
  ignore(dw_num_service_args)
  ignore(lp_service_arg_vectors)
  Ok(())
}
// ---------------------------------------------------------------------------
// Read-only Service Control Manager queries (wave 11). Never starts, stops or
// modifies services.

///|
/// `ERROR_MORE_DATA` (234).
const SVC_ERROR_MORE_DATA : UInt32 = 234U

///|
/// `ERROR_INSUFFICIENT_BUFFER` (122).
const SVC_ERROR_INSUFFICIENT_BUFFER : UInt32 = 122U

///|
/// `sizeof(ENUM_SERVICE_STATUS_PROCESSW)` on x64 (2 pointers + 9 DWORDs, padded).
const ENUM_SERVICE_STATUS_PROCESSW_SIZE : Int32 = 56

///|
/// `sizeof(SERVICE_STATUS_PROCESS)` (9 DWORDs).
const SERVICE_STATUS_PROCESS_SIZE : Int32 = 36

///|
let live_sc_handles_ref : Ref[Int64] = Ref(0L)

///|
/// Number of SCM / service handles opened by the Typed API and not yet closed
/// (leak assertions in smokes).
pub fn live_sc_handles() -> Int64 {
  live_sc_handles_ref.val
}

///|
/// One entry of `list_services` (`ENUM_SERVICE_STATUS_PROCESSW`).
pub(all) struct ServiceInfo {
  name : String
  display_name : String
  /// `SERVICE_STOPPED` .. `SERVICE_PAUSED` (`SERVICE_STATUS_CURRENT_STATE`).
  state : UInt32
  /// 0 when the service is not running.
  pid : UInt32
  /// `SERVICE_WIN32_OWN_PROCESS` / `SERVICE_WIN32_SHARE_PROCESS` / driver bits.
  service_type : UInt32
}

///|
/// Result of `query_service`: `QueryServiceStatusEx` + `QueryServiceConfigW`.
pub(all) struct ServiceStatus {
  name : String
  display_name : String
  state : UInt32
  pid : UInt32
  service_type : UInt32
  /// `SERVICE_AUTO_START` / `SERVICE_DEMAND_START` / `SERVICE_DISABLED` / ...
  start_type : UInt32
  binary_path : String
  /// Account the service runs as (`LocalSystem`, `NT AUTHORITY\\LocalService`, ...).
  start_name : String
}

///|
/// Human-readable name of a `SERVICE_STATUS_CURRENT_STATE` value.
pub fn service_state_name(state : UInt32) -> String {
  match state {
    1U => "STOPPED"
    2U => "START_PENDING"
    3U => "STOP_PENDING"
    4U => "RUNNING"
    5U => "CONTINUE_PENDING"
    6U => "PAUSE_PENDING"
    7U => "PAUSED"
    _ => "UNKNOWN(\{state})"
  }
}

///|
/// Human-readable name of a `SERVICE_START_TYPE` value.
pub fn service_start_type_name(start_type : UInt32) -> String {
  match start_type {
    0U => "BOOT"
    1U => "SYSTEM"
    2U => "AUTO"
    3U => "DEMAND"
    4U => "DISABLED"
    _ => "UNKNOWN(\{start_type})"
  }
}

///|
/// Owned `SC_HANDLE` to the local Service Control Manager. `close()` calls
/// `CloseServiceHandle` once; later calls are no-ops. Not finalized: use `defer`.
struct ServiceManager {
  mut handle : UInt64
}

///|
pub fn ServiceManager::raw(self : ServiceManager) -> UInt64 {
  self.handle
}

///|
pub fn ServiceManager::is_open(self : ServiceManager) -> Bool {
  self.handle != 0UL
}

///|
#cfg(not(platform="windows"))
fn[T] svc_unsupported() -> T raise @Win32Runtime.Win32Failure {
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// `OpenSCManagerW(NULL, NULL, SC_MANAGER_CONNECT | SC_MANAGER_ENUMERATE_SERVICE)`.
#cfg(platform="windows")
pub fn ServiceManager::open() -> ServiceManager raise @Win32Runtime.Win32Failure {
  let h = open_sc_manager_w(
    @Win32Runtime.null_ptr(),
    @Win32Runtime.null_ptr(),
    SC_MANAGER_CONNECT | SC_MANAGER_ENUMERATE_SERVICE,
  )
  let h = @Win32Runtime.check_win32_handle(h)
  live_sc_handles_ref.val += 1L
  { handle: h, }
}

///|
#cfg(not(platform="windows"))
pub fn ServiceManager::open() -> ServiceManager raise @Win32Runtime.Win32Failure {
  let _ = SC_MANAGER_CONNECT | SC_MANAGER_ENUMERATE_SERVICE
  let _unused : ServiceManager = { handle: 0UL, }
  svc_unsupported()
}

///|
/// Idempotent `CloseServiceHandle`.
#cfg(platform="windows")
pub fn ServiceManager::close(
  self : ServiceManager,
) -> Unit raise @Win32Runtime.Win32Failure {
  let h = self.handle
  if h == 0UL {
    return
  }
  self.handle = 0UL
  live_sc_handles_ref.val -= 1L
  @Win32Runtime.check_win32_bool(close_service_handle_sys(h))
}

///|
#cfg(not(platform="windows"))
pub fn ServiceManager::close(
  self : ServiceManager,
) -> Unit raise @Win32Runtime.Win32Failure {
  if self.handle != 0UL {
    self.handle = 0UL
    svc_unsupported()
  }
}

///|
#cfg(platform="windows")
fn ServiceManager::check_open(
  self : ServiceManager,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  if self.handle == 0UL {
    @Win32Runtime.raise_win32_error(6U) // ERROR_INVALID_HANDLE
  }
  self.handle
}

///|
/// All Win32 services (`SERVICE_WIN32`, any state) via
/// `EnumServicesStatusExW(SC_ENUM_PROCESS_INFO)`, growing the buffer and
/// following the resume handle until the list is complete.
#cfg(platform="windows")
pub fn ServiceManager::list_services(
  self : ServiceManager,
) -> Array[ServiceInfo] raise @Win32Runtime.Win32Failure {
  let scm = self.check_open()
  let out : Array[ServiceInfo] = []
  let needed = Bytes::make(4, 0)
  let returned = Bytes::make(4, 0)
  let resume_buf = Bytes::make(4, 0)
  defer @Win32Runtime.keep_alive(resume_buf)
  let mut size = 16 * 1024
  for _attempt in 0..<64 {
    let buf = Bytes::make(size, 0)
    defer @Win32Runtime.keep_alive(buf)
    let ok = enum_services_status_ex_w(
      scm,
      SC_ENUM_PROCESS_INFO,
      SERVICE_WIN32,
      SERVICE_STATE_ALL,
      @Win32Runtime.bytes_ptr(buf),
      size.reinterpret_as_uint(),
      needed,
      returned,
      @Win32Runtime.bytes_ptr(resume_buf),
      @Win32Runtime.null_ptr(),
    )
    let err = if ok == 0 { @Win32Runtime.get_last_error() } else { 0U }
    let n = @Win32Runtime.read_u32_le(returned, 0).reinterpret_as_int()
    for i in 0..<n {
      let off = i * ENUM_SERVICE_STATUS_PROCESSW_SIZE
      let name_ptr = @Win32Runtime.read_u64_le(buf, off)
      let disp_ptr = @Win32Runtime.read_u64_le(buf, off + 8)
      // Name pointers point into `buf` (kept alive above).
      out.push({
        name: @Win32Runtime.ptr_read_wide_cstr(name_ptr),
        display_name: @Win32Runtime.ptr_read_wide_cstr(disp_ptr),
        service_type: @Win32Runtime.read_u32_le(buf, off + 16),
        state: @Win32Runtime.read_u32_le(buf, off + 20),
        pid: @Win32Runtime.read_u32_le(buf, off + 16 + 28),
      })
    }
    if ok != 0 {
      return out
    }
    if err != SVC_ERROR_MORE_DATA {
      @Win32Runtime.raise_win32_error(err)
    }
    let want = @Win32Runtime.read_u32_le(needed, 0).reinterpret_as_int()
    if want > size {
      size = want
    }
  }
  @Win32Runtime.raise_win32_error(SVC_ERROR_MORE_DATA)
}

///|
#cfg(not(platform="windows"))
pub fn ServiceManager::list_services(
  self : ServiceManager,
) -> Array[ServiceInfo] raise @Win32Runtime.Win32Failure {
  ignore(self)
  let _ = (SC_ENUM_PROCESS_INFO, SERVICE_WIN32, SERVICE_STATE_ALL)
  let _ = (ENUM_SERVICE_STATUS_PROCESSW_SIZE, SVC_ERROR_MORE_DATA)
  svc_unsupported()
}

///|
/// Status + configuration of one service (by key name, e.g. `"EventLog"`):
/// `OpenServiceW(SERVICE_QUERY_STATUS | SERVICE_QUERY_CONFIG)` +
/// `QueryServiceStatusEx(SC_STATUS_PROCESS_INFO)` + `QueryServiceConfigW`.
/// Raises `ERROR_SERVICE_DOES_NOT_EXIST` (1060) / `ERROR_ACCESS_DENIED` (5).
#cfg(platform="windows")
pub fn ServiceManager::query_service(
  self : ServiceManager,
  name : String,
) -> ServiceStatus raise @Win32Runtime.Win32Failure {
  let scm = self.check_open()
  let svc = @Win32Runtime.with_wide_cstr(name, p => {
    open_service_w(scm, p, SERVICE_QUERY_STATUS | SERVICE_QUERY_CONFIG)
  })
  let svc = @Win32Runtime.check_win32_handle(svc)
  live_sc_handles_ref.val += 1L
  defer {
    live_sc_handles_ref.val -= 1L
    ignore(close_service_handle_sys(svc))
  }
  // Status
  let st = Bytes::make(SERVICE_STATUS_PROCESS_SIZE, 0)
  let needed = Bytes::make(4, 0)
  defer @Win32Runtime.keep_alive(st)
  @Win32Runtime.check_win32_bool(
    query_service_status_ex(
      svc,
      SC_STATUS_PROCESS_INFO,
      @Win32Runtime.bytes_ptr(st),
      SERVICE_STATUS_PROCESS_SIZE.reinterpret_as_uint(),
      needed,
    ),
  )
  // Config: size query, then fill.
  let mut size = 0
  let probe = query_service_config_w(svc, @Win32Runtime.null_ptr(), 0U, needed)
  if probe == 0 {
    let err = @Win32Runtime.get_last_error()
    if err != SVC_ERROR_INSUFFICIENT_BUFFER {
      @Win32Runtime.raise_win32_error(err)
    }
    size = @Win32Runtime.read_u32_le(needed, 0).reinterpret_as_int()
  }
  if size < SIZEOF_QUERY_SERVICE_CONFIGW {
    size = SIZEOF_QUERY_SERVICE_CONFIGW
  }
  let cfg = Bytes::make(size, 0)
  defer @Win32Runtime.keep_alive(cfg)
  @Win32Runtime.check_win32_bool(
    query_service_config_w(
      svc,
      @Win32Runtime.bytes_ptr(cfg),
      size.reinterpret_as_uint(),
      needed,
    ),
  )
  let str_at = (off : Int32) => {
    @Win32Runtime.ptr_read_wide_cstr(@Win32Runtime.read_u64_le(cfg, off))
  }
  {
    name,
    display_name: str_at(OFF_QUERY_SERVICE_CONFIGW_lpDisplayName),
    service_type: @Win32Runtime.read_u32_le(st, 0),
    state: @Win32Runtime.read_u32_le(st, 4),
    pid: @Win32Runtime.read_u32_le(st, 28),
    start_type: @Win32Runtime.read_u32_le(
      cfg,
      OFF_QUERY_SERVICE_CONFIGW_dwStartType,
    ),
    binary_path: str_at(OFF_QUERY_SERVICE_CONFIGW_lpBinaryPathName),
    start_name: str_at(OFF_QUERY_SERVICE_CONFIGW_lpServiceStartName),
  }
}

///|
#cfg(not(platform="windows"))
pub fn ServiceManager::query_service(
  self : ServiceManager,
  name : String,
) -> ServiceStatus raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(name)
  let _ = (SERVICE_QUERY_STATUS | SERVICE_QUERY_CONFIG, SC_STATUS_PROCESS_INFO)
  let _ = (SERVICE_STATUS_PROCESS_SIZE, SVC_ERROR_INSUFFICIENT_BUFFER)
  let _ = (SIZEOF_QUERY_SERVICE_CONFIGW, OFF_QUERY_SERVICE_CONFIGW_dwStartType)
  let _ = (
    OFF_QUERY_SERVICE_CONFIGW_lpDisplayName,
    OFF_QUERY_SERVICE_CONFIGW_lpBinaryPathName,
    OFF_QUERY_SERVICE_CONFIGW_lpServiceStartName,
  )
  svc_unsupported()
}

///|
/// Convenience: open the SCM, list services, close.
pub fn list_services() -> Array[ServiceInfo] raise @Win32Runtime.Win32Failure {
  let scm = ServiceManager::open()
  defer (scm.close() catch { _ => () })
  scm.list_services()
}

///|
/// Convenience: open the SCM, query one service, close.
pub fn query_service(
  name : String,
) -> ServiceStatus raise @Win32Runtime.Win32Failure {
  let scm = ServiceManager::open()
  defer (scm.close() catch { _ => () })
  scm.query_service(name)
}
