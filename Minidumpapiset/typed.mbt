///|
/// Typed helpers over Minidumpapiset sys bindings.
/// Minidump: BOOL → `result_from_bool`.

#cfg(platform="windows")
#deprecated("use `mini_dump_read_dump_stream`")
pub fn read_dump_stream(
  base_of_dump : UInt64,
  stream_number : UInt32,
  dir : Bytes,
  stream_pointer : Bytes,
  stream_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    mini_dump_read_dump_stream_sys(
      base_of_dump,
      stream_number,
      dir,
      stream_pointer,
      stream_size,
    ),
  )
}

#cfg(not(platform="windows"))
#deprecated("use `mini_dump_read_dump_stream`")
pub fn read_dump_stream(
  base_of_dump : UInt64,
  stream_number : UInt32,
  dir : Bytes,
  stream_pointer : Bytes,
  stream_size : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(base_of_dump)
  ignore(stream_number)
  ignore(dir)
  ignore(stream_pointer)
  ignore(stream_size)
  Ok(())
}

#cfg(platform="windows")
#deprecated("use `mini_dump_write_dump`")
pub fn write_dump(
  h_process : UInt64,
  process_id : UInt32,
  h_file : UInt64,
  dump_type : Int32,
  exception_param : UInt64,
  user_stream_param : UInt64,
  callback_param : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    mini_dump_write_dump_sys(
      h_process,
      process_id,
      h_file,
      dump_type,
      exception_param,
      user_stream_param,
      callback_param,
    ),
  )
}

#cfg(not(platform="windows"))
#deprecated("use `mini_dump_write_dump`")
pub fn write_dump(
  h_process : UInt64,
  process_id : UInt32,
  h_file : UInt64,
  dump_type : Int32,
  exception_param : UInt64,
  user_stream_param : UInt64,
  callback_param : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_process)
  ignore(process_id)
  ignore(h_file)
  ignore(dump_type)
  ignore(exception_param)
  ignore(user_stream_param)
  ignore(callback_param)
  Ok(())
}