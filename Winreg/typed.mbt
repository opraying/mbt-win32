///|
/// Typed helpers over Winreg sys bindings.
/// `Reg*` returns `LSTATUS` (`ERROR_SUCCESS == 0`); Err carries that code.
#cfg(platform="windows")
fn result_from_lstatus(st : UInt32) -> Result[Unit, UInt32] {
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(platform="windows")
#deprecated("use `reg_close_key`")
pub fn close_key(h_key : UInt64) -> Result[Unit, UInt32] {
  result_from_lstatus(reg_close_key_sys(h_key))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `reg_close_key`")
pub fn close_key(h_key : UInt64) -> Result[Unit, UInt32] {
  ignore(h_key)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `reg_open_key_ex`")
pub fn open_key_a(
  h_key : UInt64,
  sub_key_z : Bytes,
  sam_desired : UInt32,
) -> Result[UInt64, UInt32] {
  defer @Win32Runtime.keep_alive(sub_key_z)
  let out = Bytes::make(8, 0)
  let st = reg_open_key_ex_a(
    h_key,
    @Win32Runtime.cstr_ptr(sub_key_z),
    0U,
    sam_desired,
    out,
  )
  if st == 0U {
    Ok(@Win32Runtime.read_u64_le(out, 0))
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `reg_open_key_ex`")
pub fn open_key_a(
  h_key : UInt64,
  sub_key_z : Bytes,
  sam_desired : UInt32,
) -> Result[UInt64, UInt32] {
  ignore(h_key)
  ignore(sub_key_z)
  ignore(sam_desired)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `reg_flush_key`")
pub fn flush_key(h_key : UInt64) -> Result[Unit, UInt32] {
  result_from_lstatus(reg_flush_key_sys(h_key))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `reg_flush_key`")
pub fn flush_key(h_key : UInt64) -> Result[Unit, UInt32] {
  ignore(h_key)
  Ok(())
}

///|
/// Raise `Win32Failure::Win32ErrorCode(st)` when an `LSTATUS` is not `ERROR_SUCCESS`.
pub fn check_lstatus(st : UInt32) -> Unit raise @Win32Runtime.Win32Failure {
  if st != 0U {
    @Win32Runtime.set_last_error(st)
    @Win32Runtime.check_win32_bool(0)
  }
}

///|
/// Predefined `HKEY_CLASSES_ROOT` (`(HKEY)(LONG)0x80000000`, sign-extended to 64 bits).
pub const HKEY_CLASSES_ROOT : UInt64 = 0xFFFFFFFF80000000UL

///|
/// Predefined `HKEY_CURRENT_USER` (`(HKEY)(LONG)0x80000001`, sign-extended to 64 bits).
pub const HKEY_CURRENT_USER : UInt64 = 0xFFFFFFFF80000001UL

///|
/// Predefined `HKEY_LOCAL_MACHINE` (`(HKEY)(LONG)0x80000002`, sign-extended to 64 bits).
pub const HKEY_LOCAL_MACHINE : UInt64 = 0xFFFFFFFF80000002UL

///|
/// Predefined `HKEY_USERS` (`(HKEY)(LONG)0x80000003`, sign-extended to 64 bits).
pub const HKEY_USERS : UInt64 = 0xFFFFFFFF80000003UL

///|
/// `ERROR_MORE_DATA` (234): buffer too small for `RegGetValueW`.
const ERROR_MORE_DATA_LS : UInt32 = 234U

///|
/// 4-byte little-endian `DWORD` buffer (in/out `LPDWORD`).
#cfg(platform="windows")
fn u32_le_bytes(v : UInt32) -> Bytes {
  let a = FixedArray::make(4, b'\x00')
  a[0] = (v & 0xFFU).to_byte()
  a[1] = ((v >> 8) & 0xFFU).to_byte()
  a[2] = ((v >> 16) & 0xFFU).to_byte()
  a[3] = ((v >> 24) & 0xFFU).to_byte()
  Bytes::from_array(a)
}

///|
/// Owned registry key (`HKEY`). `close()` calls `RegCloseKey` once; later calls are no-ops.
/// Not closed by a finalizer: callers must `close()` (use `defer`).
struct RegKey {
  mut hkey : UInt64
}

///|
/// Take ownership of a raw `HKEY` (e.g. from the Sys `reg_open_key_ex_w`).
pub fn RegKey::from_raw(raw : UInt64) -> RegKey {
  { hkey: raw, }
}

///|
/// Borrow the raw `HKEY` (`0UL` once closed). Usable as a parent for `reg_open_key` etc.
pub fn RegKey::raw(self : RegKey) -> UInt64 {
  self.hkey
}

///|
pub fn RegKey::is_open(self : RegKey) -> Bool {
  self.hkey != 0UL
}

///|
/// Idempotent `RegCloseKey`.
#cfg(platform="windows")
pub fn RegKey::close(self : RegKey) -> Unit raise @Win32Runtime.Win32Failure {
  let h = self.hkey
  if h == 0UL {
    return
  }
  self.hkey = 0UL
  check_lstatus(reg_close_key_sys(h))
}

///|
#cfg(not(platform="windows"))
pub fn RegKey::close(self : RegKey) -> Unit raise @Win32Runtime.Win32Failure {
  self.hkey = 0UL
  check_lstatus(0U)
}

///|
#cfg(not(platform="windows"))
fn[T] reg_unsupported() -> T raise @Win32Runtime.Win32Failure {
  check_lstatus(50U) // ERROR_NOT_SUPPORTED
  abort("unreachable")
}

///|
/// `RegOpenKeyExW(parent, sub_key, 0, access)`. Default access: `KEY_READ`.
#cfg(platform="windows")
pub fn reg_open_key(
  parent : UInt64,
  sub_key : String,
  access~ : UInt32 = KEY_READ,
) -> RegKey raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, 0)
  let st = @Win32Runtime.with_wide_cstr(sub_key, p => {
    reg_open_key_ex_w(parent, p, 0U, access, out)
  })
  check_lstatus(st)
  { hkey: @Win32Runtime.read_u64_le(out, 0), }
}

///|
#cfg(not(platform="windows"))
pub fn reg_open_key(
  parent : UInt64,
  sub_key : String,
  access~ : UInt32 = KEY_READ,
) -> RegKey raise @Win32Runtime.Win32Failure {
  ignore(parent)
  ignore(sub_key)
  ignore(access)
  reg_unsupported()
}

///|
/// `RegCreateKeyExW` (`REG_OPTION_NON_VOLATILE`): opens or creates `sub_key`.
/// Default access: `KEY_ALL_ACCESS`.
#cfg(platform="windows")
pub fn reg_create_key(
  parent : UInt64,
  sub_key : String,
  access~ : UInt32 = KEY_ALL_ACCESS,
) -> RegKey raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, 0)
  let disposition = Bytes::make(4, 0)
  defer @Win32Runtime.keep_alive(disposition)
  let st = @Win32Runtime.with_wide_cstr(sub_key, p => {
    reg_create_key_ex_w(
      parent,
      p,
      0U,
      @Win32Runtime.null_ptr(),
      REG_OPTION_NON_VOLATILE,
      access,
      @Win32Runtime.null_ptr(),
      out,
      @Win32Runtime.bytes_ptr(disposition),
    )
  })
  check_lstatus(st)
  { hkey: @Win32Runtime.read_u64_le(out, 0), }
}

///|
#cfg(not(platform="windows"))
pub fn reg_create_key(
  parent : UInt64,
  sub_key : String,
  access~ : UInt32 = KEY_ALL_ACCESS,
) -> RegKey raise @Win32Runtime.Win32Failure {
  ignore(parent)
  ignore(sub_key)
  ignore(access)
  reg_unsupported()
}

///|
/// `RegSetValueExW(key, name, REG_SZ, value)` (UTF-16, NUL included in `cbData`).
#cfg(platform="windows")
pub fn reg_set_string(
  key : RegKey,
  name : String,
  value : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  let data = @Win32Runtime.to_wide_cstr(value)
  defer @Win32Runtime.keep_alive(data)
  let st = @Win32Runtime.with_wide_cstr(name, p => {
    reg_set_value_ex_w(
      key.hkey,
      p,
      0U,
      REG_SZ,
      @Win32Runtime.bytes_ptr(data),
      data.length().reinterpret_as_uint(),
    )
  })
  check_lstatus(st)
}

///|
#cfg(not(platform="windows"))
pub fn reg_set_string(
  key : RegKey,
  name : String,
  value : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(key)
  ignore(name)
  ignore(value)
  reg_unsupported()
}

///|
/// `RegGetValueW(key, NULL, name, RRF_RT_REG_SZ)`; returns `None` on
/// `ERROR_FILE_NOT_FOUND`, grows the buffer on `ERROR_MORE_DATA`.
#cfg(platform="windows")
fn reg_get_string_opt(
  key : RegKey,
  name : String,
) -> String? raise @Win32Runtime.Win32Failure {
  @Win32Runtime.with_wide_cstr(name, fn(p) raise @Win32Runtime.Win32Failure {
    let ty = Bytes::make(4, 0)
    defer @Win32Runtime.keep_alive(ty)
    let mut cb = Bytes::make(4, 0)
    defer @Win32Runtime.keep_alive(cb)
    // Size query.
    let st0 = reg_get_value_w(
      key.hkey,
      @Win32Runtime.null_ptr(),
      p,
      RRF_RT_REG_SZ,
      @Win32Runtime.bytes_ptr(ty),
      @Win32Runtime.null_ptr(),
      @Win32Runtime.bytes_ptr(cb),
    )
    if st0 == ERROR_FILE_NOT_FOUND {
      return None
    }
    check_lstatus(st0)
    // Value may grow between calls: retry a few times on ERROR_MORE_DATA.
    for _attempt in 0..<4 {
      let need = @Win32Runtime.read_u32_le(cb, 0).reinterpret_as_int()
      let cb2 = u32_le_bytes((need + 2).reinterpret_as_uint())
      defer @Win32Runtime.keep_alive(cb2)
      let buf = Bytes::make(need + 2, 0)
      let st = reg_get_value_w(
        key.hkey,
        @Win32Runtime.null_ptr(),
        p,
        RRF_RT_REG_SZ,
        @Win32Runtime.bytes_ptr(ty),
        @Win32Runtime.bytes_ptr(buf),
        @Win32Runtime.bytes_ptr(cb2),
      )
      @Win32Runtime.keep_alive(buf)
      if st == ERROR_MORE_DATA_LS {
        cb = cb2
        continue
      }
      if st == ERROR_FILE_NOT_FOUND {
        return None
      }
      check_lstatus(st)
      return Some(@Win32Runtime.from_wide_cstr(buf))
    }
    check_lstatus(ERROR_MORE_DATA_LS)
    None
  })
}

///|
/// `RegGetValueW(key, NULL, name, RRF_RT_REG_SZ)`; grows the buffer on `ERROR_MORE_DATA`.
#cfg(platform="windows")
pub fn reg_get_string(
  key : RegKey,
  name : String,
) -> String raise @Win32Runtime.Win32Failure {
  match reg_get_string_opt(key, name) {
    Some(v) => v
    None => {
      check_lstatus(ERROR_FILE_NOT_FOUND)
      ""
    }
  }
}

///|
#cfg(not(platform="windows"))
pub fn reg_get_string(
  key : RegKey,
  name : String,
) -> String raise @Win32Runtime.Win32Failure {
  ignore(key)
  ignore(name)
  let _ = REG_SZ
  let _ = RRF_RT_REG_SZ
  let _ = ERROR_MORE_DATA_LS
  reg_unsupported()
}

///|
/// `RegSetValueExW(key, name, REG_DWORD, value)`.
#cfg(platform="windows")
pub fn reg_set_dword(
  key : RegKey,
  name : String,
  value : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  let data = u32_le_bytes(value)
  defer @Win32Runtime.keep_alive(data)
  let st = @Win32Runtime.with_wide_cstr(name, p => {
    reg_set_value_ex_w(
      key.hkey,
      p,
      0U,
      REG_DWORD,
      @Win32Runtime.bytes_ptr(data),
      4U,
    )
  })
  check_lstatus(st)
}

///|
#cfg(not(platform="windows"))
pub fn reg_set_dword(
  key : RegKey,
  name : String,
  value : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(key)
  ignore(name)
  ignore(value)
  let _ = REG_DWORD
  reg_unsupported()
}

///|
#cfg(platform="windows")
fn reg_get_dword_opt(
  key : RegKey,
  name : String,
) -> UInt32? raise @Win32Runtime.Win32Failure {
  let ty = Bytes::make(4, 0)
  defer @Win32Runtime.keep_alive(ty)
  let cb = u32_le_bytes(4U)
  defer @Win32Runtime.keep_alive(cb)
  let data = Bytes::make(4, 0)
  defer @Win32Runtime.keep_alive(data)
  let st = @Win32Runtime.with_wide_cstr(name, p => {
    reg_get_value_w(
      key.hkey,
      @Win32Runtime.null_ptr(),
      p,
      RRF_RT_REG_DWORD,
      @Win32Runtime.bytes_ptr(ty),
      @Win32Runtime.bytes_ptr(data),
      @Win32Runtime.bytes_ptr(cb),
    )
  })
  if st == ERROR_FILE_NOT_FOUND {
    return None
  }
  check_lstatus(st)
  Some(@Win32Runtime.read_u32_le(data, 0))
}

///|
/// `RegGetValueW(key, NULL, name, RRF_RT_REG_DWORD)`.
#cfg(platform="windows")
pub fn reg_get_dword(
  key : RegKey,
  name : String,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  match reg_get_dword_opt(key, name) {
    Some(v) => v
    None => {
      check_lstatus(ERROR_FILE_NOT_FOUND)
      0U
    }
  }
}

///|
#cfg(not(platform="windows"))
pub fn reg_get_dword(
  key : RegKey,
  name : String,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  ignore(key)
  ignore(name)
  let _ = RRF_RT_REG_DWORD
  reg_unsupported()
}

///|
/// `true` if value `name` exists under `key` (any type); `false` on `ERROR_FILE_NOT_FOUND`.
#cfg(platform="windows")
pub fn reg_value_exists(
  key : RegKey,
  name : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  let ty = Bytes::make(4, 0)
  defer @Win32Runtime.keep_alive(ty)
  let cb = Bytes::make(4, 0)
  defer @Win32Runtime.keep_alive(cb)
  let st = @Win32Runtime.with_wide_cstr(name, p => {
    // RRF_RT_ANY = 0x0000FFFF; size-only query (pvData = NULL).
    reg_get_value_w(
      key.hkey,
      @Win32Runtime.null_ptr(),
      p,
      0x0000FFFF,
      @Win32Runtime.bytes_ptr(ty),
      @Win32Runtime.null_ptr(),
      @Win32Runtime.bytes_ptr(cb),
    )
  })
  if st == ERROR_FILE_NOT_FOUND {
    false
  } else {
    check_lstatus(st)
    true
  }
}

///|
#cfg(not(platform="windows"))
pub fn reg_value_exists(
  key : RegKey,
  name : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  ignore(key)
  ignore(name)
  let _ = ERROR_FILE_NOT_FOUND
  reg_unsupported()
}

///|
/// `true` if `parent\\sub_key` can be opened with `KEY_READ`; `false` on `ERROR_FILE_NOT_FOUND`.
#cfg(platform="windows")
pub fn reg_key_exists(
  parent : UInt64,
  sub_key : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, 0)
  let st = @Win32Runtime.with_wide_cstr(sub_key, p => {
    reg_open_key_ex_w(parent, p, 0U, KEY_READ, out)
  })
  if st == ERROR_FILE_NOT_FOUND {
    return false
  }
  check_lstatus(st)
  check_lstatus(reg_close_key_sys(@Win32Runtime.read_u64_le(out, 0)))
  true
}

///|
#cfg(not(platform="windows"))
pub fn reg_key_exists(
  parent : UInt64,
  sub_key : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  ignore(parent)
  ignore(sub_key)
  reg_unsupported()
}

///|
/// `RegDeleteValueW(key, name)`.
#cfg(platform="windows")
pub fn reg_delete_value(
  key : RegKey,
  name : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  let st = @Win32Runtime.with_wide_cstr(name, p => {
    reg_delete_value_w(key.hkey, p)
  })
  check_lstatus(st)
}

///|
#cfg(not(platform="windows"))
pub fn reg_delete_value(
  key : RegKey,
  name : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(key)
  ignore(name)
  reg_unsupported()
}

///|
/// `RegDeleteKeyW(parent, sub_key)` — `sub_key` must have no subkeys.
#cfg(platform="windows")
pub fn reg_delete_key(
  parent : UInt64,
  sub_key : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  let st = @Win32Runtime.with_wide_cstr(sub_key, p => {
    reg_delete_key_w(parent, p)
  })
  check_lstatus(st)
}

///|
#cfg(not(platform="windows"))
pub fn reg_delete_key(
  parent : UInt64,
  sub_key : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(parent)
  ignore(sub_key)
  reg_unsupported()
}

///|
/// `RegDeleteTreeW(parent, sub_key)` then `RegDeleteKeyW`: removes `sub_key` and everything below.
#cfg(platform="windows")
pub fn reg_delete_tree(
  parent : UInt64,
  sub_key : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  let st = @Win32Runtime.with_wide_cstr(sub_key, p => {
    reg_delete_tree_w(parent, p)
  })
  check_lstatus(st)
  // RegDeleteTreeW(parent, sub) deletes the subkeys and values of sub; delete sub itself.
  let st2 = @Win32Runtime.with_wide_cstr(sub_key, p => {
    reg_delete_key_w(parent, p)
  })
  if st2 != ERROR_FILE_NOT_FOUND {
    check_lstatus(st2)
  }
}

///|
#cfg(not(platform="windows"))
pub fn reg_delete_tree(
  parent : UInt64,
  sub_key : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(parent)
  ignore(sub_key)
  let _ = KEY_WRITE
  reg_unsupported()
}

// ---------------------------------------------------------------------------
// Wave 12: HKCU AppPrefs KV helpers (NSUserDefaults / GSettings parity)
// ---------------------------------------------------------------------------

///|
#cfg(platform="windows")
const ERROR_PATH_NOT_FOUND_LS : UInt32 = 3U

///|
#cfg(platform="windows")
fn[T] with_hkcu_open_opt(
  subkey : String,
  access : UInt32,
  f : (RegKey) -> T raise @Win32Runtime.Win32Failure,
) -> T? raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, 0)
  let st = @Win32Runtime.with_wide_cstr(subkey, p => {
    reg_open_key_ex_w(HKEY_CURRENT_USER, p, 0U, access, out)
  })
  if st == ERROR_FILE_NOT_FOUND || st == ERROR_PATH_NOT_FOUND_LS {
    return None
  }
  check_lstatus(st)
  let key : RegKey = { hkey: @Win32Runtime.read_u64_le(out, 0), }
  errdefer (key.close() catch { _ => () })
  let res = f(key)
  key.close()
  Some(res)
}

