///|
/// Typed helpers over Wininet sys bindings.
#cfg(platform="windows")
#deprecated("use `internet_check_connection`")
pub fn check_connection_a(
  lpsz_url : Bytes,
  dw_flags : UInt32,
  dw_reserved : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lpsz_url)
  @Win32Runtime.result_from_bool(
    internet_check_connection_a(
      @Win32Runtime.cstr_ptr(lpsz_url),
      dw_flags,
      dw_reserved,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `internet_check_connection`")
pub fn check_connection_a(
  lpsz_url : Bytes,
  dw_flags : UInt32,
  dw_reserved : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lpsz_url)
  ignore(dw_flags)
  ignore(dw_reserved)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `internet_close_handle`")
pub fn close_handle(
  h_internet : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(internet_close_handle_sys(h_internet))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `internet_close_handle`")
pub fn close_handle(
  h_internet : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_internet)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn connect_a(
  h_internet : UInt64,
  lpsz_server_name : Bytes,
  n_server_port : UInt16,
  lpsz_user_name : Bytes,
  lpsz_password : Bytes,
  dw_service : UInt32,
  dw_flags : UInt32,
  dw_context : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lpsz_server_name)
  defer @Win32Runtime.keep_alive(lpsz_user_name)
  defer @Win32Runtime.keep_alive(lpsz_password)
  @Win32Runtime.result_from_handle(
    internet_connect_a(
      h_internet,
      @Win32Runtime.cstr_ptr(lpsz_server_name),
      n_server_port,
      @Win32Runtime.cstr_ptr(lpsz_user_name),
      @Win32Runtime.cstr_ptr(lpsz_password),
      dw_service,
      dw_flags,
      dw_context,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn connect_a(
  h_internet : UInt64,
  lpsz_server_name : Bytes,
  n_server_port : UInt16,
  lpsz_user_name : Bytes,
  lpsz_password : Bytes,
  dw_service : UInt32,
  dw_flags : UInt32,
  dw_context : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(h_internet)
  ignore(lpsz_server_name)
  ignore(n_server_port)
  ignore(lpsz_user_name)
  ignore(lpsz_password)
  ignore(dw_service)
  ignore(dw_flags)
  ignore(dw_context)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn connect_w(
  h_internet : UInt64,
  lpsz_server_name : Bytes,
  n_server_port : UInt16,
  lpsz_user_name : Bytes,
  lpsz_password : Bytes,
  dw_service : UInt32,
  dw_flags : UInt32,
  dw_context : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lpsz_server_name)
  defer @Win32Runtime.keep_alive(lpsz_user_name)
  defer @Win32Runtime.keep_alive(lpsz_password)
  @Win32Runtime.result_from_handle(
    internet_connect_w(
      h_internet,
      @Win32Runtime.wide_cstr_ptr(lpsz_server_name),
      n_server_port,
      @Win32Runtime.wide_cstr_ptr(lpsz_user_name),
      @Win32Runtime.wide_cstr_ptr(lpsz_password),
      dw_service,
      dw_flags,
      dw_context,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn connect_w(
  h_internet : UInt64,
  lpsz_server_name : Bytes,
  n_server_port : UInt16,
  lpsz_user_name : Bytes,
  lpsz_password : Bytes,
  dw_service : UInt32,
  dw_flags : UInt32,
  dw_context : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(h_internet)
  ignore(lpsz_server_name)
  ignore(n_server_port)
  ignore(lpsz_user_name)
  ignore(lpsz_password)
  ignore(dw_service)
  ignore(dw_flags)
  ignore(dw_context)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn get_last_response_info_a(
  lpdw_error : Bytes,
  lpsz_buffer : Bytes,
  lpdw_buffer_length : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lpsz_buffer)
  @Win32Runtime.result_from_bool(
    internet_get_last_response_info_a(
      lpdw_error,
      @Win32Runtime.bytes_ptr(lpsz_buffer),
      lpdw_buffer_length,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_last_response_info_a(
  lpdw_error : Bytes,
  lpsz_buffer : Bytes,
  lpdw_buffer_length : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(lpdw_error)
  ignore(lpsz_buffer)
  ignore(lpdw_buffer_length)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn open_a(
  lpsz_agent : Bytes,
  dw_access_type : UInt32,
  lpsz_proxy : Bytes,
  lpsz_proxy_bypass : Bytes,
  dw_flags : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lpsz_agent)
  defer @Win32Runtime.keep_alive(lpsz_proxy)
  defer @Win32Runtime.keep_alive(lpsz_proxy_bypass)
  @Win32Runtime.result_from_handle(
    internet_open_a(
      @Win32Runtime.cstr_ptr(lpsz_agent),
      dw_access_type,
      @Win32Runtime.cstr_ptr(lpsz_proxy),
      @Win32Runtime.cstr_ptr(lpsz_proxy_bypass),
      dw_flags,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn open_a(
  lpsz_agent : Bytes,
  dw_access_type : UInt32,
  lpsz_proxy : Bytes,
  lpsz_proxy_bypass : Bytes,
  dw_flags : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lpsz_agent)
  ignore(dw_access_type)
  ignore(lpsz_proxy)
  ignore(lpsz_proxy_bypass)
  ignore(dw_flags)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn open_url_a(
  h_internet : UInt64,
  lpsz_url : Bytes,
  lpsz_headers : Bytes,
  dw_headers_length : UInt32,
  dw_flags : UInt32,
  dw_context : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lpsz_url)
  defer @Win32Runtime.keep_alive(lpsz_headers)
  @Win32Runtime.result_from_handle(
    internet_open_url_a(
      h_internet,
      @Win32Runtime.cstr_ptr(lpsz_url),
      @Win32Runtime.cstr_ptr(lpsz_headers),
      dw_headers_length,
      dw_flags,
      dw_context,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn open_url_a(
  h_internet : UInt64,
  lpsz_url : Bytes,
  lpsz_headers : Bytes,
  dw_headers_length : UInt32,
  dw_flags : UInt32,
  dw_context : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(h_internet)
  ignore(lpsz_url)
  ignore(lpsz_headers)
  ignore(dw_headers_length)
  ignore(dw_flags)
  ignore(dw_context)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn open_url_w(
  h_internet : UInt64,
  lpsz_url : Bytes,
  lpsz_headers : Bytes,
  dw_headers_length : UInt32,
  dw_flags : UInt32,
  dw_context : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lpsz_url)
  defer @Win32Runtime.keep_alive(lpsz_headers)
  @Win32Runtime.result_from_handle(
    internet_open_url_w(
      h_internet,
      @Win32Runtime.wide_cstr_ptr(lpsz_url),
      @Win32Runtime.wide_cstr_ptr(lpsz_headers),
      dw_headers_length,
      dw_flags,
      dw_context,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn open_url_w(
  h_internet : UInt64,
  lpsz_url : Bytes,
  lpsz_headers : Bytes,
  dw_headers_length : UInt32,
  dw_flags : UInt32,
  dw_context : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(h_internet)
  ignore(lpsz_url)
  ignore(lpsz_headers)
  ignore(dw_headers_length)
  ignore(dw_flags)
  ignore(dw_context)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn open_w(
  lpsz_agent : Bytes,
  dw_access_type : UInt32,
  lpsz_proxy : Bytes,
  lpsz_proxy_bypass : Bytes,
  dw_flags : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lpsz_agent)
  defer @Win32Runtime.keep_alive(lpsz_proxy)
  defer @Win32Runtime.keep_alive(lpsz_proxy_bypass)
  @Win32Runtime.result_from_handle(
    internet_open_w(
      @Win32Runtime.wide_cstr_ptr(lpsz_agent),
      dw_access_type,
      @Win32Runtime.wide_cstr_ptr(lpsz_proxy),
      @Win32Runtime.wide_cstr_ptr(lpsz_proxy_bypass),
      dw_flags,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn open_w(
  lpsz_agent : Bytes,
  dw_access_type : UInt32,
  lpsz_proxy : Bytes,
  lpsz_proxy_bypass : Bytes,
  dw_flags : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(lpsz_agent)
  ignore(dw_access_type)
  ignore(lpsz_proxy)
  ignore(lpsz_proxy_bypass)
  ignore(dw_flags)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `internet_query_option`")
pub fn query_option_a(
  h_internet : UInt64,
  dw_option : UInt32,
  lp_buffer : Bytes,
  lpdw_buffer_length : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_buffer)
  @Win32Runtime.result_from_bool(
    internet_query_option_a(
      h_internet,
      dw_option,
      @Win32Runtime.bytes_ptr(lp_buffer),
      lpdw_buffer_length,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `internet_query_option`")
pub fn query_option_a(
  h_internet : UInt64,
  dw_option : UInt32,
  lp_buffer : Bytes,
  lpdw_buffer_length : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_internet)
  ignore(dw_option)
  ignore(lp_buffer)
  ignore(lpdw_buffer_length)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `internet_read_file`")
pub fn read_file(
  h_file : UInt64,
  lp_buffer : UInt64,
  dw_number_of_bytes_to_read : UInt32,
  lpdw_number_of_bytes_read : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    internet_read_file_sys(
      h_file, lp_buffer, dw_number_of_bytes_to_read, lpdw_number_of_bytes_read,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `internet_read_file`")
pub fn read_file(
  h_file : UInt64,
  lp_buffer : UInt64,
  dw_number_of_bytes_to_read : UInt32,
  lpdw_number_of_bytes_read : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_file)
  ignore(lp_buffer)
  ignore(dw_number_of_bytes_to_read)
  ignore(lpdw_number_of_bytes_read)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `internet_set_option`")
pub fn set_option_a(
  h_internet : UInt64,
  dw_option : UInt32,
  lp_buffer : Bytes,
  dw_buffer_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(lp_buffer)
  @Win32Runtime.result_from_bool(
    internet_set_option_a(
      h_internet,
      dw_option,
      @Win32Runtime.bytes_ptr(lp_buffer),
      dw_buffer_length,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `internet_set_option`")
pub fn set_option_a(
  h_internet : UInt64,
  dw_option : UInt32,
  lp_buffer : Bytes,
  dw_buffer_length : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_internet)
  ignore(dw_option)
  ignore(lp_buffer)
  ignore(dw_buffer_length)
  Ok(())
}
