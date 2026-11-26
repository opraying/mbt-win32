///|
/// Typed helpers over Tdh sys bindings.
/// DWORD/ULONG status (`0` = success) → `Result[Unit, UInt32]`.
#cfg(platform="windows")
pub fn cleanup_payload_event_filter_descriptor(
  event_filter_descriptor : Bytes,
) -> Result[Unit, UInt32] {
  let st = tdh_cleanup_payload_event_filter_descriptor(event_filter_descriptor)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn cleanup_payload_event_filter_descriptor(
  event_filter_descriptor : Bytes,
) -> Result[Unit, UInt32] {
  ignore(event_filter_descriptor)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn close_decoding_handle(handle : UInt64) -> Result[Unit, UInt32] {
  let st = tdh_close_decoding_handle(handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn close_decoding_handle(handle : UInt64) -> Result[Unit, UInt32] {
  ignore(handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn delete_payload_filter(payload_filter : Bytes) -> Result[Unit, UInt32] {
  let st = tdh_delete_payload_filter(payload_filter)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn delete_payload_filter(payload_filter : Bytes) -> Result[Unit, UInt32] {
  ignore(payload_filter)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn enumerate_providers(
  p_buffer : UInt64,
  p_buffer_size : Bytes,
) -> Result[Unit, UInt32] {
  let st = tdh_enumerate_providers(p_buffer, p_buffer_size)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn enumerate_providers(
  p_buffer : UInt64,
  p_buffer_size : Bytes,
) -> Result[Unit, UInt32] {
  ignore(p_buffer)
  ignore(p_buffer_size)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn load_manifest(manifest : UInt64) -> Result[Unit, UInt32] {
  let st = tdh_load_manifest(manifest)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn load_manifest(manifest : UInt64) -> Result[Unit, UInt32] {
  ignore(manifest)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn load_manifest_from_memory(
  p_data : UInt64,
  cb_data : UInt32,
) -> Result[Unit, UInt32] {
  // Windows 10 1903+ (bound lazily): ERROR_OLD_WIN_VERSION below that.
  let st = tdh_load_manifest_from_memory(p_data, cb_data) catch {
    _ => return Err(1150U)
  }
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn load_manifest_from_memory(
  p_data : UInt64,
  cb_data : UInt32,
) -> Result[Unit, UInt32] {
  ignore(p_data)
  ignore(cb_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn open_decoding_handle(handle : Bytes) -> Result[Unit, UInt32] {
  let st = tdh_open_decoding_handle(handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn open_decoding_handle(handle : Bytes) -> Result[Unit, UInt32] {
  ignore(handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn unload_manifest(manifest : UInt64) -> Result[Unit, UInt32] {
  let st = tdh_unload_manifest(manifest)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn unload_manifest(manifest : UInt64) -> Result[Unit, UInt32] {
  ignore(manifest)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn unload_manifest_from_memory(
  p_data : UInt64,
  cb_data : UInt32,
) -> Result[Unit, UInt32] {
  let st = tdh_unload_manifest_from_memory(p_data, cb_data) catch {
    _ => return Err(1150U)
  }
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn unload_manifest_from_memory(
  p_data : UInt64,
  cb_data : UInt32,
) -> Result[Unit, UInt32] {
  ignore(p_data)
  ignore(cb_data)
  Ok(())
}
