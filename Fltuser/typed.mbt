///|
/// Typed helpers over Fltuser sys bindings.
/// HRESULT → `result_from_hresult`.
#cfg(platform="windows")
pub fn try_filter_attach(
  lp_filter_name : Bytes,
  lp_volume_name : Bytes,
  lp_instance_name : Bytes,
  dw_created_instance_name_length : UInt32,
  lp_created_instance_name : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lp_created_instance_name)
  defer @Win32Runtime.keep_alive(lp_filter_name)
  defer @Win32Runtime.keep_alive(lp_volume_name)
  defer @Win32Runtime.keep_alive(lp_instance_name)
  @Win32Runtime.result_from_hresult(
    filter_attach(
      @Win32Runtime.wide_cstr_ptr(lp_filter_name),
      @Win32Runtime.wide_cstr_ptr(lp_volume_name),
      @Win32Runtime.wide_cstr_ptr(lp_instance_name),
      dw_created_instance_name_length,
      @Win32Runtime.bytes_ptr(lp_created_instance_name),
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_attach(
  lp_filter_name : Bytes,
  lp_volume_name : Bytes,
  lp_instance_name : Bytes,
  dw_created_instance_name_length : UInt32,
  lp_created_instance_name : Bytes,
) -> Result[Unit, Int32] {
  ignore(lp_filter_name)
  ignore(lp_volume_name)
  ignore(lp_instance_name)
  ignore(dw_created_instance_name_length)
  ignore(lp_created_instance_name)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_attach_at_altitude(
  lp_filter_name : Bytes,
  lp_volume_name : Bytes,
  lp_altitude : Bytes,
  lp_instance_name : Bytes,
  dw_created_instance_name_length : UInt32,
  lp_created_instance_name : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lp_created_instance_name)
  defer @Win32Runtime.keep_alive(lp_filter_name)
  defer @Win32Runtime.keep_alive(lp_volume_name)
  defer @Win32Runtime.keep_alive(lp_altitude)
  defer @Win32Runtime.keep_alive(lp_instance_name)
  @Win32Runtime.result_from_hresult(
    filter_attach_at_altitude(
      @Win32Runtime.wide_cstr_ptr(lp_filter_name),
      @Win32Runtime.wide_cstr_ptr(lp_volume_name),
      @Win32Runtime.wide_cstr_ptr(lp_altitude),
      @Win32Runtime.wide_cstr_ptr(lp_instance_name),
      dw_created_instance_name_length,
      @Win32Runtime.bytes_ptr(lp_created_instance_name),
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_attach_at_altitude(
  lp_filter_name : Bytes,
  lp_volume_name : Bytes,
  lp_altitude : Bytes,
  lp_instance_name : Bytes,
  dw_created_instance_name_length : UInt32,
  lp_created_instance_name : Bytes,
) -> Result[Unit, Int32] {
  ignore(lp_filter_name)
  ignore(lp_volume_name)
  ignore(lp_altitude)
  ignore(lp_instance_name)
  ignore(dw_created_instance_name_length)
  ignore(lp_created_instance_name)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_close(h_filter : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(filter_close(h_filter))
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_close(h_filter : UInt64) -> Result[Unit, Int32] {
  ignore(h_filter)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_connect_communication_port(
  lp_port_name : Bytes,
  dw_options : UInt32,
  lp_context : UInt64,
  w_size_of_context : UInt16,
  lp_security_attributes : UInt64,
  h_port : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lp_port_name)
  @Win32Runtime.result_from_hresult(
    filter_connect_communication_port(
      @Win32Runtime.wide_cstr_ptr(lp_port_name),
      dw_options,
      lp_context,
      w_size_of_context,
      lp_security_attributes,
      h_port,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_connect_communication_port(
  lp_port_name : Bytes,
  dw_options : UInt32,
  lp_context : UInt64,
  w_size_of_context : UInt16,
  lp_security_attributes : UInt64,
  h_port : Bytes,
) -> Result[Unit, Int32] {
  ignore(lp_port_name)
  ignore(dw_options)
  ignore(lp_context)
  ignore(w_size_of_context)
  ignore(lp_security_attributes)
  ignore(h_port)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_create(
  lp_filter_name : Bytes,
  h_filter : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lp_filter_name)
  @Win32Runtime.result_from_hresult(
    filter_create(@Win32Runtime.wide_cstr_ptr(lp_filter_name), h_filter),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_create(
  lp_filter_name : Bytes,
  h_filter : Bytes,
) -> Result[Unit, Int32] {
  ignore(lp_filter_name)
  ignore(h_filter)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_detach(
  lp_filter_name : Bytes,
  lp_volume_name : Bytes,
  lp_instance_name : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lp_filter_name)
  defer @Win32Runtime.keep_alive(lp_volume_name)
  defer @Win32Runtime.keep_alive(lp_instance_name)
  @Win32Runtime.result_from_hresult(
    filter_detach(
      @Win32Runtime.wide_cstr_ptr(lp_filter_name),
      @Win32Runtime.wide_cstr_ptr(lp_volume_name),
      @Win32Runtime.wide_cstr_ptr(lp_instance_name),
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_detach(
  lp_filter_name : Bytes,
  lp_volume_name : Bytes,
  lp_instance_name : Bytes,
) -> Result[Unit, Int32] {
  ignore(lp_filter_name)
  ignore(lp_volume_name)
  ignore(lp_instance_name)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_find_close(h_filter_find : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(filter_find_close(h_filter_find))
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_find_close(h_filter_find : UInt64) -> Result[Unit, Int32] {
  ignore(h_filter_find)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_find_first(
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
  lp_filter_find : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    filter_find_first(
      dw_information_class, lp_buffer, dw_buffer_size, lp_bytes_returned, lp_filter_find,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_find_first(
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
  lp_filter_find : Bytes,
) -> Result[Unit, Int32] {
  ignore(dw_information_class)
  ignore(lp_buffer)
  ignore(dw_buffer_size)
  ignore(lp_bytes_returned)
  ignore(lp_filter_find)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_find_next(
  h_filter_find : UInt64,
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    filter_find_next(
      h_filter_find, dw_information_class, lp_buffer, dw_buffer_size, lp_bytes_returned,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_find_next(
  h_filter_find : UInt64,
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_filter_find)
  ignore(dw_information_class)
  ignore(lp_buffer)
  ignore(dw_buffer_size)
  ignore(lp_bytes_returned)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_get_dos_name(
  lp_volume_name : Bytes,
  lp_dos_name : Bytes,
  dw_dos_name_buffer_size : UInt32,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lp_dos_name)
  defer @Win32Runtime.keep_alive(lp_volume_name)
  @Win32Runtime.result_from_hresult(
    filter_get_dos_name(
      @Win32Runtime.wide_cstr_ptr(lp_volume_name),
      @Win32Runtime.bytes_ptr(lp_dos_name),
      dw_dos_name_buffer_size,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_get_dos_name(
  lp_volume_name : Bytes,
  lp_dos_name : Bytes,
  dw_dos_name_buffer_size : UInt32,
) -> Result[Unit, Int32] {
  ignore(lp_volume_name)
  ignore(lp_dos_name)
  ignore(dw_dos_name_buffer_size)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_get_information(
  h_filter : UInt64,
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    filter_get_information(
      h_filter, dw_information_class, lp_buffer, dw_buffer_size, lp_bytes_returned,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_get_information(
  h_filter : UInt64,
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_filter)
  ignore(dw_information_class)
  ignore(lp_buffer)
  ignore(dw_buffer_size)
  ignore(lp_bytes_returned)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_get_message(
  h_port : UInt64,
  lp_message_buffer : Bytes,
  dw_message_buffer_size : UInt32,
  lp_overlapped : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    filter_get_message(
      h_port, lp_message_buffer, dw_message_buffer_size, lp_overlapped,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_get_message(
  h_port : UInt64,
  lp_message_buffer : Bytes,
  dw_message_buffer_size : UInt32,
  lp_overlapped : UInt64,
) -> Result[Unit, Int32] {
  ignore(h_port)
  ignore(lp_message_buffer)
  ignore(dw_message_buffer_size)
  ignore(lp_overlapped)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_instance_close(h_instance : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(filter_instance_close(h_instance))
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_instance_close(h_instance : UInt64) -> Result[Unit, Int32] {
  ignore(h_instance)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_instance_create(
  lp_filter_name : Bytes,
  lp_volume_name : Bytes,
  lp_instance_name : Bytes,
  h_instance : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lp_filter_name)
  defer @Win32Runtime.keep_alive(lp_volume_name)
  defer @Win32Runtime.keep_alive(lp_instance_name)
  @Win32Runtime.result_from_hresult(
    filter_instance_create(
      @Win32Runtime.wide_cstr_ptr(lp_filter_name),
      @Win32Runtime.wide_cstr_ptr(lp_volume_name),
      @Win32Runtime.wide_cstr_ptr(lp_instance_name),
      h_instance,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_instance_create(
  lp_filter_name : Bytes,
  lp_volume_name : Bytes,
  lp_instance_name : Bytes,
  h_instance : Bytes,
) -> Result[Unit, Int32] {
  ignore(lp_filter_name)
  ignore(lp_volume_name)
  ignore(lp_instance_name)
  ignore(h_instance)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_instance_find_close(
  h_filter_instance_find : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    filter_instance_find_close(h_filter_instance_find),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_instance_find_close(
  h_filter_instance_find : UInt64,
) -> Result[Unit, Int32] {
  ignore(h_filter_instance_find)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_instance_find_first(
  lp_filter_name : Bytes,
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
  lp_filter_instance_find : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lp_filter_name)
  @Win32Runtime.result_from_hresult(
    filter_instance_find_first(
      @Win32Runtime.wide_cstr_ptr(lp_filter_name),
      dw_information_class,
      lp_buffer,
      dw_buffer_size,
      lp_bytes_returned,
      lp_filter_instance_find,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_instance_find_first(
  lp_filter_name : Bytes,
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
  lp_filter_instance_find : Bytes,
) -> Result[Unit, Int32] {
  ignore(lp_filter_name)
  ignore(dw_information_class)
  ignore(lp_buffer)
  ignore(dw_buffer_size)
  ignore(lp_bytes_returned)
  ignore(lp_filter_instance_find)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_instance_find_next(
  h_filter_instance_find : UInt64,
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    filter_instance_find_next(
      h_filter_instance_find, dw_information_class, lp_buffer, dw_buffer_size, lp_bytes_returned,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_instance_find_next(
  h_filter_instance_find : UInt64,
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_filter_instance_find)
  ignore(dw_information_class)
  ignore(lp_buffer)
  ignore(dw_buffer_size)
  ignore(lp_bytes_returned)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_instance_get_information(
  h_instance : UInt64,
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    filter_instance_get_information(
      h_instance, dw_information_class, lp_buffer, dw_buffer_size, lp_bytes_returned,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_instance_get_information(
  h_instance : UInt64,
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_instance)
  ignore(dw_information_class)
  ignore(lp_buffer)
  ignore(dw_buffer_size)
  ignore(lp_bytes_returned)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_load(lp_filter_name : Bytes) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lp_filter_name)
  @Win32Runtime.result_from_hresult(
    filter_load(@Win32Runtime.wide_cstr_ptr(lp_filter_name)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_load(lp_filter_name : Bytes) -> Result[Unit, Int32] {
  ignore(lp_filter_name)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_reply_message(
  h_port : UInt64,
  lp_reply_buffer : Bytes,
  dw_reply_buffer_size : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    filter_reply_message(h_port, lp_reply_buffer, dw_reply_buffer_size),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_reply_message(
  h_port : UInt64,
  lp_reply_buffer : Bytes,
  dw_reply_buffer_size : UInt32,
) -> Result[Unit, Int32] {
  ignore(h_port)
  ignore(lp_reply_buffer)
  ignore(dw_reply_buffer_size)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_send_message(
  h_port : UInt64,
  lp_in_buffer : UInt64,
  dw_in_buffer_size : UInt32,
  lp_out_buffer : UInt64,
  dw_out_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    filter_send_message(
      h_port, lp_in_buffer, dw_in_buffer_size, lp_out_buffer, dw_out_buffer_size,
      lp_bytes_returned,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_send_message(
  h_port : UInt64,
  lp_in_buffer : UInt64,
  dw_in_buffer_size : UInt32,
  lp_out_buffer : UInt64,
  dw_out_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_port)
  ignore(lp_in_buffer)
  ignore(dw_in_buffer_size)
  ignore(lp_out_buffer)
  ignore(dw_out_buffer_size)
  ignore(lp_bytes_returned)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_unload(lp_filter_name : Bytes) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lp_filter_name)
  @Win32Runtime.result_from_hresult(
    filter_unload(@Win32Runtime.wide_cstr_ptr(lp_filter_name)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_unload(lp_filter_name : Bytes) -> Result[Unit, Int32] {
  ignore(lp_filter_name)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_volume_find_close(
  h_volume_find : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(filter_volume_find_close(h_volume_find))
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_volume_find_close(
  h_volume_find : UInt64,
) -> Result[Unit, Int32] {
  ignore(h_volume_find)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_volume_find_first(
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
  lp_volume_find : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    filter_volume_find_first(
      dw_information_class, lp_buffer, dw_buffer_size, lp_bytes_returned, lp_volume_find,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_volume_find_first(
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
  lp_volume_find : Bytes,
) -> Result[Unit, Int32] {
  ignore(dw_information_class)
  ignore(lp_buffer)
  ignore(dw_buffer_size)
  ignore(lp_bytes_returned)
  ignore(lp_volume_find)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_volume_find_next(
  h_volume_find : UInt64,
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    filter_volume_find_next(
      h_volume_find, dw_information_class, lp_buffer, dw_buffer_size, lp_bytes_returned,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_volume_find_next(
  h_volume_find : UInt64,
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_volume_find)
  ignore(dw_information_class)
  ignore(lp_buffer)
  ignore(dw_buffer_size)
  ignore(lp_bytes_returned)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_volume_instance_find_close(
  h_volume_instance_find : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    filter_volume_instance_find_close(h_volume_instance_find),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_volume_instance_find_close(
  h_volume_instance_find : UInt64,
) -> Result[Unit, Int32] {
  ignore(h_volume_instance_find)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_volume_instance_find_first(
  lp_volume_name : Bytes,
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
  lp_volume_instance_find : Bytes,
) -> Result[Unit, Int32] {
  defer @Win32Runtime.keep_alive(lp_volume_name)
  @Win32Runtime.result_from_hresult(
    filter_volume_instance_find_first(
      @Win32Runtime.wide_cstr_ptr(lp_volume_name),
      dw_information_class,
      lp_buffer,
      dw_buffer_size,
      lp_bytes_returned,
      lp_volume_instance_find,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_volume_instance_find_first(
  lp_volume_name : Bytes,
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
  lp_volume_instance_find : Bytes,
) -> Result[Unit, Int32] {
  ignore(lp_volume_name)
  ignore(dw_information_class)
  ignore(lp_buffer)
  ignore(dw_buffer_size)
  ignore(lp_bytes_returned)
  ignore(lp_volume_instance_find)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_filter_volume_instance_find_next(
  h_volume_instance_find : UInt64,
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    filter_volume_instance_find_next(
      h_volume_instance_find, dw_information_class, lp_buffer, dw_buffer_size, lp_bytes_returned,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_filter_volume_instance_find_next(
  h_volume_instance_find : UInt64,
  dw_information_class : Int32,
  lp_buffer : UInt64,
  dw_buffer_size : UInt32,
  lp_bytes_returned : Bytes,
) -> Result[Unit, Int32] {
  ignore(h_volume_instance_find)
  ignore(dw_information_class)
  ignore(lp_buffer)
  ignore(dw_buffer_size)
  ignore(lp_bytes_returned)
  Ok(())
}
