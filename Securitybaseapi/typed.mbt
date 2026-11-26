///|
/// Typed helpers over Securitybaseapi sys bindings.
#cfg(platform="windows")
pub fn try_are_all_accesses_granted(
  granted_access : UInt32,
  desired_access : UInt32,
) -> Bool {
  @Win32Runtime.bool_from_win32(
    are_all_accesses_granted(granted_access, desired_access),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_are_all_accesses_granted(
  granted_access : UInt32,
  desired_access : UInt32,
) -> Bool {
  ignore(granted_access)
  ignore(desired_access)
  false
}

///|
#cfg(platform="windows")
pub fn try_are_any_accesses_granted(
  granted_access : UInt32,
  desired_access : UInt32,
) -> Bool {
  @Win32Runtime.bool_from_win32(
    are_any_accesses_granted(granted_access, desired_access),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_are_any_accesses_granted(
  granted_access : UInt32,
  desired_access : UInt32,
) -> Bool {
  ignore(granted_access)
  ignore(desired_access)
  false
}

///|
#cfg(platform="windows")
pub fn try_free_sid(p_sid : UInt64) -> UInt64 {
  free_sid(p_sid)
}

///|
#cfg(not(platform="windows"))
pub fn try_free_sid(p_sid : UInt64) -> UInt64 {
  ignore(p_sid)
  0UL
}

///|
#cfg(platform="windows")
pub fn try_get_length_sid(p_sid : UInt64) -> UInt32 {
  get_length_sid(p_sid)
}

///|
#cfg(not(platform="windows"))
pub fn try_get_length_sid(p_sid : UInt64) -> UInt32 {
  ignore(p_sid)
  0U
}

///|
#cfg(platform="windows")
pub fn try_get_sid_length_required(n_sub_authority_count : Byte) -> UInt32 {
  get_sid_length_required(n_sub_authority_count)
}

///|
#cfg(not(platform="windows"))
pub fn try_get_sid_length_required(n_sub_authority_count : Byte) -> UInt32 {
  ignore(n_sub_authority_count)
  0U
}

///|
#cfg(platform="windows")
#deprecated("use `impersonate_logged_on_user`")
pub fn try_impersonate_logged_on_user(
  h_token : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(impersonate_logged_on_user_sys(h_token))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `impersonate_logged_on_user`")
pub fn try_impersonate_logged_on_user(
  h_token : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(h_token)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `impersonate_self`")
pub fn try_impersonate_self(
  impersonation_level : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(impersonate_self_sys(impersonation_level))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `impersonate_self`")
pub fn try_impersonate_self(
  impersonation_level : Int32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(impersonation_level)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_is_token_restricted(token_handle : UInt64) -> Bool {
  @Win32Runtime.bool_from_win32(is_token_restricted(token_handle))
}

///|
#cfg(not(platform="windows"))
pub fn try_is_token_restricted(token_handle : UInt64) -> Bool {
  ignore(token_handle)
  false
}

///|
#cfg(platform="windows")
pub fn try_is_valid_acl(p_acl : Bytes) -> Bool {
  @Win32Runtime.bool_from_win32(is_valid_acl(p_acl))
}

///|
#cfg(not(platform="windows"))
pub fn try_is_valid_acl(p_acl : Bytes) -> Bool {
  ignore(p_acl)
  false
}

///|
#cfg(platform="windows")
pub fn try_is_valid_security_descriptor(p_security_descriptor : UInt64) -> Bool {
  @Win32Runtime.bool_from_win32(
    is_valid_security_descriptor(p_security_descriptor),
  )
}

///|
#cfg(not(platform="windows"))
pub fn try_is_valid_security_descriptor(p_security_descriptor : UInt64) -> Bool {
  ignore(p_security_descriptor)
  false
}

///|
#cfg(platform="windows")
pub fn try_is_valid_sid(p_sid : UInt64) -> Bool {
  @Win32Runtime.bool_from_win32(is_valid_sid(p_sid))
}

///|
#cfg(not(platform="windows"))
pub fn try_is_valid_sid(p_sid : UInt64) -> Bool {
  ignore(p_sid)
  false
}

///|
#cfg(platform="windows")
#deprecated("use `revert_to_self`")
pub fn try_revert_to_self() -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(revert_to_self_sys())
}

///|
#cfg(not(platform="windows"))
#deprecated("use `revert_to_self`")
pub fn try_revert_to_self() -> Result[Unit, @Win32Runtime.Win32Error] {
  Ok(())
}

///| Current-process token queries (Win32Failure)

///|
#cfg(platform="windows")
const TOKEN_QUERY_SB : UInt32 = 0x0008U

///|
#cfg(platform="windows")
const TOKEN_USER_CLASS_SB : Int32 = 1 // TokenUser

///|
#cfg(platform="windows")
const TOKEN_ELEVATION_CLASS_SB : Int32 = 20 // TokenElevation

///|
/// `OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY)` as an owned handle.
#cfg(platform="windows")
fn open_own_token() -> @Win32Runtime.OwnedHandle raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, 0)
  @Win32Runtime.check_win32_bool(
    @Processthreadsapi.open_process_token(
      @Processthreadsapi.get_current_process(),
      TOKEN_QUERY_SB,
      out,
    ),
  )
  @Win32Runtime.OwnedHandle::from_raw_checked(@Win32Runtime.read_u64_le(out, 0))
}

///|
/// `true` when the current process runs elevated (`TokenElevation.TokenIsElevated`).
#cfg(platform="windows")
pub fn is_elevated() -> Bool raise @Win32Runtime.Win32Failure {
  let tok = open_own_token()
  defer {
    let _ = tok.close()
  }
  let buf = Bytes::make(4, 0)
  let ret = Bytes::make(4, 0)
  let ok = get_token_information(
    tok.raw(),
    TOKEN_ELEVATION_CLASS_SB,
    @Win32Runtime.bytes_ptr(buf),
    4U,
    ret,
  )
  @Win32Runtime.keep_alive(buf)
  @Win32Runtime.check_win32_bool(ok)
  @Win32Runtime.read_u32_le(buf, 0) != 0U
}

///|
#cfg(not(platform="windows"))
pub fn is_elevated() -> Bool raise @Win32Runtime.Win32Failure {
  let _ = @Processthreadsapi.WIN32_PACKAGE
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// String form (`S-1-5-...`) of the SID at `sid` (`ConvertSidToStringSidW` + `LocalFree`).
#cfg(platform="windows")
pub fn sid_to_string(sid : UInt64) -> String raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, 0)
  @Win32Runtime.check_win32_bool(@Sddl.convert_sid_to_string_sid_w(sid, out))
  let p = @Win32Runtime.read_u64_le(out, 0)
  let s = @Win32Runtime.ptr_read_wide_cstr(p)
  @Winbase.local_free_checked(p)
  s
}

///|
#cfg(not(platform="windows"))
pub fn sid_to_string(sid : UInt64) -> String raise @Win32Runtime.Win32Failure {
  ignore(sid)
  let _ = @Sddl.WIN32_PACKAGE
  let _ = @Winbase.WIN32_PACKAGE
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// SID string of the user the current process runs as (`TokenUser`).
#cfg(platform="windows")
pub fn current_user_sid() -> String raise @Win32Runtime.Win32Failure {
  let tok = open_own_token()
  defer {
    let _ = tok.close()
  }
  let ret = Bytes::make(4, 0)
  let probe = get_token_information(
    tok.raw(),
    TOKEN_USER_CLASS_SB,
    @Win32Runtime.null_ptr(),
    0U,
    ret,
  )
  if probe == 0 {
    let err = @Win32Runtime.get_last_error()
    if err != 122U { // ERROR_INSUFFICIENT_BUFFER
      @Win32Runtime.raise_win32_error(err)
    }
  }
  let need = @Win32Runtime.read_u32_le(ret, 0)
  let buf = Bytes::make(need.reinterpret_as_int(), 0)
  let ok = get_token_information(
    tok.raw(),
    TOKEN_USER_CLASS_SB,
    @Win32Runtime.bytes_ptr(buf),
    need,
    ret,
  )
  @Win32Runtime.check_win32_bool(ok)
  // TOKEN_USER.User.Sid points into `buf`: keep it alive across the conversion.
  let s = sid_to_string(@Win32Runtime.read_u64_le(buf, 0))
  @Win32Runtime.keep_alive(buf)
  s
}

///|
#cfg(not(platform="windows"))
pub fn current_user_sid() -> String raise @Win32Runtime.Win32Failure {
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}
