///|
/// Typed helpers over Wincred sys bindings.
/// BOOL → `result_from_bool`; marshal query helpers return Bool.
#cfg(platform="windows")
#deprecated("use `cred_delete`")
pub fn delete_w(
  target_name : UInt64,
  type_ : UInt32,
  flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(cred_delete_w(target_name, type_, flags))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cred_delete`")
pub fn delete_w(
  target_name : UInt64,
  type_ : UInt32,
  flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(target_name)
  ignore(type_)
  ignore(flags)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cred_enumerate`")
pub fn enumerate_w(
  filter : UInt64,
  flags : UInt32,
  count : Bytes,
  credential : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    cred_enumerate_w(filter, flags, count, credential),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cred_enumerate`")
pub fn enumerate_w(
  filter : UInt64,
  flags : UInt32,
  count : Bytes,
  credential : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(filter)
  ignore(flags)
  ignore(count)
  ignore(credential)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cred_find_best_credential`")
pub fn find_best_credential_w(
  target_name : UInt64,
  type_ : UInt32,
  flags : UInt32,
  credential : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    cred_find_best_credential_w(target_name, type_, flags, credential),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cred_find_best_credential`")
pub fn find_best_credential_w(
  target_name : UInt64,
  type_ : UInt32,
  flags : UInt32,
  credential : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(target_name)
  ignore(type_)
  ignore(flags)
  ignore(credential)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free(buffer : UInt64) -> Unit {
  cred_free(buffer)
}

///|
#cfg(not(platform="windows"))
pub fn free(buffer : UInt64) -> Unit {
  ignore(buffer)
  ()
}

///|
#cfg(platform="windows")
#deprecated("use `cred_get_session_types`")
pub fn get_session_types(
  maximum_persist_count : UInt32,
  maximum_persist : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    cred_get_session_types_sys(maximum_persist_count, maximum_persist),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cred_get_session_types`")
pub fn get_session_types(
  maximum_persist_count : UInt32,
  maximum_persist : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(maximum_persist_count)
  ignore(maximum_persist)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn is_marshaled_credential_w(marshaled_credential : UInt64) -> Bool {
  @Win32Runtime.bool_from_win32(
    cred_is_marshaled_credential_w(marshaled_credential),
  )
}

///|
#cfg(not(platform="windows"))
pub fn is_marshaled_credential_w(marshaled_credential : UInt64) -> Bool {
  ignore(marshaled_credential)
  false
}

///|
#cfg(platform="windows")
#deprecated("use `cred_is_protected`")
pub fn is_protected_w(
  psz_protected_credentials : UInt64,
  p_protection_type : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    cred_is_protected_w(psz_protected_credentials, p_protection_type),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cred_is_protected`")
pub fn is_protected_w(
  psz_protected_credentials : UInt64,
  p_protection_type : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(psz_protected_credentials)
  ignore(p_protection_type)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cred_marshal_credential`")
pub fn marshal_credential_w(
  cred_type : Int32,
  credential : UInt64,
  marshaled_credential : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    cred_marshal_credential_w(cred_type, credential, marshaled_credential),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cred_marshal_credential`")
pub fn marshal_credential_w(
  cred_type : Int32,
  credential : UInt64,
  marshaled_credential : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(cred_type)
  ignore(credential)
  ignore(marshaled_credential)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cred_protect`")
pub fn protect_w(
  f_as_self : Int32,
  psz_credentials : UInt64,
  cch_credentials : UInt32,
  psz_protected_credentials : UInt64,
  pcch_max_chars : Bytes,
  protection_type : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    cred_protect_w(
      f_as_self, psz_credentials, cch_credentials, psz_protected_credentials, pcch_max_chars,
      protection_type,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cred_protect`")
pub fn protect_w(
  f_as_self : Int32,
  psz_credentials : UInt64,
  cch_credentials : UInt32,
  psz_protected_credentials : UInt64,
  pcch_max_chars : Bytes,
  protection_type : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(f_as_self)
  ignore(psz_credentials)
  ignore(cch_credentials)
  ignore(psz_protected_credentials)
  ignore(pcch_max_chars)
  ignore(protection_type)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cred_read`")
pub fn read_w(
  target_name : UInt64,
  type_ : UInt32,
  flags : UInt32,
  credential : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    cred_read_w(target_name, type_, flags, credential),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cred_read`")
pub fn read_w(
  target_name : UInt64,
  type_ : UInt32,
  flags : UInt32,
  credential : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(target_name)
  ignore(type_)
  ignore(flags)
  ignore(credential)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cred_unmarshal_credential`")
pub fn unmarshal_credential_w(
  marshaled_credential : UInt64,
  cred_type : Bytes,
  credential : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    cred_unmarshal_credential_w(marshaled_credential, cred_type, credential),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cred_unmarshal_credential`")
pub fn unmarshal_credential_w(
  marshaled_credential : UInt64,
  cred_type : Bytes,
  credential : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(marshaled_credential)
  ignore(cred_type)
  ignore(credential)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cred_unprotect`")
pub fn unprotect_w(
  f_as_self : Int32,
  psz_protected_credentials : UInt64,
  cch_protected_credentials : UInt32,
  psz_credentials : UInt64,
  pcch_max_chars : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    cred_unprotect_w(
      f_as_self, psz_protected_credentials, cch_protected_credentials, psz_credentials,
      pcch_max_chars,
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cred_unprotect`")
pub fn unprotect_w(
  f_as_self : Int32,
  psz_protected_credentials : UInt64,
  cch_protected_credentials : UInt32,
  psz_credentials : UInt64,
  pcch_max_chars : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(f_as_self)
  ignore(psz_protected_credentials)
  ignore(cch_protected_credentials)
  ignore(psz_credentials)
  ignore(pcch_max_chars)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `cred_write`")
pub fn write_w(
  credential : Bytes,
  flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(cred_write_w(credential, flags))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `cred_write`")
pub fn write_w(
  credential : Bytes,
  flags : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(credential)
  ignore(flags)
  Ok(())
}

///| Generic credentials (wave 10)

///|
/// `ERROR_NOT_FOUND`: no credential with that target exists.
pub const ERROR_NOT_FOUND : UInt32 = 1168U

///|
/// A `CRED_TYPE_GENERIC` credential read back from Credential Manager.
pub struct Credential {
  target : String
  user : String
  secret : Bytes
  comment : String
  last_written : @Win32Runtime.FileTime
  persist : UInt32
}

///|
/// Create or replace the generic credential `target` (`CredWriteW`,
/// `CRED_PERSIST_LOCAL_MACHINE` by default). `secret` is stored as the opaque
/// `CredentialBlob` (max `CRED_MAX_CREDENTIAL_BLOB_SIZE` bytes).
#cfg(platform="windows")
pub fn cred_write_generic(
  target : String,
  user : String,
  secret : Bytes,
  persist~ : UInt32 = CRED_PERSIST_LOCAL_MACHINE,
) -> Unit raise @Win32Runtime.Win32Failure {
  if secret.length() > CRED_MAX_CREDENTIAL_BLOB_SIZE.reinterpret_as_int() {
    @Win32Runtime.raise_win32_error(87U) // ERROR_INVALID_PARAMETER
  }
  let target_w = @Win32Runtime.to_wide_cstr(target)
  let user_w = @Win32Runtime.to_wide_cstr(user)
  let cred = @Win32Runtime.struct_alloc(SIZEOF_CREDENTIALW)
  defer @Win32Runtime.keep_alive(target_w)
  defer @Win32Runtime.keep_alive(user_w)
  defer @Win32Runtime.keep_alive(secret)
  defer @Win32Runtime.keep_alive(cred)
  let p = @Win32Runtime.bytes_ptr(cred)
  @Win32Runtime.ptr_write_u32(
    @Win32Runtime.ptr_offset(p, OFF_CREDENTIALW_Type),
    CRED_TYPE_GENERIC,
  )
  @Win32Runtime.ptr_write_u64(
    @Win32Runtime.ptr_offset(p, OFF_CREDENTIALW_TargetName),
    @Win32Runtime.wide_cstr_ptr(target_w),
  )
  @Win32Runtime.ptr_write_u32(
    @Win32Runtime.ptr_offset(p, OFF_CREDENTIALW_CredentialBlobSize),
    secret.length().reinterpret_as_uint(),
  )
  @Win32Runtime.ptr_write_u64(
    @Win32Runtime.ptr_offset(p, OFF_CREDENTIALW_CredentialBlob),
    if secret.length() == 0 {
      0UL
    } else {
      @Win32Runtime.bytes_ptr(secret)
    },
  )
  @Win32Runtime.ptr_write_u32(
    @Win32Runtime.ptr_offset(p, OFF_CREDENTIALW_Persist),
    persist,
  )
  @Win32Runtime.ptr_write_u64(
    @Win32Runtime.ptr_offset(p, OFF_CREDENTIALW_UserName),
    @Win32Runtime.wide_cstr_ptr(user_w),
  )
  @Win32Runtime.check_win32_bool(cred_write_w(cred, 0U))
}

///|
#cfg(not(platform="windows"))
pub fn cred_write_generic(
  target : String,
  user : String,
  secret : Bytes,
  persist~ : UInt32 = CRED_PERSIST_LOCAL_MACHINE,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(target)
  ignore(user)
  ignore(secret)
  ignore(persist)
  let _ = CRED_MAX_CREDENTIAL_BLOB_SIZE
  let _ = SIZEOF_CREDENTIALW
  let _ = OFF_CREDENTIALW_Type +
    OFF_CREDENTIALW_TargetName +
    OFF_CREDENTIALW_CredentialBlobSize +
    OFF_CREDENTIALW_CredentialBlob +
    OFF_CREDENTIALW_Persist +
    OFF_CREDENTIALW_UserName
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
#cfg(platform="windows")
fn read_opt_wide(p : UInt64) -> String {
  if p == 0UL {
    ""
  } else {
    @Win32Runtime.ptr_read_wide_cstr(p)
  }
}

///|
/// Read the generic credential `target` (`CredReadW` + `CredFree`);
/// `None` when it does not exist (`ERROR_NOT_FOUND`).
#cfg(platform="windows")
pub fn cred_read_generic(
  target : String,
) -> Credential? raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, 0)
  defer @Win32Runtime.keep_alive(out)
  let ok = @Win32Runtime.with_wide_cstr(target, p => {
    cred_read_w(p, CRED_TYPE_GENERIC, 0U, out)
  })
  if ok == 0 {
    let err = @Win32Runtime.get_last_error()
    if err == ERROR_NOT_FOUND {
      return None
    }
    @Win32Runtime.raise_win32_error(err)
  }
  let p = @Win32Runtime.read_u64_le(out, 0)
  defer cred_free(p)
  let field = fn(off : Int32) { @Win32Runtime.ptr_offset(p, off) }
  let cb = @Win32Runtime.ptr_read_u32(field(OFF_CREDENTIALW_CredentialBlobSize))
  let pb = @Win32Runtime.ptr_read_u64(field(OFF_CREDENTIALW_CredentialBlob))
  let secret = if cb == 0U || pb == 0UL {
    Bytes::make(0, 0)
  } else {
    @Win32Runtime.ptr_read_bytes(pb, cb.reinterpret_as_int())
  }
  Some({
    target: read_opt_wide(
      @Win32Runtime.ptr_read_u64(field(OFF_CREDENTIALW_TargetName)),
    ),
    user: read_opt_wide(
      @Win32Runtime.ptr_read_u64(field(OFF_CREDENTIALW_UserName)),
    ),
    secret,
    comment: read_opt_wide(
      @Win32Runtime.ptr_read_u64(field(OFF_CREDENTIALW_Comment)),
    ),
    last_written: @Win32Runtime.FileTime::from_u64(
      @Win32Runtime.ptr_read_u64(field(OFF_CREDENTIALW_LastWritten)),
    ),
    persist: @Win32Runtime.ptr_read_u32(field(OFF_CREDENTIALW_Persist)),
  })
}

///|
#cfg(not(platform="windows"))
pub fn cred_read_generic(
  target : String,
) -> Credential? raise @Win32Runtime.Win32Failure {
  ignore(target)
  let _ = OFF_CREDENTIALW_Comment + OFF_CREDENTIALW_LastWritten
  let unsupported : Credential = {
    target: "",
    user: "",
    secret: Bytes::make(0, 0),
    comment: "",
    last_written: @Win32Runtime.FileTime::from_u64(0UL),
    persist: 0U,
  }
  ignore(unsupported)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// Delete the generic credential `target` (`CredDeleteW`). Returns `false`
/// when it did not exist (`ERROR_NOT_FOUND`); other failures raise.
#cfg(platform="windows")
pub fn cred_delete_generic(
  target : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  let ok = @Win32Runtime.with_wide_cstr(target, p => {
    cred_delete_w(p, CRED_TYPE_GENERIC, 0U)
  })
  if ok != 0 {
    return true
  }
  let err = @Win32Runtime.get_last_error()
  if err == ERROR_NOT_FOUND {
    false
  } else {
    @Win32Runtime.raise_win32_error(err)
  }
}

///|
#cfg(not(platform="windows"))
pub fn cred_delete_generic(
  target : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  ignore(target)
  let _ = CRED_TYPE_GENERIC
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

// ---------------------------------------------------------------------------
// Wave 12: Credential Manager byte KV helpers
// ---------------------------------------------------------------------------

///|
/// Store or replace a generic credential `target` with `user` and raw `secret`
/// bytes (`CredWriteW`, `CRED_PERSIST_LOCAL_MACHINE`).
#cfg(platform="windows")
pub fn cred_set_bytes(
  target : String,
  user : String,
  secret : Bytes,
) -> Unit raise @Win32Runtime.Win32Failure {
  cred_write_generic(target, user, secret)
}

///|
#cfg(not(platform="windows"))
pub fn cred_set_bytes(
  target : String,
  user : String,
  secret : Bytes,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(target)
  ignore(user)
  ignore(secret)
  raise @Win32Runtime.requires_windows("Wincred.cred_set_bytes", 17763)
}

///|
/// Read the raw secret bytes of generic credential `target` (`CredReadW`), or
/// `None` if it does not exist (`ERROR_NOT_FOUND`).
#cfg(platform="windows")
pub fn cred_get_bytes(
  target : String,
) -> Bytes? raise @Win32Runtime.Win32Failure {
  match cred_read_generic(target) {
    Some(c) => Some(c.secret)
    None => None
  }
}

///|
#cfg(not(platform="windows"))
pub fn cred_get_bytes(
  target : String,
) -> Bytes? raise @Win32Runtime.Win32Failure {
  ignore(target)
  raise @Win32Runtime.requires_windows("Wincred.cred_get_bytes", 17763)
}

///|
/// Delete generic credential `target` (`CredDeleteW`). Returns `false` when it
/// did not exist (`ERROR_NOT_FOUND`).
/// Note: `cred_delete(target, type_)` is the generated raw-typed wrapper.
#cfg(platform="windows")
pub fn cred_delete_bytes(
  target : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  cred_delete_generic(target)
}

///|
#cfg(not(platform="windows"))
pub fn cred_delete_bytes(
  target : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  ignore(target)
  raise @Win32Runtime.requires_windows("Wincred.cred_delete_bytes", 17763)
}
