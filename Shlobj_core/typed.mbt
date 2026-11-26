///|
/// Typed helpers over Shlobj_core sys bindings.
/// BOOL → `result_from_bool`; folder-path HRESULT → `result_from_hresult`; create-dir status → `Result`.
#cfg(platform="windows")
pub fn free_pidl(pidl : UInt64) -> Unit {
  il_free(pidl)
}

///|
#cfg(not(platform="windows"))
pub fn free_pidl(pidl : UInt64) -> Unit {
  ignore(pidl)
  ()
}

///|
#cfg(platform="windows")
pub fn get_size(pidl : UInt64) -> UInt32 {
  il_get_size(pidl)
}

///|
#cfg(not(platform="windows"))
pub fn get_size(pidl : UInt64) -> UInt32 {
  ignore(pidl)
  0U
}

///|
#cfg(platform="windows")
pub fn is_equal(pidl1 : Bytes, pidl2 : Bytes) -> Bool {
  @Win32Runtime.bool_from_win32(il_is_equal(pidl1, pidl2))
}

///|
#cfg(not(platform="windows"))
pub fn is_equal(pidl1 : Bytes, pidl2 : Bytes) -> Bool {
  ignore(pidl1)
  ignore(pidl2)
  false
}

///|
#cfg(platform="windows")
pub fn check_is_net_drive(i_drive : Int32) -> Bool {
  @Win32Runtime.bool_from_win32(is_net_drive(i_drive))
}

///|
#cfg(not(platform="windows"))
pub fn check_is_net_drive(i_drive : Int32) -> Bool {
  ignore(i_drive)
  false
}

///|
#cfg(platform="windows")
pub fn check_is_user_an_admin() -> Bool {
  @Win32Runtime.bool_from_win32(is_user_an_admin())
}

///|
#cfg(not(platform="windows"))
pub fn check_is_user_an_admin() -> Bool {
  false
}

///|
#cfg(platform="windows")
pub fn check_path_is_exe(psz_path : UInt64) -> Bool {
  @Win32Runtime.bool_from_win32(path_is_exe(psz_path))
}

///|
#cfg(not(platform="windows"))
pub fn check_path_is_exe(psz_path : UInt64) -> Bool {
  ignore(psz_path)
  false
}

///|
#cfg(platform="windows")
pub fn drive_type(i_drive : Int32, f_ok_to_hit_net : Int32) -> Int32 {
  real_drive_type(i_drive, f_ok_to_hit_net)
}

///|
#cfg(not(platform="windows"))
pub fn drive_type(i_drive : Int32, f_ok_to_hit_net : Int32) -> Int32 {
  ignore(i_drive)
  ignore(f_ok_to_hit_net)
  0
}

///|
#cfg(platform="windows")
pub fn prompt_restart(
  hwnd : UInt64,
  psz_prompt : UInt64,
  dw_return : UInt32,
) -> Int32 {
  restart_dialog(hwnd, psz_prompt, dw_return)
}

///|
#cfg(not(platform="windows"))
pub fn prompt_restart(
  hwnd : UInt64,
  psz_prompt : UInt64,
  dw_return : UInt32,
) -> Int32 {
  ignore(hwnd)
  ignore(psz_prompt)
  ignore(dw_return)
  0
}

///|
#cfg(platform="windows")
pub fn prompt_restart_ex(
  hwnd : UInt64,
  psz_prompt : UInt64,
  dw_return : UInt32,
  dw_reason_code : UInt32,
) -> Int32 {
  restart_dialog_ex(hwnd, psz_prompt, dw_return, dw_reason_code)
}

///|
#cfg(not(platform="windows"))
pub fn prompt_restart_ex(
  hwnd : UInt64,
  psz_prompt : UInt64,
  dw_return : UInt32,
  dw_reason_code : UInt32,
) -> Int32 {
  ignore(hwnd)
  ignore(psz_prompt)
  ignore(dw_return)
  ignore(dw_reason_code)
  0
}

///|
#cfg(platform="windows")
pub fn alloc(cb : UInt64) -> UInt64 {
  sh_alloc(cb)
}

///|
#cfg(not(platform="windows"))
pub fn alloc(cb : UInt64) -> UInt64 {
  ignore(cb)
  0UL
}

///|
#cfg(platform="windows")
pub fn change_notify(
  w_event_id : Int32,
  u_flags : UInt32,
  dw_item1 : UInt64,
  dw_item2 : UInt64,
) -> Unit {
  sh_change_notify(w_event_id, u_flags, dw_item1, dw_item2)
}

///|
#cfg(not(platform="windows"))
pub fn change_notify(
  w_event_id : Int32,
  u_flags : UInt32,
  dw_item1 : UInt64,
  dw_item2 : UInt64,
) -> Unit {
  ignore(w_event_id)
  ignore(u_flags)
  ignore(dw_item1)
  ignore(dw_item2)
  ()
}

///|
#cfg(platform="windows")
pub fn change_notify_deregister(
  ul_id : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(sh_change_notify_deregister(ul_id))
}

