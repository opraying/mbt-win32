///|
/// Typed helpers over Txfw32 sys bindings.
/// BOOL → `result_from_bool`.
#cfg(platform="windows")
#deprecated("use `txf_log_create_file_read_context`")
pub fn log_create_file_read_context(
  log_path : UInt64,
  beginning_lsn : UInt64,
  ending_lsn : UInt64,
  txf_file_id : Bytes,
  txf_log_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    txf_log_create_file_read_context_sys(
      log_path, beginning_lsn, ending_lsn, txf_file_id, txf_log_context,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `txf_log_create_file_read_context`")
pub fn log_create_file_read_context(
  log_path : UInt64,
  beginning_lsn : UInt64,
  ending_lsn : UInt64,
  txf_file_id : Bytes,
  txf_log_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(log_path)
  ignore(beginning_lsn)
  ignore(ending_lsn)
  ignore(txf_file_id)
  ignore(txf_log_context)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn log_create_range_read_context(
  log_path : UInt64,
  beginning_lsn : UInt64,
  ending_lsn : UInt64,
  beginning_virtual_clock : Bytes,
  ending_virtual_clock : Bytes,
  record_type_mask : UInt32,
  txf_log_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    txf_log_create_range_read_context_sys(
      log_path, beginning_lsn, ending_lsn, beginning_virtual_clock, ending_virtual_clock,
      record_type_mask, txf_log_context,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn log_create_range_read_context(
  log_path : UInt64,
  beginning_lsn : UInt64,
  ending_lsn : UInt64,
  beginning_virtual_clock : Bytes,
  ending_virtual_clock : Bytes,
  record_type_mask : UInt32,
  txf_log_context : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(log_path)
  ignore(beginning_lsn)
  ignore(ending_lsn)
  ignore(beginning_virtual_clock)
  ignore(ending_virtual_clock)
  ignore(record_type_mask)
  ignore(txf_log_context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `txf_log_destroy_read_context`")
pub fn log_destroy_read_context(
  txf_log_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    txf_log_destroy_read_context_sys(txf_log_context),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `txf_log_destroy_read_context`")
pub fn log_destroy_read_context(
  txf_log_context : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(txf_log_context)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `txf_log_read_records`")
pub fn log_read_records(
  txf_log_context : UInt64,
  buffer_length : UInt32,
  buffer : UInt64,
  bytes_used : Bytes,
  record_count : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    txf_log_read_records_sys(
      txf_log_context, buffer_length, buffer, bytes_used, record_count,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `txf_log_read_records`")
pub fn log_read_records(
  txf_log_context : UInt64,
  buffer_length : UInt32,
  buffer : UInt64,
  bytes_used : Bytes,
  record_count : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(txf_log_context)
  ignore(buffer_length)
  ignore(buffer)
  ignore(bytes_used)
  ignore(record_count)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `txf_log_record_get_file_name`")
pub fn log_record_get_file_name(
  record_buffer : UInt64,
  record_buffer_length_in_bytes : UInt32,
  name_buffer : UInt64,
  name_buffer_length_in_bytes : Bytes,
  txf_id : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    txf_log_record_get_file_name_sys(
      record_buffer, record_buffer_length_in_bytes, name_buffer, name_buffer_length_in_bytes,
      txf_id,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `txf_log_record_get_file_name`")
pub fn log_record_get_file_name(
  record_buffer : UInt64,
  record_buffer_length_in_bytes : UInt32,
  name_buffer : UInt64,
  name_buffer_length_in_bytes : Bytes,
  txf_id : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(record_buffer)
  ignore(record_buffer_length_in_bytes)
  ignore(name_buffer)
  ignore(name_buffer_length_in_bytes)
  ignore(txf_id)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `txf_log_record_get_generic_type`")
pub fn log_record_get_generic_type(
  record_buffer : UInt64,
  record_buffer_length_in_bytes : UInt32,
  generic_type : Bytes,
  virtual_clock : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    txf_log_record_get_generic_type_sys(
      record_buffer, record_buffer_length_in_bytes, generic_type, virtual_clock,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `txf_log_record_get_generic_type`")
pub fn log_record_get_generic_type(
  record_buffer : UInt64,
  record_buffer_length_in_bytes : UInt32,
  generic_type : Bytes,
  virtual_clock : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(record_buffer)
  ignore(record_buffer_length_in_bytes)
  ignore(generic_type)
  ignore(virtual_clock)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `txf_read_metadata_info`")
pub fn read_metadata_info(
  file_handle : UInt64,
  txf_file_id : Bytes,
  last_lsn : Bytes,
  transaction_state : Bytes,
  locking_transaction : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    txf_read_metadata_info_sys(
      file_handle, txf_file_id, last_lsn, transaction_state, locking_transaction,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `txf_read_metadata_info`")
pub fn read_metadata_info(
  file_handle : UInt64,
  txf_file_id : Bytes,
  last_lsn : Bytes,
  transaction_state : Bytes,
  locking_transaction : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(file_handle)
  ignore(txf_file_id)
  ignore(last_lsn)
  ignore(transaction_state)
  ignore(locking_transaction)
  Ok(())
}
