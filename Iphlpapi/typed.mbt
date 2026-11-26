///|
/// Typed helpers over Iphlpapi sys bindings.
/// IP Helper: DWORD status (`0` = success) / BOOL → `result_from_bool`.
#cfg(platform="windows")
pub fn try_add_ip_address(
  address : UInt32,
  ip_mask : UInt32,
  if_index : UInt32,
  nte_context : Bytes,
  nte_instance : Bytes,
) -> Result[Unit, UInt32] {
  let st = add_ip_address(address, ip_mask, if_index, nte_context, nte_instance)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_add_ip_address(
  address : UInt32,
  ip_mask : UInt32,
  if_index : UInt32,
  nte_context : Bytes,
  nte_instance : Bytes,
) -> Result[Unit, UInt32] {
  ignore(address)
  ignore(ip_mask)
  ignore(if_index)
  ignore(nte_context)
  ignore(nte_instance)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_create_proxy_arp_entry(
  dw_address : UInt32,
  dw_mask : UInt32,
  dw_if_index : UInt32,
) -> Result[Unit, UInt32] {
  let st = create_proxy_arp_entry(dw_address, dw_mask, dw_if_index)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_create_proxy_arp_entry(
  dw_address : UInt32,
  dw_mask : UInt32,
  dw_if_index : UInt32,
) -> Result[Unit, UInt32] {
  ignore(dw_address)
  ignore(dw_mask)
  ignore(dw_if_index)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_delete_ip_address(nte_context : UInt32) -> Result[Unit, UInt32] {
  let st = delete_ip_address(nte_context)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_delete_ip_address(nte_context : UInt32) -> Result[Unit, UInt32] {
  ignore(nte_context)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_delete_proxy_arp_entry(
  dw_address : UInt32,
  dw_mask : UInt32,
  dw_if_index : UInt32,
) -> Result[Unit, UInt32] {
  let st = delete_proxy_arp_entry(dw_address, dw_mask, dw_if_index)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_delete_proxy_arp_entry(
  dw_address : UInt32,
  dw_mask : UInt32,
  dw_if_index : UInt32,
) -> Result[Unit, UInt32] {
  ignore(dw_address)
  ignore(dw_mask)
  ignore(dw_if_index)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_flush_ip_net_table(dw_if_index : UInt32) -> Result[Unit, UInt32] {
  let st = flush_ip_net_table(dw_if_index)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_flush_ip_net_table(dw_if_index : UInt32) -> Result[Unit, UInt32] {
  ignore(dw_if_index)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_get_best_interface(
  dw_dest_addr : UInt32,
  pdw_best_if_index : Bytes,
) -> Result[Unit, UInt32] {
  let st = get_best_interface(dw_dest_addr, pdw_best_if_index)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_best_interface(
  dw_dest_addr : UInt32,
  pdw_best_if_index : Bytes,
) -> Result[Unit, UInt32] {
  ignore(dw_dest_addr)
  ignore(pdw_best_if_index)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn friendly_if_index(if_index : UInt32) -> UInt32 {
  get_friendly_if_index(if_index)
}

///|
#cfg(not(platform="windows"))
pub fn friendly_if_index(if_index : UInt32) -> UInt32 {
  ignore(if_index)
  0U
}

///|
#cfg(platform="windows")
pub fn try_get_number_of_interfaces(pdw_num_if : Bytes) -> Result[Unit, UInt32] {
  let st = get_number_of_interfaces(pdw_num_if)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_get_number_of_interfaces(pdw_num_if : Bytes) -> Result[Unit, UInt32] {
  ignore(pdw_num_if)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `get_rtt_and_hop_count`")
pub fn try_get_rtt_and_hop_count(
  dest_ip_address : UInt32,
  hop_count : Bytes,
  max_hops : UInt32,
  rtt : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(
    get_rtt_and_hop_count_sys(dest_ip_address, hop_count, max_hops, rtt),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `get_rtt_and_hop_count`")
pub fn try_get_rtt_and_hop_count(
  dest_ip_address : UInt32,
  hop_count : Bytes,
  max_hops : UInt32,
  rtt : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(dest_ip_address)
  ignore(hop_count)
  ignore(max_hops)
  ignore(rtt)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_send_arp(
  dest_ip : UInt32,
  src_ip : UInt32,
  p_mac_addr : UInt64,
  phy_addr_len : Bytes,
) -> Result[Unit, UInt32] {
  let st = send_arp(dest_ip, src_ip, p_mac_addr, phy_addr_len)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_send_arp(
  dest_ip : UInt32,
  src_ip : UInt32,
  p_mac_addr : UInt64,
  phy_addr_len : Bytes,
) -> Result[Unit, UInt32] {
  ignore(dest_ip)
  ignore(src_ip)
  ignore(p_mac_addr)
  ignore(phy_addr_len)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_set_ip_ttl(n_ttl : UInt32) -> Result[Unit, UInt32] {
  let st = set_ip_ttl(n_ttl)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_set_ip_ttl(n_ttl : UInt32) -> Result[Unit, UInt32] {
  ignore(n_ttl)
  Ok(())
}
