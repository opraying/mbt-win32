///|
/// Typed helpers over Mstcpip sys bindings.
/// NTSTATUS (`0` = success) → `Result[Unit, Int32]`.
#cfg(platform="windows")
pub fn ipv4_address_to_string_a(
  addr : Bytes,
  s : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  let p = rtl_ipv4_address_to_string_a(addr, s)
  if p == 0UL {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(p)
  }
}

///|
#cfg(not(platform="windows"))
pub fn ipv4_address_to_string_a(
  addr : Bytes,
  s : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(addr)
  ignore(s)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn ipv4_address_to_string_ex_a(
  address : Bytes,
  port : UInt16,
  address_string : UInt64,
  address_string_length : Bytes,
) -> Result[Unit, Int32] {
  let st = rtl_ipv4_address_to_string_ex_a(
    address, port, address_string, address_string_length,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn ipv4_address_to_string_ex_a(
  address : Bytes,
  port : UInt16,
  address_string : UInt64,
  address_string_length : Bytes,
) -> Result[Unit, Int32] {
  ignore(address)
  ignore(port)
  ignore(address_string)
  ignore(address_string_length)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn ipv4_address_to_string_w(
  addr : Bytes,
  s : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  let p = rtl_ipv4_address_to_string_w(addr, s)
  if p == 0UL {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(p)
  }
}

///|
#cfg(not(platform="windows"))
pub fn ipv4_address_to_string_w(
  addr : Bytes,
  s : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(addr)
  ignore(s)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn ipv4_string_to_address_a(
  s : UInt64,
  strict : Byte,
  terminator : Bytes,
  addr : Bytes,
) -> Result[Unit, Int32] {
  let st = rtl_ipv4_string_to_address_a(s, strict, terminator, addr)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn ipv4_string_to_address_a(
  s : UInt64,
  strict : Byte,
  terminator : Bytes,
  addr : Bytes,
) -> Result[Unit, Int32] {
  ignore(s)
  ignore(strict)
  ignore(terminator)
  ignore(addr)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn ipv4_string_to_address_ex_a(
  address_string : UInt64,
  strict : Byte,
  address : Bytes,
  port : UInt64,
) -> Result[Unit, Int32] {
  let st = rtl_ipv4_string_to_address_ex_a(
    address_string, strict, address, port,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn ipv4_string_to_address_ex_a(
  address_string : UInt64,
  strict : Byte,
  address : Bytes,
  port : UInt64,
) -> Result[Unit, Int32] {
  ignore(address_string)
  ignore(strict)
  ignore(address)
  ignore(port)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn ipv4_string_to_address_w(
  s : UInt64,
  strict : Byte,
  terminator : Bytes,
  addr : Bytes,
) -> Result[Unit, Int32] {
  let st = rtl_ipv4_string_to_address_w(s, strict, terminator, addr)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn ipv4_string_to_address_w(
  s : UInt64,
  strict : Byte,
  terminator : Bytes,
  addr : Bytes,
) -> Result[Unit, Int32] {
  ignore(s)
  ignore(strict)
  ignore(terminator)
  ignore(addr)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn ipv6_address_to_string_a(
  addr : Bytes,
  s : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  let p = rtl_ipv6_address_to_string_a(addr, s)
  if p == 0UL {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(p)
  }
}

///|
#cfg(not(platform="windows"))
pub fn ipv6_address_to_string_a(
  addr : Bytes,
  s : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(addr)
  ignore(s)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn ipv6_address_to_string_w(
  addr : Bytes,
  s : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  let p = rtl_ipv6_address_to_string_w(addr, s)
  if p == 0UL {
    Err(@Win32Runtime.get_last_error())
  } else {
    Ok(p)
  }
}

///|
#cfg(not(platform="windows"))
pub fn ipv6_address_to_string_w(
  addr : Bytes,
  s : UInt64,
) -> Result[UInt64, @Win32Runtime.Win32Error] {
  ignore(addr)
  ignore(s)
  Ok(0UL)
}

///|
#cfg(platform="windows")
pub fn ipv6_string_to_address_a(
  s : UInt64,
  terminator : Bytes,
  addr : Bytes,
) -> Result[Unit, Int32] {
  let st = rtl_ipv6_string_to_address_a(s, terminator, addr)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn ipv6_string_to_address_a(
  s : UInt64,
  terminator : Bytes,
  addr : Bytes,
) -> Result[Unit, Int32] {
  ignore(s)
  ignore(terminator)
  ignore(addr)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn ipv6_string_to_address_w(
  s : UInt64,
  terminator : Bytes,
  addr : Bytes,
) -> Result[Unit, Int32] {
  let st = rtl_ipv6_string_to_address_w(s, terminator, addr)
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn ipv6_string_to_address_w(
  s : UInt64,
  terminator : Bytes,
  addr : Bytes,
) -> Result[Unit, Int32] {
  ignore(s)
  ignore(terminator)
  ignore(addr)
  Ok(())
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn ipv4_address_to_string_ex_w(
  address : Bytes,
  port : UInt16,
  address_string : UInt64,
  address_string_length : Bytes,
) -> Result[Unit, Int32] {
  let st = rtl_ipv4_address_to_string_ex_w(
    address, port, address_string, address_string_length,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn ipv4_address_to_string_ex_w(
  address : Bytes,
  port : UInt16,
  address_string : UInt64,
  address_string_length : Bytes,
) -> Result[Unit, Int32] {
  ignore(address)
  ignore(port)
  ignore(address_string)
  ignore(address_string_length)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn ipv4_string_to_address_ex_w(
  address_string : UInt64,
  strict : Byte,
  address : Bytes,
  port : UInt64,
) -> Result[Unit, Int32] {
  let st = rtl_ipv4_string_to_address_ex_w(
    address_string, strict, address, port,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn ipv4_string_to_address_ex_w(
  address_string : UInt64,
  strict : Byte,
  address : Bytes,
  port : UInt64,
) -> Result[Unit, Int32] {
  ignore(address_string)
  ignore(strict)
  ignore(address)
  ignore(port)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn ipv6_address_to_string_ex_a(
  address : Bytes,
  scope_id : UInt32,
  port : UInt16,
  address_string : UInt64,
  address_string_length : Bytes,
) -> Result[Unit, Int32] {
  let st = rtl_ipv6_address_to_string_ex_a(
    address, scope_id, port, address_string, address_string_length,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn ipv6_address_to_string_ex_a(
  address : Bytes,
  scope_id : UInt32,
  port : UInt16,
  address_string : UInt64,
  address_string_length : Bytes,
) -> Result[Unit, Int32] {
  ignore(address)
  ignore(scope_id)
  ignore(port)
  ignore(address_string)
  ignore(address_string_length)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn ipv6_address_to_string_ex_w(
  address : Bytes,
  scope_id : UInt32,
  port : UInt16,
  address_string : UInt64,
  address_string_length : Bytes,
) -> Result[Unit, Int32] {
  let st = rtl_ipv6_address_to_string_ex_w(
    address, scope_id, port, address_string, address_string_length,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn ipv6_address_to_string_ex_w(
  address : Bytes,
  scope_id : UInt32,
  port : UInt16,
  address_string : UInt64,
  address_string_length : Bytes,
) -> Result[Unit, Int32] {
  ignore(address)
  ignore(scope_id)
  ignore(port)
  ignore(address_string)
  ignore(address_string_length)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn ipv6_string_to_address_ex_a(
  address_string : UInt64,
  address : Bytes,
  scope_id : Bytes,
  port : UInt64,
) -> Result[Unit, Int32] {
  let st = rtl_ipv6_string_to_address_ex_a(
    address_string, address, scope_id, port,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn ipv6_string_to_address_ex_a(
  address_string : UInt64,
  address : Bytes,
  scope_id : Bytes,
  port : UInt64,
) -> Result[Unit, Int32] {
  ignore(address_string)
  ignore(address)
  ignore(scope_id)
  ignore(port)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn ipv6_string_to_address_ex_w(
  address_string : UInt64,
  address : Bytes,
  scope_id : Bytes,
  port : UInt64,
) -> Result[Unit, Int32] {
  let st = rtl_ipv6_string_to_address_ex_w(
    address_string, address, scope_id, port,
  )
  if st == 0 {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn ipv6_string_to_address_ex_w(
  address_string : UInt64,
  address : Bytes,
  scope_id : Bytes,
  port : UInt64,
) -> Result[Unit, Int32] {
  ignore(address_string)
  ignore(address)
  ignore(scope_id)
  ignore(port)
  Ok(())
}
