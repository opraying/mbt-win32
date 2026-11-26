///|
/// Typed helpers over Virtdisk sys bindings.
/// WIN32_ERROR (`0` = success).
#cfg(platform="windows")
pub fn break_mirror(virtual_disk_handle : UInt64) -> Result[Unit, UInt32] {
  let st = break_mirror_virtual_disk(virtual_disk_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn break_mirror(virtual_disk_handle : UInt64) -> Result[Unit, UInt32] {
  ignore(virtual_disk_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn compact(
  virtual_disk_handle : UInt64,
  flags : Int32,
  parameters : UInt64,
  overlapped : UInt64,
) -> Result[Unit, UInt32] {
  let st = compact_virtual_disk(
    virtual_disk_handle, flags, parameters, overlapped,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn compact(
  virtual_disk_handle : UInt64,
  flags : Int32,
  parameters : UInt64,
  overlapped : UInt64,
) -> Result[Unit, UInt32] {
  ignore(virtual_disk_handle)
  ignore(flags)
  ignore(parameters)
  ignore(overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn complete_fork(virtual_disk_handle : UInt64) -> Result[Unit, UInt32] {
  let st = complete_fork_virtual_disk(virtual_disk_handle)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn complete_fork(virtual_disk_handle : UInt64) -> Result[Unit, UInt32] {
  ignore(virtual_disk_handle)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn delete_metadata(
  virtual_disk_handle : UInt64,
  item : Bytes,
) -> Result[Unit, UInt32] {
  let st = delete_virtual_disk_metadata(virtual_disk_handle, item)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn delete_metadata(
  virtual_disk_handle : UInt64,
  item : Bytes,
) -> Result[Unit, UInt32] {
  ignore(virtual_disk_handle)
  ignore(item)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn detach(
  virtual_disk_handle : UInt64,
  flags : Int32,
  provider_specific_flags : UInt32,
) -> Result[Unit, UInt32] {
  let st = detach_virtual_disk(
    virtual_disk_handle, flags, provider_specific_flags,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn detach(
  virtual_disk_handle : UInt64,
  flags : Int32,
  provider_specific_flags : UInt32,
) -> Result[Unit, UInt32] {
  ignore(virtual_disk_handle)
  ignore(flags)
  ignore(provider_specific_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn all_attached_physical_paths(
  paths_buffer_size_in_bytes : Bytes,
  paths_buffer : UInt64,
) -> Result[Unit, UInt32] {
  let st = get_all_attached_virtual_disk_physical_paths(
    paths_buffer_size_in_bytes, paths_buffer,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn all_attached_physical_paths(
  paths_buffer_size_in_bytes : Bytes,
  paths_buffer : UInt64,
) -> Result[Unit, UInt32] {
  ignore(paths_buffer_size_in_bytes)
  ignore(paths_buffer)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn operation_progress(
  virtual_disk_handle : UInt64,
  overlapped : UInt64,
  progress : Bytes,
) -> Result[Unit, UInt32] {
  let st = get_virtual_disk_operation_progress(
    virtual_disk_handle, overlapped, progress,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn operation_progress(
  virtual_disk_handle : UInt64,
  overlapped : UInt64,
  progress : Bytes,
) -> Result[Unit, UInt32] {
  ignore(virtual_disk_handle)
  ignore(overlapped)
  ignore(progress)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn physical_path(
  virtual_disk_handle : UInt64,
  disk_path_size_in_bytes : Bytes,
  disk_path : UInt64,
) -> Result[Unit, UInt32] {
  let st = get_virtual_disk_physical_path(
    virtual_disk_handle, disk_path_size_in_bytes, disk_path,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn physical_path(
  virtual_disk_handle : UInt64,
  disk_path_size_in_bytes : Bytes,
  disk_path : UInt64,
) -> Result[Unit, UInt32] {
  ignore(virtual_disk_handle)
  ignore(disk_path_size_in_bytes)
  ignore(disk_path)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn add_parent(
  virtual_disk_handle : UInt64,
  parent_path : UInt64,
) -> Result[Unit, UInt32] {
  let st = add_virtual_disk_parent(virtual_disk_handle, parent_path)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn add_parent(
  virtual_disk_handle : UInt64,
  parent_path : UInt64,
) -> Result[Unit, UInt32] {
  ignore(virtual_disk_handle)
  ignore(parent_path)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn expand(
  virtual_disk_handle : UInt64,
  flags : Int32,
  parameters : Bytes,
  overlapped : UInt64,
) -> Result[Unit, UInt32] {
  let st = expand_virtual_disk(
    virtual_disk_handle, flags, parameters, overlapped,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn expand(
  virtual_disk_handle : UInt64,
  flags : Int32,
  parameters : Bytes,
  overlapped : UInt64,
) -> Result[Unit, UInt32] {
  ignore(virtual_disk_handle)
  ignore(flags)
  ignore(parameters)
  ignore(overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn merge(
  virtual_disk_handle : UInt64,
  flags : Int32,
  parameters : Bytes,
  overlapped : UInt64,
) -> Result[Unit, UInt32] {
  let st = merge_virtual_disk(
    virtual_disk_handle, flags, parameters, overlapped,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn merge(
  virtual_disk_handle : UInt64,
  flags : Int32,
  parameters : Bytes,
  overlapped : UInt64,
) -> Result[Unit, UInt32] {
  ignore(virtual_disk_handle)
  ignore(flags)
  ignore(parameters)
  ignore(overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn resize(
  virtual_disk_handle : UInt64,
  flags : Int32,
  parameters : Bytes,
  overlapped : UInt64,
) -> Result[Unit, UInt32] {
  let st = resize_virtual_disk(
    virtual_disk_handle, flags, parameters, overlapped,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn resize(
  virtual_disk_handle : UInt64,
  flags : Int32,
  parameters : Bytes,
  overlapped : UInt64,
) -> Result[Unit, UInt32] {
  ignore(virtual_disk_handle)
  ignore(flags)
  ignore(parameters)
  ignore(overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_get_virtual_disk_information(
  virtual_disk_handle : UInt64,
  virtual_disk_info_size : Bytes,
  virtual_disk_info : Bytes,
  size_used : UInt64,
) -> Result[Unit, UInt32] {
  let st = get_virtual_disk_information(
    virtual_disk_handle, virtual_disk_info_size, virtual_disk_info, size_used,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_virtual_disk_information(
  virtual_disk_handle : UInt64,
  virtual_disk_info_size : Bytes,
  virtual_disk_info : Bytes,
  size_used : UInt64,
) -> Result[Unit, UInt32] {
  ignore(virtual_disk_handle)
  ignore(virtual_disk_info_size)
  ignore(virtual_disk_info)
  ignore(size_used)
  Ok(())
}
