///|
/// Typed helpers over Snmp sys bindings.
/// BOOL oid helpers → `result_from_bool`; alloc/free/cmp stay value/Unit.
#cfg(platform="windows")
pub fn asn_any_free(p_any : Bytes) -> Unit {
  snmp_util_asn_any_free(p_any)
}

///|
#cfg(not(platform="windows"))
pub fn asn_any_free(p_any : Bytes) -> Unit {
  ignore(p_any)
  ()
}

///|
#cfg(platform="windows")
pub fn mem_alloc(n_bytes : UInt32) -> UInt64 {
  snmp_util_mem_alloc(n_bytes)
}

///|
#cfg(not(platform="windows"))
pub fn mem_alloc(n_bytes : UInt32) -> UInt64 {
  ignore(n_bytes)
  0UL
}

///|
#cfg(platform="windows")
pub fn mem_free(p_mem : UInt64) -> Unit {
  snmp_util_mem_free(p_mem)
}

///|
#cfg(not(platform="windows"))
pub fn mem_free(p_mem : UInt64) -> Unit {
  ignore(p_mem)
  ()
}

///|
#cfg(platform="windows")
pub fn mem_re_alloc(p_mem : UInt64, n_bytes : UInt32) -> UInt64 {
  snmp_util_mem_re_alloc(p_mem, n_bytes)
}

///|
#cfg(not(platform="windows"))
pub fn mem_re_alloc(p_mem : UInt64, n_bytes : UInt32) -> UInt64 {
  ignore(p_mem)
  ignore(n_bytes)
  0UL
}

///|
#cfg(platform="windows")
pub fn octets_free(p_octets : Bytes) -> Unit {
  snmp_util_octets_free(p_octets)
}

///|
#cfg(not(platform="windows"))
pub fn octets_free(p_octets : Bytes) -> Unit {
  ignore(p_octets)
  ()
}

///|
#cfg(platform="windows")
pub fn oid_append(
  p_oid_dst : Bytes,
  p_oid_src : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(snmp_util_oid_append(p_oid_dst, p_oid_src))
}

///|
#cfg(not(platform="windows"))
pub fn oid_append(
  p_oid_dst : Bytes,
  p_oid_src : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_oid_dst)
  ignore(p_oid_src)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn oid_cmp(p_oid1 : Bytes, p_oid2 : Bytes) -> Int32 {
  snmp_util_oid_cmp(p_oid1, p_oid2)
}

///|
#cfg(not(platform="windows"))
pub fn oid_cmp(p_oid1 : Bytes, p_oid2 : Bytes) -> Int32 {
  ignore(p_oid1)
  ignore(p_oid2)
  0
}

///|
#cfg(platform="windows")
pub fn oid_cpy(
  p_oid_dst : Bytes,
  p_oid_src : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(snmp_util_oid_cpy(p_oid_dst, p_oid_src))
}

