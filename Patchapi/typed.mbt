///|
/// Typed helpers over Patchapi sys bindings.
/// BOOL → `result_from_bool`.
#cfg(platform="windows")
pub fn try_apply_patch_to_file_a(
  patch_file_name : Bytes,
  old_file_name : Bytes,
  new_file_name : Bytes,
  apply_option_flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(patch_file_name)
  defer @Win32Runtime.keep_alive(old_file_name)
  defer @Win32Runtime.keep_alive(new_file_name)
  @Win32Runtime.result_from_bool(
    apply_patch_to_file_a(
      @Win32Runtime.cstr_ptr(patch_file_name),
      @Win32Runtime.cstr_ptr(old_file_name),
      @Win32Runtime.cstr_ptr(new_file_name),
      apply_option_flags,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_apply_patch_to_file_a(
  patch_file_name : Bytes,
  old_file_name : Bytes,
  new_file_name : Bytes,
  apply_option_flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(patch_file_name)
  ignore(old_file_name)
  ignore(new_file_name)
  ignore(apply_option_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_apply_patch_to_file_by_handles(
  patch_file_handle : UInt64,
  old_file_handle : UInt64,
  new_file_handle : UInt64,
  apply_option_flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    apply_patch_to_file_by_handles(
      patch_file_handle, old_file_handle, new_file_handle, apply_option_flags,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_apply_patch_to_file_by_handles(
  patch_file_handle : UInt64,
  old_file_handle : UInt64,
  new_file_handle : UInt64,
  apply_option_flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(patch_file_handle)
  ignore(old_file_handle)
  ignore(new_file_handle)
  ignore(apply_option_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_apply_patch_to_file_w(
  patch_file_name : Bytes,
  old_file_name : Bytes,
  new_file_name : Bytes,
  apply_option_flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(patch_file_name)
  defer @Win32Runtime.keep_alive(old_file_name)
  defer @Win32Runtime.keep_alive(new_file_name)
  @Win32Runtime.result_from_bool(
    apply_patch_to_file_w(
      @Win32Runtime.wide_cstr_ptr(patch_file_name),
      @Win32Runtime.wide_cstr_ptr(old_file_name),
      @Win32Runtime.wide_cstr_ptr(new_file_name),
      apply_option_flags,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_apply_patch_to_file_w(
  patch_file_name : Bytes,
  old_file_name : Bytes,
  new_file_name : Bytes,
  apply_option_flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(patch_file_name)
  ignore(old_file_name)
  ignore(new_file_name)
  ignore(apply_option_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_test_apply_patch_to_file_a(
  patch_file_name : Bytes,
  old_file_name : Bytes,
  apply_option_flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(patch_file_name)
  defer @Win32Runtime.keep_alive(old_file_name)
  @Win32Runtime.result_from_bool(
    test_apply_patch_to_file_a(
      @Win32Runtime.cstr_ptr(patch_file_name),
      @Win32Runtime.cstr_ptr(old_file_name),
      apply_option_flags,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_test_apply_patch_to_file_a(
  patch_file_name : Bytes,
  old_file_name : Bytes,
  apply_option_flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(patch_file_name)
  ignore(old_file_name)
  ignore(apply_option_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_test_apply_patch_to_file_by_handles(
  patch_file_handle : UInt64,
  old_file_handle : UInt64,
  apply_option_flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    test_apply_patch_to_file_by_handles(
      patch_file_handle, old_file_handle, apply_option_flags,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_test_apply_patch_to_file_by_handles(
  patch_file_handle : UInt64,
  old_file_handle : UInt64,
  apply_option_flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(patch_file_handle)
  ignore(old_file_handle)
  ignore(apply_option_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_test_apply_patch_to_file_w(
  patch_file_name : Bytes,
  old_file_name : Bytes,
  apply_option_flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(patch_file_name)
  defer @Win32Runtime.keep_alive(old_file_name)
  @Win32Runtime.result_from_bool(
    test_apply_patch_to_file_w(
      @Win32Runtime.wide_cstr_ptr(patch_file_name),
      @Win32Runtime.wide_cstr_ptr(old_file_name),
      apply_option_flags,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_test_apply_patch_to_file_w(
  patch_file_name : Bytes,
  old_file_name : Bytes,
  apply_option_flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(patch_file_name)
  ignore(old_file_name)
  ignore(apply_option_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_create_patch_file_w(
  old_file_name : Bytes,
  new_file_name : Bytes,
  patch_file_name : Bytes,
  option_flags : UInt32,
  option_data : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(old_file_name)
  defer @Win32Runtime.keep_alive(new_file_name)
  defer @Win32Runtime.keep_alive(patch_file_name)
  @Win32Runtime.result_from_bool(
    create_patch_file_w(
      @Win32Runtime.wide_cstr_ptr(old_file_name),
      @Win32Runtime.wide_cstr_ptr(new_file_name),
      @Win32Runtime.wide_cstr_ptr(patch_file_name),
      option_flags,
      option_data,
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_create_patch_file_w(
  old_file_name : Bytes,
  new_file_name : Bytes,
  patch_file_name : Bytes,
  option_flags : UInt32,
  option_data : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(old_file_name)
  ignore(new_file_name)
  ignore(patch_file_name)
  ignore(option_flags)
  ignore(option_data)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_extract_patch_header_to_file_w(
  patch_file_name : Bytes,
  patch_header_file_name : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(patch_file_name)
  defer @Win32Runtime.keep_alive(patch_header_file_name)
  @Win32Runtime.result_from_bool(
    extract_patch_header_to_file_w(
      @Win32Runtime.wide_cstr_ptr(patch_file_name),
      @Win32Runtime.wide_cstr_ptr(patch_header_file_name),
    ),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_extract_patch_header_to_file_w(
  patch_file_name : Bytes,
  patch_header_file_name : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(patch_file_name)
  ignore(patch_header_file_name)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_file_patch_signature`")
pub fn try_get_file_patch_signature_w(
  file_name : Bytes,
  option_flags : UInt32,
  option_data : UInt64,
  ignore_range_count : UInt32,
  ignore_range_array : UInt64,
  retain_range_count : UInt32,
  retain_range_array : UInt64,
  signature_buffer_size : UInt32,
  signature_buffer : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(file_name)
  @Win32Runtime.result_from_bool(
    get_file_patch_signature_w(
      @Win32Runtime.wide_cstr_ptr(file_name),
      option_flags,
      option_data,
      ignore_range_count,
      ignore_range_array,
      retain_range_count,
      retain_range_array,
      signature_buffer_size,
      signature_buffer,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_file_patch_signature`")
pub fn try_get_file_patch_signature_w(
  file_name : Bytes,
  option_flags : UInt32,
  option_data : UInt64,
  ignore_range_count : UInt32,
  ignore_range_array : UInt64,
  retain_range_count : UInt32,
  retain_range_array : UInt64,
  signature_buffer_size : UInt32,
  signature_buffer : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(file_name)
  ignore(option_flags)
  ignore(option_data)
  ignore(ignore_range_count)
  ignore(ignore_range_array)
  ignore(retain_range_count)
  ignore(retain_range_array)
  ignore(signature_buffer_size)
  ignore(signature_buffer)
  Ok(())
}