///|
/// Read a `REG_SZ` string from `HKEY_CURRENT_USER\<subkey>\<name>`.
/// Returns `None` when either `subkey` or `name` does not exist.
#cfg(platform="windows")
pub fn hkcu_get_string(
  subkey : String,
  name : String,
) -> String? raise @Win32Runtime.Win32Failure {
  match
    with_hkcu_open_opt(subkey, KEY_READ, key => reg_get_string_opt(key, name)) {
    Some(v) => v
    None => None
  }
}

///|
#cfg(not(platform="windows"))
pub fn hkcu_get_string(
  subkey : String,
  name : String,
) -> String? raise @Win32Runtime.Win32Failure {
  ignore(subkey)
  ignore(name)
  raise @Win32Runtime.requires_windows("Winreg.hkcu_get_string", 17763)
}

///|
/// Write a `REG_SZ` string to `HKEY_CURRENT_USER\<subkey>\<name>`, creating
/// `subkey` if it does not yet exist.
#cfg(platform="windows")
pub fn hkcu_set_string(
  subkey : String,
  name : String,
  value : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  let key = reg_create_key(HKEY_CURRENT_USER, subkey, access=KEY_WRITE)
  errdefer (key.close() catch { _ => () })
  reg_set_string(key, name, value)
  key.close()
}

