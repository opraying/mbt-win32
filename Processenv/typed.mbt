///|
/// Typed helpers over Processenv sys bindings.
#cfg(platform="windows")
#deprecated("use `get_std_handle`")
pub fn std_handle(
  n_std_handle : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_handle(get_std_handle_sys(n_std_handle))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_std_handle`")
pub fn std_handle(
  n_std_handle : UInt32,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(n_std_handle)
  Ok(0UL)
}

///|
#cfg(platform="windows")
#deprecated("use `set_std_handle`")
pub fn set_std(
  n_std_handle : UInt32,
  h_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(set_std_handle_sys(n_std_handle, h_handle))
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_std_handle`")
pub fn set_std(
  n_std_handle : UInt32,
  h_handle : UInt64,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(n_std_handle)
  ignore(h_handle)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_current_directory`")
pub fn set_directory_a(
  path_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(path_z)
  @Win32Runtime.result_from_bool(
    set_current_directory_a(@Win32Runtime.cstr_ptr(path_z)),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_current_directory`")
pub fn set_directory_a(
  path_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(path_z)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `set_current_directory`")
pub fn set_directory_w(
  path_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(path_z)
  @Win32Runtime.result_from_bool(
    set_current_directory_w(@Win32Runtime.wide_cstr_ptr(path_z)),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_current_directory`")
pub fn set_directory_w(
  path_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(path_z)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn current_directory_a(
  n_buffer_length : UInt32,
  lp_buffer : Bytes,
) -> UInt32 {
  defer @Win32Runtime.keep_alive(lp_buffer)
  get_current_directory_a(n_buffer_length, @Win32Runtime.bytes_ptr(lp_buffer))
}

///|
#cfg(not(platform="windows"))
pub fn current_directory_a(
  n_buffer_length : UInt32,
  lp_buffer : Bytes,
) -> UInt32 {
  ignore(n_buffer_length)
  ignore(lp_buffer)
  0U
}

///|
#cfg(platform="windows")
pub fn current_directory_w(
  n_buffer_length : UInt32,
  lp_buffer : Bytes,
) -> UInt32 {
  defer @Win32Runtime.keep_alive(lp_buffer)
  get_current_directory_w(n_buffer_length, @Win32Runtime.bytes_ptr(lp_buffer))
}

///|
#cfg(not(platform="windows"))
pub fn current_directory_w(
  n_buffer_length : UInt32,
  lp_buffer : Bytes,
) -> UInt32 {
  ignore(n_buffer_length)
  ignore(lp_buffer)
  0U
}

///|
#cfg(platform="windows")
pub fn command_line_w() -> UInt64 {
  get_command_line_w()
}

///|
#cfg(not(platform="windows"))
pub fn command_line_w() -> UInt64 {
  0UL
}

///|
#cfg(platform="windows")
#deprecated("use `set_environment_variable`")
pub fn try_set_environment_variable_w(
  name_z : Bytes,
  value_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(name_z)
  defer @Win32Runtime.keep_alive(value_z)
  @Win32Runtime.result_from_bool(
    set_environment_variable_w(
      @Win32Runtime.wide_cstr_ptr(name_z),
      @Win32Runtime.wide_cstr_ptr(value_z),
    ),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `set_environment_variable`")
pub fn try_set_environment_variable_w(
  name_z : Bytes,
  value_z : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(name_z)
  ignore(value_z)
  Ok(())
}

///| Environment / current directory / command line (Win32Failure)

///|
#cfg(platform="windows")
const ERROR_ENVVAR_NOT_FOUND_PE : UInt32 = 203U

///|
/// `GetEnvironmentVariableW`: `None` when `name` is not set.
#cfg(platform="windows")
pub fn env_get(name : String) -> String? raise @Win32Runtime.Win32Failure {
  @Win32Runtime.with_wide_cstr(name, fn(p) raise @Win32Runtime.Win32Failure {
    let mut cap = 256U
    for _attempt in 0..<6 {
      let buf = Bytes::make(cap.reinterpret_as_int() * 2, 0)
      @Win32Runtime.set_last_error(0U)
      let n = get_environment_variable_w(p, @Win32Runtime.bytes_ptr(buf), cap)
      @Win32Runtime.keep_alive(buf)
      if n == 0U {
        let err = @Win32Runtime.get_last_error()
        if err == ERROR_ENVVAR_NOT_FOUND_PE {
          return None
        }
        if err == 0U {
          return Some("") // set to the empty string
        }
        @Win32Runtime.raise_win32_error(err)
      }
      if n < cap {
        return Some(@Win32Runtime.from_wide_slice(buf, n.reinterpret_as_int()))
      }
      cap = n // required size including NUL
    }
    @Win32Runtime.raise_win32_error(234U) // ERROR_MORE_DATA
  })
}

///|
#cfg(not(platform="windows"))
pub fn env_get(name : String) -> String? raise @Win32Runtime.Win32Failure {
  ignore(name)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// `SetEnvironmentVariableW(name, value)` for the current process.
#cfg(platform="windows")
pub fn env_set(
  name : String,
  value : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  let ok = @Win32Runtime.with_wide_cstr(name, n => {
    @Win32Runtime.with_wide_cstr(value, v => set_environment_variable_w(n, v))
  })
  @Win32Runtime.check_win32_bool(ok)
}

///|
#cfg(not(platform="windows"))
pub fn env_set(
  name : String,
  value : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(name)
  ignore(value)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// `SetEnvironmentVariableW(name, NULL)`: delete `name` from the process environment.
#cfg(platform="windows")
pub fn env_remove(name : String) -> Unit raise @Win32Runtime.Win32Failure {
  let ok = @Win32Runtime.with_wide_cstr(name, n => {
    set_environment_variable_w(n, @Win32Runtime.null_ptr())
  })
  @Win32Runtime.check_win32_bool(ok)
}

///|
#cfg(not(platform="windows"))
pub fn env_remove(name : String) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(name)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// Split `NAME=value` at the first `=` after position 0 (drive-cwd entries
/// such as `=C:=C:\\` keep their leading `=` in the name).
#cfg(platform="windows")
fn split_env_entry(entry : String) -> (String, String) {
  let key = StringBuilder()
  let value = StringBuilder()
  let mut first = true
  let mut in_value = false
  for ch in entry {
    if in_value {
      value.write_char(ch)
    } else if ch == '=' && !first {
      in_value = true
    } else {
      key.write_char(ch)
    }
    first = false
  }
  (key.to_string(), value.to_string())
}

///|
/// Snapshot of the process environment (`GetEnvironmentStringsW` /
/// `FreeEnvironmentStringsW`) as `(name, value)` pairs.
#cfg(platform="windows")
pub fn env_vars() -> Array[(String, String)] raise @Win32Runtime.Win32Failure {
  let block = get_environment_strings_w()
  if block == 0UL {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  let out : Array[(String, String)] = []
  let mut cur = block
  while true {
    let entry = @Win32Runtime.ptr_read_wide_cstr(cur)
    if entry.length() == 0 {
      break
    }
    out.push(split_env_entry(entry))
    cur = cur + ((entry.length() + 1) * 2).to_uint64()
  }
  @Win32Runtime.check_win32_bool(free_environment_strings_w(block))
  out
}

///|
#cfg(not(platform="windows"))
pub fn env_vars() -> Array[(String, String)] raise @Win32Runtime.Win32Failure {
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// `ExpandEnvironmentStringsW`: replace `%NAME%` references in `s`.
#cfg(platform="windows")
pub fn expand_env(s : String) -> String raise @Win32Runtime.Win32Failure {
  @Win32Runtime.with_wide_cstr(s, fn(p) raise @Win32Runtime.Win32Failure {
    let mut cap = expand_environment_strings_w(p, @Win32Runtime.null_ptr(), 0U)
    if cap == 0U {
      @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
    }
    for _attempt in 0..<6 {
      let buf = Bytes::make(cap.reinterpret_as_int() * 2, 0)
      let n = expand_environment_strings_w(p, @Win32Runtime.bytes_ptr(buf), cap)
      @Win32Runtime.keep_alive(buf)
      if n == 0U {
        @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
      }
      if n <= cap {
        // n includes the terminating NUL.
        return @Win32Runtime.from_wide_slice(buf, n.reinterpret_as_int() - 1)
      }
      cap = n
    }
    @Win32Runtime.raise_win32_error(234U) // ERROR_MORE_DATA
  })
}

///|
#cfg(not(platform="windows"))
pub fn expand_env(s : String) -> String raise @Win32Runtime.Win32Failure {
  ignore(s)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// `GetCurrentDirectoryW`.
#cfg(platform="windows")
pub fn current_dir() -> String raise @Win32Runtime.Win32Failure {
  let mut cap = get_current_directory_w(0U, @Win32Runtime.null_ptr())
  if cap == 0U {
    @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
  }
  for _attempt in 0..<6 {
    let buf = Bytes::make(cap.reinterpret_as_int() * 2, 0)
    let n = get_current_directory_w(cap, @Win32Runtime.bytes_ptr(buf))
    @Win32Runtime.keep_alive(buf)
    if n == 0U {
      @Win32Runtime.raise_win32_error(@Win32Runtime.get_last_error())
    }
    if n < cap {
      return @Win32Runtime.from_wide_slice(buf, n.reinterpret_as_int())
    }
    cap = n
  }
  @Win32Runtime.raise_win32_error(234U) // ERROR_MORE_DATA
}

///|
#cfg(not(platform="windows"))
pub fn current_dir() -> String raise @Win32Runtime.Win32Failure {
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// `SetCurrentDirectoryW`.
#cfg(platform="windows")
pub fn set_current_dir(path : String) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_win32_bool(
    @Win32Runtime.with_wide_cstr(path, p => set_current_directory_w(p)),
  )
}

///|
#cfg(not(platform="windows"))
pub fn set_current_dir(path : String) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(path)
  @Win32Runtime.raise_win32_error(50U) // ERROR_NOT_SUPPORTED
}

///|
/// The raw process command line (`GetCommandLineW`; process-owned, not freed).
#cfg(platform="windows")
pub fn command_line() -> String {
  @Win32Runtime.ptr_read_wide_cstr(get_command_line_w())
}

///|
#cfg(not(platform="windows"))
pub fn command_line() -> String {
  ""
}
