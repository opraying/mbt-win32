///|
/// Typed helpers over Winevt sys bindings.
/// BOOL → `result_from_bool`; open/create/query return raw handles.
#cfg(platform="windows")
#deprecated("use `evt_cancel`")
pub fn cancel(object : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(evt_cancel_sys(object))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `evt_cancel`")
pub fn cancel(object : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(object)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `evt_close`")
pub fn close(object : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(evt_close_sys(object))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `evt_close`")
pub fn close(object : UInt64) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(object)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_bookmark(bookmark_xml : UInt64) -> UInt64 {
  evt_create_bookmark(bookmark_xml)
}

///|
#cfg(not(platform="windows"))
pub fn create_bookmark(bookmark_xml : UInt64) -> UInt64 {
  ignore(bookmark_xml)
  0
}

///|
#cfg(platform="windows")
pub fn create_render_context(
  value_paths_count : UInt32,
  value_paths : UInt64,
  flags : UInt32,
) -> UInt64 {
  evt_create_render_context(value_paths_count, value_paths, flags)
}

///|
#cfg(not(platform="windows"))
pub fn create_render_context(
  value_paths_count : UInt32,
  value_paths : UInt64,
  flags : UInt32,
) -> UInt64 {
  ignore(value_paths_count)
  ignore(value_paths)
  ignore(flags)
  0
}

///|
#cfg(platform="windows")
pub fn get_extended_status(
  buffer_size : UInt32,
  buffer : UInt64,
  buffer_used : Bytes,
) -> UInt32 {
  evt_get_extended_status(buffer_size, buffer, buffer_used)
}

///|
#cfg(not(platform="windows"))
pub fn get_extended_status(
  buffer_size : UInt32,
  buffer : UInt64,
  buffer_used : Bytes,
) -> UInt32 {
  ignore(buffer_size)
  ignore(buffer)
  ignore(buffer_used)
  0U
}

///|
#cfg(platform="windows")
#deprecated("use `evt_next`")
pub fn next(
  result_set : UInt64,
  events_size : UInt32,
  events : Bytes,
  timeout : UInt32,
  flags : UInt32,
  returned : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    evt_next_sys(result_set, events_size, events, timeout, flags, returned),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `evt_next`")
pub fn next(
  result_set : UInt64,
  events_size : UInt32,
  events : Bytes,
  timeout : UInt32,
  flags : UInt32,
  returned : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(result_set)
  ignore(events_size)
  ignore(events)
  ignore(timeout)
  ignore(flags)
  ignore(returned)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `evt_next_channel_path`")
pub fn next_channel_path(
  channel_enum : UInt64,
  channel_path_buffer_size : UInt32,
  channel_path_buffer : UInt64,
  channel_path_buffer_used : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    evt_next_channel_path_sys(
      channel_enum, channel_path_buffer_size, channel_path_buffer, channel_path_buffer_used,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `evt_next_channel_path`")
pub fn next_channel_path(
  channel_enum : UInt64,
  channel_path_buffer_size : UInt32,
  channel_path_buffer : UInt64,
  channel_path_buffer_used : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(channel_enum)
  ignore(channel_path_buffer_size)
  ignore(channel_path_buffer)
  ignore(channel_path_buffer_used)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn open_channel_enum(session : UInt64, flags : UInt32) -> UInt64 {
  evt_open_channel_enum(session, flags)
}

///|
#cfg(not(platform="windows"))
pub fn open_channel_enum(session : UInt64, flags : UInt32) -> UInt64 {
  ignore(session)
  ignore(flags)
  0
}

///|
#cfg(platform="windows")
pub fn open_log(session : UInt64, path : UInt64, flags : UInt32) -> UInt64 {
  evt_open_log(session, path, flags)
}

///|
#cfg(not(platform="windows"))
pub fn open_log(session : UInt64, path : UInt64, flags : UInt32) -> UInt64 {
  ignore(session)
  ignore(path)
  ignore(flags)
  0
}

///|
#cfg(platform="windows")
pub fn open_session(
  login_class : Int32,
  login : UInt64,
  timeout : UInt32,
  flags : UInt32,
) -> UInt64 {
  evt_open_session(login_class, login, timeout, flags)
}

///|
#cfg(not(platform="windows"))
pub fn open_session(
  login_class : Int32,
  login : UInt64,
  timeout : UInt32,
  flags : UInt32,
) -> UInt64 {
  ignore(login_class)
  ignore(login)
  ignore(timeout)
  ignore(flags)
  0
}

///|
#cfg(platform="windows")
pub fn query(
  session : UInt64,
  path : UInt64,
  query : UInt64,
  flags : UInt32,
) -> UInt64 {
  evt_query(session, path, query, flags)
}

///|
#cfg(not(platform="windows"))
pub fn query(
  session : UInt64,
  path : UInt64,
  query : UInt64,
  flags : UInt32,
) -> UInt64 {
  ignore(session)
  ignore(path)
  ignore(query)
  ignore(flags)
  0
}

///|
#cfg(platform="windows")
#deprecated("use `evt_render`")
pub fn render(
  context : UInt64,
  fragment : UInt64,
  flags : UInt32,
  buffer_size : UInt32,
  buffer : UInt64,
  buffer_used : Bytes,
  property_count : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    evt_render_sys(
      context, fragment, flags, buffer_size, buffer, buffer_used, property_count,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `evt_render`")
pub fn render(
  context : UInt64,
  fragment : UInt64,
  flags : UInt32,
  buffer_size : UInt32,
  buffer : UInt64,
  buffer_used : Bytes,
  property_count : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(context)
  ignore(fragment)
  ignore(flags)
  ignore(buffer_size)
  ignore(buffer)
  ignore(buffer_used)
  ignore(property_count)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `evt_seek`")
pub fn seek(
  result_set : UInt64,
  position : Int64,
  bookmark : UInt64,
  timeout : UInt32,
  flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    evt_seek_sys(result_set, position, bookmark, timeout, flags),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `evt_seek`")
pub fn seek(
  result_set : UInt64,
  position : Int64,
  bookmark : UInt64,
  timeout : UInt32,
  flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(result_set)
  ignore(position)
  ignore(bookmark)
  ignore(timeout)
  ignore(flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `evt_update_bookmark`")
pub fn update_bookmark(
  bookmark : UInt64,
  event : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(evt_update_bookmark_sys(bookmark, event))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `evt_update_bookmark`")
pub fn update_bookmark(
  bookmark : UInt64,
  event : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(bookmark)
  ignore(event)
  Ok(())
}
// ---------------------------------------------------------------------------
// Read-only event log queries (wave 11).

///|
/// `ERROR_INSUFFICIENT_BUFFER` (122).
const EVT_ERROR_INSUFFICIENT_BUFFER : UInt32 = 122U

///|
/// `ERROR_NO_MORE_ITEMS` (259).
const EVT_ERROR_NO_MORE_ITEMS : UInt32 = 259U

///|
/// `sizeof(EVT_VARIANT)` (8-byte union + Count + Type).
const EVT_VARIANT_SIZE : Int32 = 16

///|
let live_evt_handles_ref : Ref[Int64] = Ref(0L)

///|
/// Number of `EVT_HANDLE`s owned by `EvtHandle` and not yet closed.
pub fn live_evt_handles() -> Int64 {
  live_evt_handles_ref.val
}

///|
/// Owned `EVT_HANDLE` (query result set, event, render context, ...).
/// `close()` calls `EvtClose` once; later calls are no-ops. Not finalized: use `defer`.
struct EvtHandle {
  mut handle : UInt64
}

///|
/// Take ownership of a non-NULL raw `EVT_HANDLE`; raises the last error for NULL.
pub fn EvtHandle::from_raw(
  raw : UInt64,
) -> EvtHandle raise @Win32Runtime.Win32Failure {
  let h = @Win32Runtime.check_win32_handle(raw)
  live_evt_handles_ref.val += 1L
  { handle: h, }
}

///|
pub fn EvtHandle::raw(self : EvtHandle) -> UInt64 {
  self.handle
}

///|
pub fn EvtHandle::is_open(self : EvtHandle) -> Bool {
  self.handle != 0UL
}

///|
/// Idempotent `EvtClose`.
#cfg(platform="windows")
pub fn EvtHandle::close(
  self : EvtHandle,
) -> Unit raise @Win32Runtime.Win32Failure {
  let h = self.handle
  if h == 0UL {
    return
  }
  self.handle = 0UL
  live_evt_handles_ref.val -= 1L
  @Win32Runtime.check_win32_bool(evt_close_sys(h))
}

///|
#cfg(not(platform="windows"))
pub fn EvtHandle::close(
  self : EvtHandle,
) -> Unit raise @Win32Runtime.Win32Failure {
  if self.handle != 0UL {
    self.handle = 0UL
    live_evt_handles_ref.val -= 1L
    @Win32Runtime.raise_win32_error(50U)
  }
}

///|
#cfg(platform="windows")
fn EvtHandle::close_quiet(self : EvtHandle) -> Unit {
  self.close() catch {
    _ => ()
  }
}

///|
/// One event from `query_events`: the rendered XML plus a parsed subset of
/// the `System` properties (`EvtRenderEventValues` + System render context).
pub(all) struct EventRecord {
  /// Full `EvtRenderEventXml` rendering (`<Event xmlns=...>...</Event>`).
  xml : String
  /// `System/Provider/@Name`.
  provider : String
  /// `System/EventID`.
  event_id : UInt32
  /// `System/Level` (1 critical, 2 error, 3 warning, 4 information, ...).
  level : UInt32
  /// `System/EventRecordID`.
  record_id : UInt64
  /// `System/TimeCreated/@SystemTime` as a FILETIME (100 ns since 1601 UTC).
  time_created : UInt64
}

///|
#cfg(platform="windows")
fn render_xml(event : UInt64) -> String raise @Win32Runtime.Win32Failure {
  let used = Bytes::make(4, 0)
  let count = Bytes::make(4, 0)
  let mut size = 4096
  for _attempt in 0..<4 {
    let buf = Bytes::make(size, 0)
    defer @Win32Runtime.keep_alive(buf)
    let ok = evt_render_sys(
      0UL,
      event,
      EvtRenderEventXml,
      size.reinterpret_as_uint(),
      @Win32Runtime.bytes_ptr(buf),
      used,
      count,
    )
    let n = @Win32Runtime.read_u32_le(used, 0).reinterpret_as_int()
    if ok != 0 {
      // `used` is in bytes and includes the terminating NUL.
      let units = n / 2
      return @Win32Runtime.from_wide_slice(
        buf,
        if units > 0 {
          units - 1
        } else {
          0
        },
      )
    }
    let err = @Win32Runtime.get_last_error()
    if err != EVT_ERROR_INSUFFICIENT_BUFFER {
      @Win32Runtime.raise_win32_error(err)
    }
    size = if n > size { n } else { size * 2 }
  }
  @Win32Runtime.raise_win32_error(EVT_ERROR_INSUFFICIENT_BUFFER)
}

///|
/// Render the System values of `event` with `ctx` (EvtRenderContextSystem).
#cfg(platform="windows")
fn render_system(
  ctx : UInt64,
  event : UInt64,
  xml : String,
) -> EventRecord raise @Win32Runtime.Win32Failure {
  let used = Bytes::make(4, 0)
  let count = Bytes::make(4, 0)
  let mut size = 2048
  for _attempt in 0..<4 {
    let buf = Bytes::make(size, 0)
    defer @Win32Runtime.keep_alive(buf)
    let ok = evt_render_sys(
      ctx,
      event,
      EvtRenderEventValues,
      size.reinterpret_as_uint(),
      @Win32Runtime.bytes_ptr(buf),
      used,
      count,
    )
    if ok != 0 {
      let props = @Win32Runtime.read_u32_le(count, 0).reinterpret_as_int()
      // Variant accessors; EvtVarTypeNull (absent) reads as 0 / "".
      let vtype = (idx : Int32) => {
        if idx >= props {
          0U
        } else {
          @Win32Runtime.read_u32_le(buf, idx * EVT_VARIANT_SIZE + 12) & 0x7FU
        }
      }
      let as_u64 = (idx : Int32) => {
        let off = idx * EVT_VARIANT_SIZE
        match vtype(idx).reinterpret_as_int() {
          4 | 3 => buf[off].to_uint64()
          6 | 5 => @Win32Runtime.read_u16_le(buf, off).to_uint64()
          8 | 7 | 20 => @Win32Runtime.read_u32_le(buf, off).to_uint64()
          10 | 9 | 17 | 21 => @Win32Runtime.read_u64_le(buf, off)
          _ => 0UL
        }
      }
      let provider = if vtype(EvtSystemProviderName) ==
        EvtVarTypeString.reinterpret_as_uint() {
        @Win32Runtime.ptr_read_wide_cstr(
          @Win32Runtime.read_u64_le(
            buf,
            EvtSystemProviderName * EVT_VARIANT_SIZE,
          ),
        )
      } else {
        ""
      }
      return {
        xml,
        provider,
        event_id: as_u64(EvtSystemEventID).to_uint(),
        level: as_u64(EvtSystemLevel).to_uint(),
        record_id: as_u64(EvtSystemEventRecordId),
        time_created: as_u64(EvtSystemTimeCreated),
      }
    }
    let err = @Win32Runtime.get_last_error()
    if err != EVT_ERROR_INSUFFICIENT_BUFFER {
      @Win32Runtime.raise_win32_error(err)
    }
    let n = @Win32Runtime.read_u32_le(used, 0).reinterpret_as_int()
    size = if n > size { n } else { size * 2 }
  }
  @Win32Runtime.raise_win32_error(EVT_ERROR_INSUFFICIENT_BUFFER)
}

///|
/// Newest-first query of a local channel (e.g. `"System"`, `"Application"`)
/// with an XPath filter (`"*"` = all), returning at most `max` events:
/// `EvtQuery(EvtQueryChannelPath | EvtQueryReverseDirection)` + `EvtNext` +
/// `EvtRender` (XML and System values) + `EvtClose` on every handle.
#cfg(platform="windows")
pub fn query_events(
  channel : String,
  xpath~ : String = "*",
  max~ : Int32 = 10,
) -> Array[EventRecord] raise @Win32Runtime.Win32Failure {
  let out : Array[EventRecord] = []
  if max <= 0 {
    return out
  }
  let raw = @Win32Runtime.with_wide_cstr(channel, cp => {
    @Win32Runtime.with_wide_cstr(xpath, qp => {
      evt_query(0UL, cp, qp, EvtQueryChannelPath | EvtQueryReverseDirection)
    })
  })
  let results = EvtHandle::from_raw(raw)
  defer results.close_quiet()
  let ctx = EvtHandle::from_raw(
    evt_create_render_context(
      0U,
      @Win32Runtime.null_ptr(),
      EvtRenderContextSystem,
    ),
  )
  defer ctx.close_quiet()
  let batch = if max < 16 { max } else { 16 }
  let handles = Bytes::make(batch * 8, 0)
  let returned = Bytes::make(4, 0)
  while out.length() < max {
    let want = max - out.length()
    let want = if want < batch { want } else { batch }
    let ok = evt_next_sys(
      results.raw(),
      want.reinterpret_as_uint(),
      handles,
      5000U,
      0U,
      returned,
    )
    if ok == 0 {
      let err = @Win32Runtime.get_last_error()
      if err == EVT_ERROR_NO_MORE_ITEMS {
        break
      }
      @Win32Runtime.raise_win32_error(err)
    }
    let n = @Win32Runtime.read_u32_le(returned, 0).reinterpret_as_int()
    if n == 0 {
      break
    }
    // Adopt every returned handle first so all of them get closed even if
    // rendering one raises.
    let events : Array[EvtHandle] = []
    for i in 0..<n {
      events.push(
        EvtHandle::from_raw(@Win32Runtime.read_u64_le(handles, i * 8)),
      )
    }
    defer (for e in events {
      e.close_quiet()
    })
    for e in events {
      let xml = render_xml(e.raw())
      out.push(render_system(ctx.raw(), e.raw(), xml))
    }
  }
  out
}

///|
#cfg(not(platform="windows"))
pub fn query_events(
  channel : String,
  xpath~ : String = "*",
  max~ : Int32 = 10,
) -> Array[EventRecord] raise @Win32Runtime.Win32Failure {
  ignore(channel)
  ignore(xpath)
  ignore(max)
  let _ = (
    EvtQueryChannelPath,
    EvtQueryReverseDirection,
    EvtRenderContextSystem,
  )
  let _ = (EvtRenderEventXml, EvtRenderEventValues, EVT_VARIANT_SIZE)
  let _ = (EVT_ERROR_INSUFFICIENT_BUFFER, EVT_ERROR_NO_MORE_ITEMS)
  @Win32Runtime.raise_win32_error(50U)
}