///|
#cfg(not(platform="windows"))
pub fn change_notify_deregister(
  ul_id : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(ul_id)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_directory(
  hwnd : UInt64,
  psz_path : UInt64,
) -> Result[Unit, Int32] {
  let st = sh_create_directory_sys(hwnd, psz_path)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn create_directory(
  hwnd : UInt64,
  psz_path : UInt64,
) -> Result[Unit, Int32] {
  ignore(hwnd)
  ignore(psz_path)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_directory_ex_a(
  hwnd : UInt64,
  psz_path : UInt64,
  psa : UInt64,
) -> Result[Unit, Int32] {
  let st = sh_create_directory_ex_a(hwnd, psz_path, psa)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn create_directory_ex_a(
  hwnd : UInt64,
  psz_path : UInt64,
  psa : UInt64,
) -> Result[Unit, Int32] {
  ignore(hwnd)
  ignore(psz_path)
  ignore(psa)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn create_directory_ex_w(
  hwnd : UInt64,
  psz_path : UInt64,
  psa : UInt64,
) -> Result[Unit, Int32] {
  let st = sh_create_directory_ex_w(hwnd, psz_path, psa)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn create_directory_ex_w(
  hwnd : UInt64,
  psz_path : UInt64,
  psa : UInt64,
) -> Result[Unit, Int32] {
  ignore(hwnd)
  ignore(psz_path)
  ignore(psa)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn flush_sf_cache() -> Unit {
  sh_flush_sf_cache()
}

///|
#cfg(not(platform="windows"))
pub fn flush_sf_cache() -> Unit {
  ()
}

///|
#cfg(platform="windows")
pub fn free_mem(pv : UInt64) -> Unit {
  sh_free(pv)
}

///|
#cfg(not(platform="windows"))
pub fn free_mem(pv : UInt64) -> Unit {
  ignore(pv)
  ()
}

///|
#cfg(platform="windows")
#deprecated("use `sh_get_folder_path`")
pub fn get_folder_path_a(
  hwnd : UInt64,
  csidl : Int32,
  h_token : UInt64,
  dw_flags : UInt32,
  psz_path : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    sh_get_folder_path_a(hwnd, csidl, h_token, dw_flags, psz_path),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `sh_get_folder_path`")
pub fn get_folder_path_a(
  hwnd : UInt64,
  csidl : Int32,
  h_token : UInt64,
  dw_flags : UInt32,
  psz_path : UInt64,
) -> Result[Unit, Int32] {
  ignore(hwnd)
  ignore(csidl)
  ignore(h_token)
  ignore(dw_flags)
  ignore(psz_path)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `sh_get_folder_path`")
pub fn get_folder_path_w(
  hwnd : UInt64,
  csidl : Int32,
  h_token : UInt64,
  dw_flags : UInt32,
  psz_path : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    sh_get_folder_path_w(hwnd, csidl, h_token, dw_flags, psz_path),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `sh_get_folder_path`")
pub fn get_folder_path_w(
  hwnd : UInt64,
  csidl : Int32,
  h_token : UInt64,
  dw_flags : UInt32,
  psz_path : UInt64,
) -> Result[Unit, Int32] {
  ignore(hwnd)
  ignore(csidl)
  ignore(h_token)
  ignore(dw_flags)
  ignore(psz_path)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `sh_get_special_folder_path`")
pub fn get_special_folder_path_a(
  hwnd : UInt64,
  psz_path : UInt64,
  csidl : Int32,
  f_create : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    sh_get_special_folder_path_a(hwnd, psz_path, csidl, f_create),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `sh_get_special_folder_path`")
pub fn get_special_folder_path_a(
  hwnd : UInt64,
  psz_path : UInt64,
  csidl : Int32,
  f_create : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hwnd)
  ignore(psz_path)
  ignore(csidl)
  ignore(f_create)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `sh_get_special_folder_path`")
pub fn get_special_folder_path_w(
  hwnd : UInt64,
  psz_path : UInt64,
  csidl : Int32,
  f_create : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    sh_get_special_folder_path_w(hwnd, psz_path, csidl, f_create),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `sh_get_special_folder_path`")
pub fn get_special_folder_path_w(
  hwnd : UInt64,
  psz_path : UInt64,
  csidl : Int32,
  f_create : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(hwnd)
  ignore(psz_path)
  ignore(csidl)
  ignore(f_create)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn restricted(rest : Int32) -> UInt32 {
  sh_restricted(rest)
}

///|
#cfg(not(platform="windows"))
pub fn restricted(rest : Int32) -> UInt32 {
  ignore(rest)
  0U
}

///|
/// `SHGetKnownFolderPath(folder_id, flags, NULL)` → owned `String`
/// (the shell-allocated buffer is released with `CoTaskMemFree`).
/// Use the `@Knownfolders.folderid_*` GUIDs; `flags` is `KNOWN_FOLDER_FLAG` (default 0).
#cfg(platform="windows")
pub fn known_folder_path(
  folder_id : @Win32Runtime.Guid,
  flags~ : UInt32 = 0U,
) -> String raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  let hr = sh_get_known_folder_path(
    folder_id.to_bytes(),
    flags,
    @Win32Runtime.null_ptr(),
    out,
  )
  // SHGetKnownFolderPath requires CoTaskMemFree on the out-param even on failure.
  let s = @Combaseapi.take_co_task_wstr(@Win32Runtime.read_u64_le(out, 0))
  @Win32Runtime.check_hresult(hr)
  s
}

///|
#cfg(not(platform="windows"))
pub fn known_folder_path(
  folder_id : @Win32Runtime.Guid,
  flags~ : UInt32 = 0U,
) -> String raise @Win32Runtime.Win32Failure {
  ignore(folder_id)
  ignore(flags)
  ignore(@Combaseapi.WIN32_PACKAGE)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}
