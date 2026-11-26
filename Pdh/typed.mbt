///|
/// Typed helpers over Pdh sys bindings.
#cfg(platform="windows")
pub fn add_counter_w(
  h_query : UInt64,
  sz_full_counter_path : Bytes,
  dw_user_data : UInt64,
  ph_counter : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(sz_full_counter_path)
  let st = pdh_add_counter_w(
    h_query,
    @Win32Runtime.wide_cstr_ptr(sz_full_counter_path),
    dw_user_data,
    ph_counter,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn add_counter_w(
  h_query : UInt64,
  sz_full_counter_path : Bytes,
  dw_user_data : UInt64,
  ph_counter : Bytes,
) -> Result[Unit, UInt32] {
  ignore(h_query)
  ignore(sz_full_counter_path)
  ignore(dw_user_data)
  ignore(ph_counter)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn close_query(h_query : UInt64) -> Result[Unit, UInt32] {
  let st = pdh_close_query(h_query)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn close_query(h_query : UInt64) -> Result[Unit, UInt32] {
  ignore(h_query)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn collect_query_data(h_query : UInt64) -> Result[Unit, UInt32] {
  let st = pdh_collect_query_data(h_query)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn collect_query_data(h_query : UInt64) -> Result[Unit, UInt32] {
  ignore(h_query)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn connect_machine_w(sz_machine_name : Bytes) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(sz_machine_name)
  let st = pdh_connect_machine_w(@Win32Runtime.wide_cstr_ptr(sz_machine_name))
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn connect_machine_w(sz_machine_name : Bytes) -> Result[Unit, UInt32] {
  ignore(sz_machine_name)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_counter_time_base(
  h_counter : UInt64,
  p_time_base : Bytes,
) -> Result[Unit, UInt32] {
  let st = pdh_get_counter_time_base(h_counter, p_time_base)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_counter_time_base(
  h_counter : UInt64,
  p_time_base : Bytes,
) -> Result[Unit, UInt32] {
  ignore(h_counter)
  ignore(p_time_base)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_dll_version(lpdw_version : UInt64) -> Result[Unit, UInt32] {
  let st = pdh_get_dll_version(lpdw_version)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn get_dll_version(lpdw_version : UInt64) -> Result[Unit, UInt32] {
  ignore(lpdw_version)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn is_real_time_query(h_query : UInt64) -> Bool {
  @Win32Runtime.bool_from_win32(pdh_is_real_time_query(h_query))
}

///|
#cfg(not(platform="windows"))
pub fn is_real_time_query(h_query : UInt64) -> Bool {
  ignore(h_query)
  false
}

///|
#cfg(platform="windows")
pub fn lookup_perf_index_by_name_w(
  sz_machine_name : Bytes,
  sz_name_buffer : Bytes,
  pdw_index : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(sz_machine_name)
  defer @Win32Runtime.keep_alive(sz_name_buffer)
  let st = pdh_lookup_perf_index_by_name_w(
    @Win32Runtime.wide_cstr_ptr(sz_machine_name),
    @Win32Runtime.wide_cstr_ptr(sz_name_buffer),
    pdw_index,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn lookup_perf_index_by_name_w(
  sz_machine_name : Bytes,
  sz_name_buffer : Bytes,
  pdw_index : Bytes,
) -> Result[Unit, UInt32] {
  ignore(sz_machine_name)
  ignore(sz_name_buffer)
  ignore(pdw_index)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn open_query_w(
  sz_data_source : Bytes,
  dw_user_data : UInt64,
  ph_query : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(sz_data_source)
  let st = pdh_open_query_w(
    @Win32Runtime.wide_cstr_ptr(sz_data_source),
    dw_user_data,
    ph_query,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn open_query_w(
  sz_data_source : Bytes,
  dw_user_data : UInt64,
  ph_query : Bytes,
) -> Result[Unit, UInt32] {
  ignore(sz_data_source)
  ignore(dw_user_data)
  ignore(ph_query)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn remove_counter(h_counter : UInt64) -> Result[Unit, UInt32] {
  let st = pdh_remove_counter(h_counter)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn remove_counter(h_counter : UInt64) -> Result[Unit, UInt32] {
  ignore(h_counter)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn validate_path_w(sz_full_path_buffer : Bytes) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(sz_full_path_buffer)
  let st = pdh_validate_path_w(@Win32Runtime.wide_cstr_ptr(sz_full_path_buffer))
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn validate_path_w(sz_full_path_buffer : Bytes) -> Result[Unit, UInt32] {
  ignore(sz_full_path_buffer)
  Ok(())
}
// ---------------------------------------------------------------------------
// Owned PDH query (wave 11, read-only performance counters).

///|
let live_pdh_queries_ref : Ref[Int64] = Ref(0L)

///|
/// Number of `PdhQuery`s opened and not yet closed.
pub fn live_pdh_queries() -> Int64 {
  live_pdh_queries_ref.val
}

///|
/// Raise `Win32Failure::Win32ErrorCode(status)` for a non-zero `PDH_STATUS`
/// (e.g. `PDH_CSTATUS_NO_OBJECT` 0xC0000BB8, `PDH_INVALID_DATA` 0xC0000BC6).
pub fn check_pdh_status(
  status : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  if status != 0U {
    @Win32Runtime.raise_win32_error(status)
  }
}

///|
/// Owned real-time `PDH_HQUERY`. `close()` calls `PdhCloseQuery` once (which
/// also frees its counters); later calls are no-ops. Not finalized: use `defer`.
struct PdhQuery {
  mut handle : UInt64
}

///|
/// A counter added to a `PdhQuery` (`PDH_HCOUNTER`, owned by its query).
pub(all) struct PdhCounter {
  raw : UInt64
  path : String
}

///|
pub fn PdhQuery::raw(self : PdhQuery) -> UInt64 {
  self.handle
}

///|
pub fn PdhQuery::is_open(self : PdhQuery) -> Bool {
  self.handle != 0UL
}

///|
fn PdhQuery::check_open(
  self : PdhQuery,
) -> UInt64 raise @Win32Runtime.Win32Failure {
  if self.handle == 0UL {
    @Win32Runtime.raise_win32_error(6U) // ERROR_INVALID_HANDLE
  }
  self.handle
}

///|
/// `PdhOpenQueryW(NULL, 0, &query)` (real-time data source).
#cfg(platform="windows")
pub fn PdhQuery::open() -> PdhQuery raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, 0)
  check_pdh_status(pdh_open_query_w(@Win32Runtime.null_ptr(), 0UL, out))
  live_pdh_queries_ref.val += 1L
  { handle: @Win32Runtime.read_u64_le(out, 0), }
}

///|
#cfg(not(platform="windows"))
pub fn PdhQuery::open() -> PdhQuery raise @Win32Runtime.Win32Failure {
  let _unused : PdhQuery = { handle: 0UL, }
  @Win32Runtime.raise_win32_error(50U)
}

///|
/// Idempotent `PdhCloseQuery`.
#cfg(platform="windows")
pub fn PdhQuery::close(
  self : PdhQuery,
) -> Unit raise @Win32Runtime.Win32Failure {
  let h = self.handle
  if h == 0UL {
    return
  }
  self.handle = 0UL
  live_pdh_queries_ref.val -= 1L
  check_pdh_status(pdh_close_query(h))
}

///|
#cfg(not(platform="windows"))
pub fn PdhQuery::close(
  self : PdhQuery,
) -> Unit raise @Win32Runtime.Win32Failure {
  if self.handle != 0UL {
    self.handle = 0UL
    @Win32Runtime.raise_win32_error(50U)
  }
}

///|
/// `PdhAddEnglishCounterW`: locale-independent counter path, e.g.
/// `"\\Processor(_Total)\\% Processor Time"` or `"\\Memory\\Available MBytes"`.
#cfg(platform="windows")
pub fn PdhQuery::add_english_counter(
  self : PdhQuery,
  path : String,
) -> PdhCounter raise @Win32Runtime.Win32Failure {
  let q = self.check_open()
  let out = Bytes::make(8, 0)
  let st = @Win32Runtime.with_wide_cstr(path, p => {
    pdh_add_english_counter_w(q, p, 0UL, out)
  })
  check_pdh_status(st)
  { raw: @Win32Runtime.read_u64_le(out, 0), path, }
}

///|
#cfg(not(platform="windows"))
pub fn PdhQuery::add_english_counter(
  self : PdhQuery,
  path : String,
) -> PdhCounter raise @Win32Runtime.Win32Failure {
  ignore(self.check_open())
  ignore(path)
  @Win32Runtime.raise_win32_error(50U)
}

///|
/// `PdhCollectQueryData`: take one sample of every counter in the query.
#cfg(platform="windows")
pub fn PdhQuery::collect(
  self : PdhQuery,
) -> Unit raise @Win32Runtime.Win32Failure {
  check_pdh_status(pdh_collect_query_data(self.check_open()))
}

///|
#cfg(not(platform="windows"))
pub fn PdhQuery::collect(
  self : PdhQuery,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(self.check_open())
  @Win32Runtime.raise_win32_error(50U)
}

///|
/// Two samples `interval_ms` apart (GIL-releasing `@Synchapi.sleep_ms` in
/// between), as rate counters such as `% Processor Time` need.
pub fn PdhQuery::sample(
  self : PdhQuery,
  interval_ms~ : UInt32 = 250U,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.collect()
  @Synchapi.sleep_ms(interval_ms)
  self.collect()
}

///|
/// `PdhGetFormattedCounterValue(PDH_FMT_DOUBLE)`; raises when the counter
/// status (`CStatus`) is not valid/new data.
#cfg(platform="windows")
pub fn PdhCounter::value_double(
  self : PdhCounter,
) -> Double raise @Win32Runtime.Win32Failure {
  let v = Bytes::make(SIZEOF_PDH_FMT_COUNTERVALUE, 0)
  check_pdh_status(
    pdh_get_formatted_counter_value(
      self.raw,
      PDH_FMT_DOUBLE,
      @Win32Runtime.null_ptr(),
      v,
    ),
  )
  let cstatus = @Win32Runtime.read_u32_le(v, OFF_PDH_FMT_COUNTERVALUE_CStatus)
  if cstatus != PDH_CSTATUS_VALID_DATA && cstatus != PDH_CSTATUS_NEW_DATA {
    @Win32Runtime.raise_win32_error(cstatus)
  }
  @Win32Runtime.read_f64_le(v, OFF_PDH_FMT_COUNTERVALUE_Anonymous)
}

///|
#cfg(not(platform="windows"))
pub fn PdhCounter::value_double(
  self : PdhCounter,
) -> Double raise @Win32Runtime.Win32Failure {
  ignore(self.raw)
  let _ = (SIZEOF_PDH_FMT_COUNTERVALUE, PDH_FMT_DOUBLE, PDH_CSTATUS_VALID_DATA)
  let _ = (
    PDH_CSTATUS_NEW_DATA,
    OFF_PDH_FMT_COUNTERVALUE_CStatus,
    OFF_PDH_FMT_COUNTERVALUE_Anonymous,
  )
  @Win32Runtime.raise_win32_error(50U)
}
