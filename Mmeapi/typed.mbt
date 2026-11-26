///|
/// Typed helpers over Mmeapi sys bindings.
/// MMRESULT (`0` = success) → `Result[Unit, UInt32]`; `*_get_num_devs` stay counts.
#cfg(platform="windows")
pub fn num_aux_devs() -> UInt32 {
  aux_get_num_devs()
}

///|
#cfg(not(platform="windows"))
pub fn num_aux_devs() -> UInt32 {
  0U
}

///|
#cfg(platform="windows")
pub fn try_aux_get_volume(
  u_device_id : UInt32,
  pdw_volume : Bytes,
) -> Result[Unit, UInt32] {
  let st = aux_get_volume(u_device_id, pdw_volume)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_aux_get_volume(
  u_device_id : UInt32,
  pdw_volume : Bytes,
) -> Result[Unit, UInt32] {
  ignore(u_device_id)
  ignore(pdw_volume)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_aux_out_message(
  u_device_id : UInt32,
  u_msg : UInt32,
  dw1 : UInt64,
  dw2 : UInt64,
) -> Result[Unit, UInt32] {
  let st = aux_out_message(u_device_id, u_msg, dw1, dw2)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_aux_out_message(
  u_device_id : UInt32,
  u_msg : UInt32,
  dw1 : UInt64,
  dw2 : UInt64,
) -> Result[Unit, UInt32] {
  ignore(u_device_id)
  ignore(u_msg)
  ignore(dw1)
  ignore(dw2)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_aux_set_volume(
  u_device_id : UInt32,
  dw_volume : UInt32,
) -> Result[Unit, UInt32] {
  let st = aux_set_volume(u_device_id, dw_volume)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_aux_set_volume(
  u_device_id : UInt32,
  dw_volume : UInt32,
) -> Result[Unit, UInt32] {
  ignore(u_device_id)
  ignore(dw_volume)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn try_midi_in_get_error_text_w(
  mmr_error : UInt32,
  psz_text : UInt64,
  cch_text : UInt32,
) -> Result[Unit, UInt32] {
  let st = midi_in_get_error_text_w(mmr_error, psz_text, cch_text)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_midi_in_get_error_text_w(
  mmr_error : UInt32,
  psz_text : UInt64,
  cch_text : UInt32,
) -> Result[Unit, UInt32] {
  ignore(mmr_error)
  ignore(psz_text)
  ignore(cch_text)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn num_midi_in_devs() -> UInt32 {
  midi_in_get_num_devs()
}

///|
#cfg(not(platform="windows"))
pub fn num_midi_in_devs() -> UInt32 {
  0U
}

///|
#cfg(platform="windows")
pub fn try_midi_out_get_error_text_w(
  mmr_error : UInt32,
  psz_text : UInt64,
  cch_text : UInt32,
) -> Result[Unit, UInt32] {
  let st = midi_out_get_error_text_w(mmr_error, psz_text, cch_text)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_midi_out_get_error_text_w(
  mmr_error : UInt32,
  psz_text : UInt64,
  cch_text : UInt32,
) -> Result[Unit, UInt32] {
  ignore(mmr_error)
  ignore(psz_text)
  ignore(cch_text)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn num_midi_out_devs() -> UInt32 {
  midi_out_get_num_devs()
}

///|
#cfg(not(platform="windows"))
pub fn num_midi_out_devs() -> UInt32 {
  0U
}

///|
#cfg(platform="windows")
pub fn num_mixer_devs() -> UInt32 {
  mixer_get_num_devs()
}

///|
#cfg(not(platform="windows"))
pub fn num_mixer_devs() -> UInt32 {
  0U
}

///|
#cfg(platform="windows")
pub fn try_wave_in_get_error_text_w(
  mmr_error : UInt32,
  psz_text : UInt64,
  cch_text : UInt32,
) -> Result[Unit, UInt32] {
  let st = wave_in_get_error_text_w(mmr_error, psz_text, cch_text)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_wave_in_get_error_text_w(
  mmr_error : UInt32,
  psz_text : UInt64,
  cch_text : UInt32,
) -> Result[Unit, UInt32] {
  ignore(mmr_error)
  ignore(psz_text)
  ignore(cch_text)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn num_wave_in_devs() -> UInt32 {
  wave_in_get_num_devs()
}

///|
#cfg(not(platform="windows"))
pub fn num_wave_in_devs() -> UInt32 {
  0U
}

///|
#cfg(platform="windows")
pub fn try_wave_out_get_error_text_w(
  mmr_error : UInt32,
  psz_text : UInt64,
  cch_text : UInt32,
) -> Result[Unit, UInt32] {
  let st = wave_out_get_error_text_w(mmr_error, psz_text, cch_text)
  if st == 0U {
    Ok(())
  } else {
    Err(st)
  }
}

///|
#cfg(not(platform="windows"))
pub fn try_wave_out_get_error_text_w(
  mmr_error : UInt32,
  psz_text : UInt64,
  cch_text : UInt32,
) -> Result[Unit, UInt32] {
  ignore(mmr_error)
  ignore(psz_text)
  ignore(cch_text)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn num_wave_out_devs() -> UInt32 {
  wave_out_get_num_devs()
}

///|
#cfg(not(platform="windows"))
pub fn num_wave_out_devs() -> UInt32 {
  0U
}