///|
#cfg(not(platform="windows"))
pub fn oid_cpy(
  p_oid_dst : Bytes,
  p_oid_src : Bytes,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(p_oid_dst)
  ignore(p_oid_src)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn oid_free(p_oid : Bytes) -> Unit {
  snmp_util_oid_free(p_oid)
}

///|
#cfg(not(platform="windows"))
pub fn oid_free(p_oid : Bytes) -> Unit {
  ignore(p_oid)
  ()
}

///|
#cfg(platform="windows")
pub fn oid_n_cmp(p_oid1 : Bytes, p_oid2 : Bytes, n_sub_ids : UInt32) -> Int32 {
  snmp_util_oid_n_cmp(p_oid1, p_oid2, n_sub_ids)
}

///|
#cfg(not(platform="windows"))
pub fn oid_n_cmp(p_oid1 : Bytes, p_oid2 : Bytes, n_sub_ids : UInt32) -> Int32 {
  ignore(p_oid1)
  ignore(p_oid2)
  ignore(n_sub_ids)
  0
}

///|
#cfg(platform="windows")
pub fn var_bind_free(p_vb : Bytes) -> Unit {
  snmp_util_var_bind_free(p_vb)
}

///|
#cfg(not(platform="windows"))
pub fn var_bind_free(p_vb : Bytes) -> Unit {
  ignore(p_vb)
  ()
}

///|
#cfg(platform="windows")
pub fn var_bind_list_free(p_vbl : Bytes) -> Unit {
  snmp_util_var_bind_list_free(p_vbl)
}

///|
#cfg(not(platform="windows"))
pub fn var_bind_list_free(p_vbl : Bytes) -> Unit {
  ignore(p_vbl)
  ()
}

///|
/// Deepen additions
#cfg(platform="windows")
pub fn asn_any_cpy(p_any_dst : Bytes, p_any_src : Bytes) -> Int32 {
  snmp_util_asn_any_cpy(p_any_dst, p_any_src)
}

///|
#cfg(not(platform="windows"))
pub fn asn_any_cpy(p_any_dst : Bytes, p_any_src : Bytes) -> Int32 {
  ignore(p_any_dst)
  ignore(p_any_src)
  0
}

///|
#cfg(platform="windows")
pub fn octets_cpy(p_octets_dst : Bytes, p_octets_src : Bytes) -> Int32 {
  snmp_util_octets_cpy(p_octets_dst, p_octets_src)
}

///|
#cfg(not(platform="windows"))
pub fn octets_cpy(p_octets_dst : Bytes, p_octets_src : Bytes) -> Int32 {
  ignore(p_octets_dst)
  ignore(p_octets_src)
  0
}

///|
#cfg(platform="windows")
pub fn octets_cmp(p_octets1 : Bytes, p_octets2 : Bytes) -> Int32 {
  snmp_util_octets_cmp(p_octets1, p_octets2)
}

///|
#cfg(not(platform="windows"))
pub fn octets_cmp(p_octets1 : Bytes, p_octets2 : Bytes) -> Int32 {
  ignore(p_octets1)
  ignore(p_octets2)
  0
}

///|
#cfg(platform="windows")
pub fn octets_n_cmp(
  p_octets1 : Bytes,
  p_octets2 : Bytes,
  n_chars : UInt32,
) -> Int32 {
  snmp_util_octets_n_cmp(p_octets1, p_octets2, n_chars)
}

///|
#cfg(not(platform="windows"))
pub fn octets_n_cmp(
  p_octets1 : Bytes,
  p_octets2 : Bytes,
  n_chars : UInt32,
) -> Int32 {
  ignore(p_octets1)
  ignore(p_octets2)
  ignore(n_chars)
  0
}

///|
#cfg(platform="windows")
pub fn var_bind_cpy(p_vb_dst : Bytes, p_vb_src : Bytes) -> Int32 {
  snmp_util_var_bind_cpy(p_vb_dst, p_vb_src)
}

///|
#cfg(not(platform="windows"))
pub fn var_bind_cpy(p_vb_dst : Bytes, p_vb_src : Bytes) -> Int32 {
  ignore(p_vb_dst)
  ignore(p_vb_src)
  0
}

///|
#cfg(platform="windows")
pub fn var_bind_list_cpy(p_vbl_dst : Bytes, p_vbl_src : Bytes) -> Int32 {
  snmp_util_var_bind_list_cpy(p_vbl_dst, p_vbl_src)
}

///|
#cfg(not(platform="windows"))
pub fn var_bind_list_cpy(p_vbl_dst : Bytes, p_vbl_src : Bytes) -> Int32 {
  ignore(p_vbl_dst)
  ignore(p_vbl_src)
  0
}

///|
#cfg(platform="windows")
pub fn oid_to_a(oid : Bytes) -> UInt64 {
  snmp_util_oid_to_a(oid)
}

///|
#cfg(not(platform="windows"))
pub fn oid_to_a(oid : Bytes) -> UInt64 {
  ignore(oid)
  0UL
}

///|
#cfg(platform="windows")
pub fn ids_to_a(ids : Bytes, id_length : UInt32) -> UInt64 {
  snmp_util_ids_to_a(ids, id_length)
}

///|
#cfg(not(platform="windows"))
pub fn ids_to_a(ids : Bytes, id_length : UInt32) -> UInt64 {
  ignore(ids)
  ignore(id_length)
  0UL
}

///|
#cfg(platform="windows")
pub fn print_oid(oid : Bytes) -> Unit {
  snmp_util_print_oid(oid)
}

///|
#cfg(not(platform="windows"))
pub fn print_oid(oid : Bytes) -> Unit {
  ignore(oid)
  ()
}

///|
#cfg(platform="windows")
pub fn print_asn_any(p_any : Bytes) -> Unit {
  snmp_util_print_asn_any(p_any)
}

///|
#cfg(not(platform="windows"))
pub fn print_asn_any(p_any : Bytes) -> Unit {
  ignore(p_any)
  ()
}
