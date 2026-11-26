///|
/// Typed helpers over Datetimeapi sys bindings.
/// Formatters return char counts; `0` → `Err(get_last_error())`.
#cfg(platform="windows")
#deprecated("use `get_date_format`")
pub fn try_date_format_a(
  locale : UInt32,
  dw_flags : UInt32,
  lp_date : UInt64,
  format_z : Bytes,
  date_str : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(date_str)
  defer @Win32Runtime.keep_alive(format_z)
  let n = get_date_format_a(
    locale,
    dw_flags,
    lp_date,
    @Win32Runtime.cstr_ptr(format_z),
    @Win32Runtime.bytes_ptr(date_str),
    date_str.length().to_int64().to_int(),
  )
  if n == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_date_format`")
pub fn try_date_format_a(
  locale : UInt32,
  dw_flags : UInt32,
  lp_date : UInt64,
  format_z : Bytes,
  date_str : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(locale)
  ignore(dw_flags)
  ignore(lp_date)
  ignore(format_z)
  ignore(date_str)
  Ok(0)
}

///|
#cfg(platform="windows")
#deprecated("use `get_date_format`")
pub fn try_date_format_w(
  locale : UInt32,
  dw_flags : UInt32,
  lp_date : UInt64,
  format_w_z : Bytes,
  date_str : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(date_str)
  defer @Win32Runtime.keep_alive(format_w_z)
  let n = get_date_format_w(
    locale,
    dw_flags,
    lp_date,
    @Win32Runtime.wide_cstr_ptr(format_w_z),
    @Win32Runtime.bytes_ptr(date_str),
    (date_str.length() / 2).to_int64().to_int(),
  )
  if n == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_date_format`")
pub fn try_date_format_w(
  locale : UInt32,
  dw_flags : UInt32,
  lp_date : UInt64,
  format_w_z : Bytes,
  date_str : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(locale)
  ignore(dw_flags)
  ignore(lp_date)
  ignore(format_w_z)
  ignore(date_str)
  Ok(0)
}

///|
#cfg(platform="windows")
#deprecated("use `get_date_format_ex`")
pub fn try_date_format_ex(
  locale_name_w_z : Bytes,
  dw_flags : UInt32,
  lp_date : UInt64,
  format_w_z : Bytes,
  date_str : Bytes,
  calendar_w_z : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(date_str)
  defer @Win32Runtime.keep_alive(locale_name_w_z)
  defer @Win32Runtime.keep_alive(format_w_z)
  defer @Win32Runtime.keep_alive(calendar_w_z)
  let n = get_date_format_ex_sys(
    @Win32Runtime.wide_cstr_ptr(locale_name_w_z),
    dw_flags,
    lp_date,
    @Win32Runtime.wide_cstr_ptr(format_w_z),
    @Win32Runtime.bytes_ptr(date_str),
    (date_str.length() / 2).to_int64().to_int(),
    @Win32Runtime.wide_cstr_ptr(calendar_w_z),
  )
  if n == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_date_format_ex`")
pub fn try_date_format_ex(
  locale_name_w_z : Bytes,
  dw_flags : UInt32,
  lp_date : UInt64,
  format_w_z : Bytes,
  date_str : Bytes,
  calendar_w_z : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(locale_name_w_z)
  ignore(dw_flags)
  ignore(lp_date)
  ignore(format_w_z)
  ignore(date_str)
  ignore(calendar_w_z)
  Ok(0)
}

///|
#cfg(platform="windows")
#deprecated("use `get_time_format`")
pub fn try_time_format_a(
  locale : UInt32,
  dw_flags : UInt32,
  lp_time : UInt64,
  format_z : Bytes,
  time_str : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(time_str)
  defer @Win32Runtime.keep_alive(format_z)
  let n = get_time_format_a(
    locale,
    dw_flags,
    lp_time,
    @Win32Runtime.cstr_ptr(format_z),
    @Win32Runtime.bytes_ptr(time_str),
    time_str.length().to_int64().to_int(),
  )
  if n == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_time_format`")
pub fn try_time_format_a(
  locale : UInt32,
  dw_flags : UInt32,
  lp_time : UInt64,
  format_z : Bytes,
  time_str : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(locale)
  ignore(dw_flags)
  ignore(lp_time)
  ignore(format_z)
  ignore(time_str)
  Ok(0)
}

///|
#cfg(platform="windows")
#deprecated("use `get_time_format`")
pub fn try_time_format_w(
  locale : UInt32,
  dw_flags : UInt32,
  lp_time : UInt64,
  format_w_z : Bytes,
  time_str : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(time_str)
  defer @Win32Runtime.keep_alive(format_w_z)
  let n = get_time_format_w(
    locale,
    dw_flags,
    lp_time,
    @Win32Runtime.wide_cstr_ptr(format_w_z),
    @Win32Runtime.bytes_ptr(time_str),
    (time_str.length() / 2).to_int64().to_int(),
  )
  if n == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_time_format`")
pub fn try_time_format_w(
  locale : UInt32,
  dw_flags : UInt32,
  lp_time : UInt64,
  format_w_z : Bytes,
  time_str : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(locale)
  ignore(dw_flags)
  ignore(lp_time)
  ignore(format_w_z)
  ignore(time_str)
  Ok(0)
}

///|
#cfg(platform="windows")
#deprecated("use `get_time_format_ex`")
pub fn try_time_format_ex(
  locale_name_w_z : Bytes,
  dw_flags : UInt32,
  lp_time : UInt64,
  format_w_z : Bytes,
  time_str : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(time_str)
  defer @Win32Runtime.keep_alive(locale_name_w_z)
  defer @Win32Runtime.keep_alive(format_w_z)
  let n = get_time_format_ex_sys(
    @Win32Runtime.wide_cstr_ptr(locale_name_w_z),
    dw_flags,
    lp_time,
    @Win32Runtime.wide_cstr_ptr(format_w_z),
    @Win32Runtime.bytes_ptr(time_str),
    (time_str.length() / 2).to_int64().to_int(),
  )
  if n == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_time_format_ex`")
pub fn try_time_format_ex(
  locale_name_w_z : Bytes,
  dw_flags : UInt32,
  lp_time : UInt64,
  format_w_z : Bytes,
  time_str : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(locale_name_w_z)
  ignore(dw_flags)
  ignore(lp_time)
  ignore(format_w_z)
  ignore(time_str)
  Ok(0)
}

///|
#cfg(platform="windows")
#deprecated("use `get_duration_format_ex`")
pub fn try_duration_format_ex(
  locale_name_w_z : Bytes,
  dw_flags : UInt32,
  lp_duration : UInt64,
  ull_duration : UInt64,
  format_w_z : Bytes,
  duration_str : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(duration_str)
  defer @Win32Runtime.keep_alive(locale_name_w_z)
  defer @Win32Runtime.keep_alive(format_w_z)
  let n = get_duration_format_ex_sys(
    @Win32Runtime.wide_cstr_ptr(locale_name_w_z),
    dw_flags,
    lp_duration,
    ull_duration,
    @Win32Runtime.wide_cstr_ptr(format_w_z),
    @Win32Runtime.bytes_ptr(duration_str),
    (duration_str.length() / 2).to_int64().to_int(),
  )
  if n == 0 {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(n)
  }
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_duration_format_ex`")
pub fn try_duration_format_ex(
  locale_name_w_z : Bytes,
  dw_flags : UInt32,
  lp_duration : UInt64,
  ull_duration : UInt64,
  format_w_z : Bytes,
  duration_str : Bytes,
) -> Result[Int32, @Win32Runtime.Win32Error] {
  ignore(locale_name_w_z)
  ignore(dw_flags)
  ignore(lp_duration)
  ignore(ull_duration)
  ignore(format_w_z)
  ignore(duration_str)
  Ok(0)
}
