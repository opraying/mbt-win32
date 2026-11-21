///|
/// Typed helpers over Loadperf sys bindings.
/// DWORD status (`0` = success); wide paths via `wide_cstr_ptr`.

#cfg(platform="windows")
pub fn install_perf_dll(
  computer_name_w_z : Bytes,
  ini_file_w_z : Bytes,
  dw_flags : UInt64,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(computer_name_w_z)
  defer @Win32Runtime.keep_alive(ini_file_w_z)
  let st = install_perf_dll_w(
    @Win32Runtime.wide_cstr_ptr(computer_name_w_z),
    @Win32Runtime.wide_cstr_ptr(ini_file_w_z),
    dw_flags,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn install_perf_dll(
  computer_name_w_z : Bytes,
  ini_file_w_z : Bytes,
  dw_flags : UInt64,
) -> Result[Unit, UInt32] {
  ignore(computer_name_w_z)
  ignore(ini_file_w_z)
  ignore(dw_flags)
  Ok(())
}

#cfg(platform="windows")
pub fn load_perf_counter_text_strings(
  command_line_w_z : Bytes,
  quiet : Bool,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(command_line_w_z)
  let st = load_perf_counter_text_strings_w(
    @Win32Runtime.wide_cstr_ptr(command_line_w_z),
    if quiet { 1 } else { 0 },
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn load_perf_counter_text_strings(
  command_line_w_z : Bytes,
  quiet : Bool,
) -> Result[Unit, UInt32] {
  ignore(command_line_w_z)
  ignore(quiet)
  Ok(())
}

#cfg(platform="windows")
pub fn unload_perf_counter_text_strings(
  command_line_w_z : Bytes,
  quiet : Bool,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(command_line_w_z)
  let st = unload_perf_counter_text_strings_w(
    @Win32Runtime.wide_cstr_ptr(command_line_w_z),
    if quiet { 1 } else { 0 },
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn unload_perf_counter_text_strings(
  command_line_w_z : Bytes,
  quiet : Bool,
) -> Result[Unit, UInt32] {
  ignore(command_line_w_z)
  ignore(quiet)
  Ok(())
}

///| Deepen additions

#cfg(platform="windows")
pub fn backup_perf_registry_to_file(
  file_name_w_z : Bytes,
  comment_w_z : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(file_name_w_z)
  defer @Win32Runtime.keep_alive(comment_w_z)
  let st = backup_perf_registry_to_file_w(
    @Win32Runtime.wide_cstr_ptr(file_name_w_z),
    @Win32Runtime.wide_cstr_ptr(comment_w_z),
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn backup_perf_registry_to_file(
  file_name_w_z : Bytes,
  comment_w_z : Bytes,
) -> Result[Unit, UInt32] {
  ignore(file_name_w_z)
  ignore(comment_w_z)
  Ok(())
}

#cfg(platform="windows")
pub fn restore_perf_registry_from_file(
  file_name_w_z : Bytes,
  lang_id_w_z : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(file_name_w_z)
  defer @Win32Runtime.keep_alive(lang_id_w_z)
  let st = restore_perf_registry_from_file_w(
    @Win32Runtime.wide_cstr_ptr(file_name_w_z),
    @Win32Runtime.wide_cstr_ptr(lang_id_w_z),
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn restore_perf_registry_from_file(
  file_name_w_z : Bytes,
  lang_id_w_z : Bytes,
) -> Result[Unit, UInt32] {
  ignore(file_name_w_z)
  ignore(lang_id_w_z)
  Ok(())
}

#cfg(platform="windows")
pub fn set_service_as_trusted(
  reserved_w_z : Bytes,
  service_name_w_z : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(reserved_w_z)
  defer @Win32Runtime.keep_alive(service_name_w_z)
  let st = set_service_as_trusted_w(
    @Win32Runtime.wide_cstr_ptr(reserved_w_z),
    @Win32Runtime.wide_cstr_ptr(service_name_w_z),
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn set_service_as_trusted(
  reserved_w_z : Bytes,
  service_name_w_z : Bytes,
) -> Result[Unit, UInt32] {
  ignore(reserved_w_z)
  ignore(service_name_w_z)
  Ok(())
}

#cfg(platform="windows")
pub fn update_perf_name_files(
  new_ctr_file_w_z : Bytes,
  new_hlp_file_w_z : Bytes,
  language_id_w_z : Bytes,
  dw_modes : UInt64,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(new_ctr_file_w_z)
  defer @Win32Runtime.keep_alive(new_hlp_file_w_z)
  defer @Win32Runtime.keep_alive(language_id_w_z)
  let st = update_perf_name_files_w(
    @Win32Runtime.wide_cstr_ptr(new_ctr_file_w_z),
    @Win32Runtime.wide_cstr_ptr(new_hlp_file_w_z),
    @Win32Runtime.wide_cstr_ptr(language_id_w_z),
    dw_modes,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn update_perf_name_files(
  new_ctr_file_w_z : Bytes,
  new_hlp_file_w_z : Bytes,
  language_id_w_z : Bytes,
  dw_modes : UInt64,
) -> Result[Unit, UInt32] {
  ignore(new_ctr_file_w_z)
  ignore(new_hlp_file_w_z)
  ignore(language_id_w_z)
  ignore(dw_modes)
  Ok(())
}

#cfg(platform="windows")
pub fn install_perf_dll_a_raw(
  computer_name_z : Bytes,
  ini_file_z : Bytes,
  dw_flags : UInt64,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(computer_name_z)
  defer @Win32Runtime.keep_alive(ini_file_z)
  let st = install_perf_dll_a(
    @Win32Runtime.cstr_ptr(computer_name_z),
    @Win32Runtime.cstr_ptr(ini_file_z),
    dw_flags,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn install_perf_dll_a_raw(
  computer_name_z : Bytes,
  ini_file_z : Bytes,
  dw_flags : UInt64,
) -> Result[Unit, UInt32] {
  ignore(computer_name_z)
  ignore(ini_file_z)
  ignore(dw_flags)
  Ok(())
}

#cfg(platform="windows")
pub fn load_perf_counter_text_strings_a_raw(
  command_line_z : Bytes,
  quiet : Bool,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(command_line_z)
  let st = load_perf_counter_text_strings_a(
    @Win32Runtime.cstr_ptr(command_line_z),
    if quiet { 1 } else { 0 },
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn load_perf_counter_text_strings_a_raw(
  command_line_z : Bytes,
  quiet : Bool,
) -> Result[Unit, UInt32] {
  ignore(command_line_z)
  ignore(quiet)
  Ok(())
}

#cfg(platform="windows")
pub fn unload_perf_counter_text_strings_a_raw(
  command_line_z : Bytes,
  quiet : Bool,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(command_line_z)
  let st = unload_perf_counter_text_strings_a(
    @Win32Runtime.cstr_ptr(command_line_z),
    if quiet { 1 } else { 0 },
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn unload_perf_counter_text_strings_a_raw(
  command_line_z : Bytes,
  quiet : Bool,
) -> Result[Unit, UInt32] {
  ignore(command_line_z)
  ignore(quiet)
  Ok(())
}

#cfg(platform="windows")
pub fn update_perf_name_files_a_raw(
  new_ctr_file_z : Bytes,
  new_hlp_file_z : Bytes,
  language_id_z : Bytes,
  dw_modes : UInt64,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(new_ctr_file_z)
  defer @Win32Runtime.keep_alive(new_hlp_file_z)
  defer @Win32Runtime.keep_alive(language_id_z)
  let st = update_perf_name_files_a(
    @Win32Runtime.cstr_ptr(new_ctr_file_z),
    @Win32Runtime.cstr_ptr(new_hlp_file_z),
    @Win32Runtime.cstr_ptr(language_id_z),
    dw_modes,
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn update_perf_name_files_a_raw(
  new_ctr_file_z : Bytes,
  new_hlp_file_z : Bytes,
  language_id_z : Bytes,
  dw_modes : UInt64,
) -> Result[Unit, UInt32] {
  ignore(new_ctr_file_z)
  ignore(new_hlp_file_z)
  ignore(language_id_z)
  ignore(dw_modes)
  Ok(())
}

#cfg(platform="windows")
pub fn set_service_as_trusted_a_raw(
  reserved_z : Bytes,
  service_name_z : Bytes,
) -> Result[Unit, UInt32] {
  defer @Win32Runtime.keep_alive(reserved_z)
  defer @Win32Runtime.keep_alive(service_name_z)
  let st = set_service_as_trusted_a(
    @Win32Runtime.cstr_ptr(reserved_z),
    @Win32Runtime.cstr_ptr(service_name_z),
  )
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn set_service_as_trusted_a_raw(
  reserved_z : Bytes,
  service_name_z : Bytes,
) -> Result[Unit, UInt32] {
  ignore(reserved_z)
  ignore(service_name_z)
  Ok(())
}