///|
#cfg(not(platform="windows"))
pub fn hkcu_set_string(
  subkey : String,
  name : String,
  value : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(subkey)
  ignore(name)
  ignore(value)
  raise @Win32Runtime.requires_windows("Winreg.hkcu_set_string", 17763)
}

///|
/// Read a `REG_DWORD` 32-bit integer from `HKEY_CURRENT_USER\<subkey>\<name>`.
/// Returns `None` when either `subkey` or `name` does not exist.
#cfg(platform="windows")
pub fn hkcu_get_int(
  subkey : String,
  name : String,
) -> Int32? raise @Win32Runtime.Win32Failure {
  match
    with_hkcu_open_opt(subkey, KEY_READ, key => reg_get_dword_opt(key, name)) {
    Some(Some(v)) => Some(v.reinterpret_as_int())
    _ => None
  }
}

///|
#cfg(not(platform="windows"))
pub fn hkcu_get_int(
  subkey : String,
  name : String,
) -> Int32? raise @Win32Runtime.Win32Failure {
  ignore(subkey)
  ignore(name)
  raise @Win32Runtime.requires_windows("Winreg.hkcu_get_int", 17763)
}

///|
/// Write a `REG_DWORD` 32-bit integer to `HKEY_CURRENT_USER\<subkey>\<name>`,
/// creating `subkey` if it does not yet exist.
#cfg(platform="windows")
pub fn hkcu_set_int(
  subkey : String,
  name : String,
  value : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  let key = reg_create_key(HKEY_CURRENT_USER, subkey, access=KEY_WRITE)
  errdefer (key.close() catch { _ => () })
  reg_set_dword(key, name, value.reinterpret_as_uint())
  key.close()
}

