///|
/// Typed helpers over Hidpi sys bindings.
/// HidP_*: HIDP_STATUS (`0x00110000` = `HIDP_STATUS_SUCCESS`).


#cfg(platform="windows")
pub fn get_button_caps(
  report_type : Int32,
  button_caps : Bytes,
  button_caps_length : UInt64,
  preparsed_data : UInt64,
) -> Result[Unit, UInt32] {
  let st = hid_p__get_button_caps(
      report_type,
      button_caps,
      button_caps_length,
      preparsed_data,
    )
  let st = st.reinterpret_as_uint()
  if st == 0x00110000U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn get_button_caps(
  report_type : Int32,
  button_caps : Bytes,
  button_caps_length : UInt64,
  preparsed_data : UInt64,
) -> Result[Unit, UInt32] {
  ignore(report_type)
  ignore(button_caps)
  ignore(button_caps_length)
  ignore(preparsed_data)
  Ok(())
}

#cfg(platform="windows")
pub fn get_caps(preparsed_data : UInt64, capabilities : Bytes) -> Result[Unit, UInt32] {
  let st = hid_p__get_caps(preparsed_data, capabilities)
  let st = st.reinterpret_as_uint()
  if st == 0x00110000U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn get_caps(preparsed_data : UInt64, capabilities : Bytes) -> Result[Unit, UInt32] {
  ignore(preparsed_data)
  ignore(capabilities)
  Ok(())
}

#cfg(platform="windows")
pub fn get_usage_value(
  report_type : Int32,
  usage_page : UInt16,
  link_collection : UInt16,
  usage : UInt16,
  usage_value : Bytes,
  preparsed_data : UInt64,
  report : UInt64,
  report_length : UInt32,
) -> Result[Unit, UInt32] {
  let st = hid_p__get_usage_value(
      report_type,
      usage_page,
      link_collection,
      usage,
      usage_value,
      preparsed_data,
      report,
      report_length,
    )
  let st = st.reinterpret_as_uint()
  if st == 0x00110000U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn get_usage_value(
  report_type : Int32,
  usage_page : UInt16,
  link_collection : UInt16,
  usage : UInt16,
  usage_value : Bytes,
  preparsed_data : UInt64,
  report : UInt64,
  report_length : UInt32,
) -> Result[Unit, UInt32] {
  ignore(report_type)
  ignore(usage_page)
  ignore(link_collection)
  ignore(usage)
  ignore(usage_value)
  ignore(preparsed_data)
  ignore(report)
  ignore(report_length)
  Ok(())
}

#cfg(platform="windows")
pub fn get_usages(
  report_type : Int32,
  usage_page : UInt16,
  link_collection : UInt16,
  usage_list : UInt64,
  usage_length : Bytes,
  preparsed_data : UInt64,
  report : UInt64,
  report_length : UInt32,
) -> Result[Unit, UInt32] {
  let st = hid_p__get_usages(
      report_type,
      usage_page,
      link_collection,
      usage_list,
      usage_length,
      preparsed_data,
      report,
      report_length,
    )
  let st = st.reinterpret_as_uint()
  if st == 0x00110000U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn get_usages(
  report_type : Int32,
  usage_page : UInt16,
  link_collection : UInt16,
  usage_list : UInt64,
  usage_length : Bytes,
  preparsed_data : UInt64,
  report : UInt64,
  report_length : UInt32,
) -> Result[Unit, UInt32] {
  ignore(report_type)
  ignore(usage_page)
  ignore(link_collection)
  ignore(usage_list)
  ignore(usage_length)
  ignore(preparsed_data)
  ignore(report)
  ignore(report_length)
  Ok(())
}

#cfg(platform="windows")
pub fn get_value_caps(
  report_type : Int32,
  value_caps : Bytes,
  value_caps_length : UInt64,
  preparsed_data : UInt64,
) -> Result[Unit, UInt32] {
  let st = hid_p__get_value_caps(
      report_type,
      value_caps,
      value_caps_length,
      preparsed_data,
    )
  let st = st.reinterpret_as_uint()
  if st == 0x00110000U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn get_value_caps(
  report_type : Int32,
  value_caps : Bytes,
  value_caps_length : UInt64,
  preparsed_data : UInt64,
) -> Result[Unit, UInt32] {
  ignore(report_type)
  ignore(value_caps)
  ignore(value_caps_length)
  ignore(preparsed_data)
  Ok(())
}

#cfg(platform="windows")
pub fn initialize_report_for_id(
  report_type : Int32,
  report_id : Byte,
  preparsed_data : UInt64,
  report : UInt64,
  report_length : UInt32,
) -> Result[Unit, UInt32] {
  let st = hid_p__initialize_report_for_id(
      report_type,
      report_id,
      preparsed_data,
      report,
      report_length,
    )
  let st = st.reinterpret_as_uint()
  if st == 0x00110000U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn initialize_report_for_id(
  report_type : Int32,
  report_id : Byte,
  preparsed_data : UInt64,
  report : UInt64,
  report_length : UInt32,
) -> Result[Unit, UInt32] {
  ignore(report_type)
  ignore(report_id)
  ignore(preparsed_data)
  ignore(report)
  ignore(report_length)
  Ok(())
}

#cfg(platform="windows")
pub fn max_data_list_length(report_type : Int32, preparsed_data : UInt64) -> UInt32 {
  hid_p__max_data_list_length(report_type, preparsed_data)
}

#cfg(not(platform="windows"))
pub fn max_data_list_length(report_type : Int32, preparsed_data : UInt64) -> UInt32 {
  ignore(report_type)
  ignore(preparsed_data)
  0U
}

#cfg(platform="windows")
pub fn max_usage_list_length(
  report_type : Int32,
  usage_page : UInt16,
  preparsed_data : UInt64,
) -> UInt32 {
  hid_p__max_usage_list_length(report_type, usage_page, preparsed_data)
}

#cfg(not(platform="windows"))
pub fn max_usage_list_length(
  report_type : Int32,
  usage_page : UInt16,
  preparsed_data : UInt64,
) -> UInt32 {
  ignore(report_type)
  ignore(usage_page)
  ignore(preparsed_data)
  0U
}

#cfg(platform="windows")
pub fn set_usage_value(
  report_type : Int32,
  usage_page : UInt16,
  link_collection : UInt16,
  usage : UInt16,
  usage_value : UInt32,
  preparsed_data : UInt64,
  report : UInt64,
  report_length : UInt32,
) -> Result[Unit, UInt32] {
  let st = hid_p__set_usage_value(
      report_type,
      usage_page,
      link_collection,
      usage,
      usage_value,
      preparsed_data,
      report,
      report_length,
    )
  let st = st.reinterpret_as_uint()
  if st == 0x00110000U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn set_usage_value(
  report_type : Int32,
  usage_page : UInt16,
  link_collection : UInt16,
  usage : UInt16,
  usage_value : UInt32,
  preparsed_data : UInt64,
  report : UInt64,
  report_length : UInt32,
) -> Result[Unit, UInt32] {
  ignore(report_type)
  ignore(usage_page)
  ignore(link_collection)
  ignore(usage)
  ignore(usage_value)
  ignore(preparsed_data)
  ignore(report)
  ignore(report_length)
  Ok(())
}

#cfg(platform="windows")
pub fn set_usages(
  report_type : Int32,
  usage_page : UInt16,
  link_collection : UInt16,
  usage_list : UInt64,
  usage_length : Bytes,
  preparsed_data : UInt64,
  report : UInt64,
  report_length : UInt32,
) -> Result[Unit, UInt32] {
  let st = hid_p__set_usages(
      report_type,
      usage_page,
      link_collection,
      usage_list,
      usage_length,
      preparsed_data,
      report,
      report_length,
    )
  let st = st.reinterpret_as_uint()
  if st == 0x00110000U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn set_usages(
  report_type : Int32,
  usage_page : UInt16,
  link_collection : UInt16,
  usage_list : UInt64,
  usage_length : Bytes,
  preparsed_data : UInt64,
  report : UInt64,
  report_length : UInt32,
) -> Result[Unit, UInt32] {
  ignore(report_type)
  ignore(usage_page)
  ignore(link_collection)
  ignore(usage_list)
  ignore(usage_length)
  ignore(preparsed_data)
  ignore(report)
  ignore(report_length)
  Ok(())
}

#cfg(platform="windows")
pub fn usage_list_difference(
  previous_usage_list : UInt64,
  current_usage_list : UInt64,
  break_usage_list : UInt64,
  make_usage_list : UInt64,
  usage_list_length : UInt32,
) -> Result[Unit, UInt32] {
  let st = hid_p__usage_list_difference(
      previous_usage_list,
      current_usage_list,
      break_usage_list,
      make_usage_list,
      usage_list_length,
    )
  let st = st.reinterpret_as_uint()
  if st == 0x00110000U {
    Ok(())
  } else {
    Err(st)
  }
}

#cfg(not(platform="windows"))
pub fn usage_list_difference(
  previous_usage_list : UInt64,
  current_usage_list : UInt64,
  break_usage_list : UInt64,
  make_usage_list : UInt64,
  usage_list_length : UInt32,
) -> Result[Unit, UInt32] {
  ignore(previous_usage_list)
  ignore(current_usage_list)
  ignore(break_usage_list)
  ignore(make_usage_list)
  ignore(usage_list_length)
  Ok(())
}