///|
#cfg(not(platform="windows"))
pub fn hkcu_set_int(
  subkey : String,
  name : String,
  value : Int32,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(subkey)
  ignore(name)
  ignore(value)
  raise @Win32Runtime.requires_windows("Winreg.hkcu_set_int", 17763)
}

///|
/// Delete value `name` under `HKEY_CURRENT_USER\<subkey>`. Returns `false` if
/// either `subkey` or `name` did not exist (`ERROR_FILE_NOT_FOUND`).
#cfg(platform="windows")
pub fn hkcu_delete_value(
  subkey : String,
  name : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  let deleted = with_hkcu_open_opt(subkey, KEY_WRITE, fn(
    key,
  ) raise @Win32Runtime.Win32Failure {
    let st = @Win32Runtime.with_wide_cstr(name, p => {
      reg_delete_value_w(key.hkey, p)
    })
    if st == ERROR_FILE_NOT_FOUND {
      false
    } else {
      check_lstatus(st)
      true
    }
  })
  deleted.unwrap_or(false)
}

///|
#cfg(not(platform="windows"))
pub fn hkcu_delete_value(
  subkey : String,
  name : String,
) -> Bool raise @Win32Runtime.Win32Failure {
  ignore(subkey)
  ignore(name)
  raise @Win32Runtime.requires_windows("Winreg.hkcu_delete_value", 17763)
}
