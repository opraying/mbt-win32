///|
/// Typed helpers over Usp10 sys bindings.
/// HRESULT → `result_from_hresult`.
#cfg(platform="windows")
pub fn apply_digit_substitution(
  psds : Bytes,
  psc : Bytes,
  pss : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    script_apply_digit_substitution(psds, psc, pss),
  )
}

///|
#cfg(not(platform="windows"))
pub fn apply_digit_substitution(
  psds : Bytes,
  psc : Bytes,
  pss : Bytes,
) -> Result[Unit, Int32] {
  ignore(psds)
  ignore(psc)
  ignore(pss)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn break_chars(
  pwc_chars : UInt64,
  c_chars : Int32,
  psa : Bytes,
  psla : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(script_break(pwc_chars, c_chars, psa, psla))
}

///|
#cfg(not(platform="windows"))
pub fn break_chars(
  pwc_chars : UInt64,
  c_chars : Int32,
  psa : Bytes,
  psla : Bytes,
) -> Result[Unit, Int32] {
  ignore(pwc_chars)
  ignore(c_chars)
  ignore(psa)
  ignore(psla)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn cache_get_height(
  hdc : UInt64,
  psc : Bytes,
  tm_height : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    script_cache_get_height(hdc, psc, tm_height),
  )
}

///|
#cfg(not(platform="windows"))
pub fn cache_get_height(
  hdc : UInt64,
  psc : Bytes,
  tm_height : Bytes,
) -> Result[Unit, Int32] {
  ignore(hdc)
  ignore(psc)
  ignore(tm_height)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn free_cache(psc : Bytes) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(script_free_cache(psc))
}

///|
#cfg(not(platform="windows"))
pub fn free_cache(psc : Bytes) -> Result[Unit, Int32] {
  ignore(psc)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_font_properties(
  hdc : UInt64,
  psc : Bytes,
  sfp : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(script_get_font_properties(hdc, psc, sfp))
}

///|
#cfg(not(platform="windows"))
pub fn get_font_properties(
  hdc : UInt64,
  psc : Bytes,
  sfp : Bytes,
) -> Result[Unit, Int32] {
  ignore(hdc)
  ignore(psc)
  ignore(sfp)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn get_properties(
  pp_sp : Bytes,
  pi_num_scripts : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    script_get_properties(pp_sp, pi_num_scripts),
  )
}

///|
#cfg(not(platform="windows"))
pub fn get_properties(
  pp_sp : Bytes,
  pi_num_scripts : Bytes,
) -> Result[Unit, Int32] {
  ignore(pp_sp)
  ignore(pi_num_scripts)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn is_complex(
  pwc_in_chars : UInt64,
  c_in_chars : Int32,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    script_is_complex(pwc_in_chars, c_in_chars, dw_flags),
  )
}

///|
#cfg(not(platform="windows"))
pub fn is_complex(
  pwc_in_chars : UInt64,
  c_in_chars : Int32,
  dw_flags : UInt32,
) -> Result[Unit, Int32] {
  ignore(pwc_in_chars)
  ignore(c_in_chars)
  ignore(dw_flags)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn justify(
  psva : Bytes,
  pi_advance : Bytes,
  c_glyphs : Int32,
  i_dx : Int32,
  i_min_kashida : Int32,
  pi_justify : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    script_justify(psva, pi_advance, c_glyphs, i_dx, i_min_kashida, pi_justify),
  )
}

///|
#cfg(not(platform="windows"))
pub fn justify(
  psva : Bytes,
  pi_advance : Bytes,
  c_glyphs : Int32,
  i_dx : Int32,
  i_min_kashida : Int32,
  pi_justify : Bytes,
) -> Result[Unit, Int32] {
  ignore(psva)
  ignore(pi_advance)
  ignore(c_glyphs)
  ignore(i_dx)
  ignore(i_min_kashida)
  ignore(pi_justify)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn layout(
  c_runs : Int32,
  pb_level : UInt64,
  pi_visual_to_logical : UInt64,
  pi_logical_to_visual : UInt64,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    script_layout(c_runs, pb_level, pi_visual_to_logical, pi_logical_to_visual),
  )
}

///|
#cfg(not(platform="windows"))
pub fn layout(
  c_runs : Int32,
  pb_level : UInt64,
  pi_visual_to_logical : UInt64,
  pi_logical_to_visual : UInt64,
) -> Result[Unit, Int32] {
  ignore(c_runs)
  ignore(pb_level)
  ignore(pi_visual_to_logical)
  ignore(pi_logical_to_visual)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn record_digit_substitution(
  locale : UInt32,
  psds : Bytes,
) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(
    script_record_digit_substitution(locale, psds),
  )
}

///|
#cfg(not(platform="windows"))
pub fn record_digit_substitution(
  locale : UInt32,
  psds : Bytes,
) -> Result[Unit, Int32] {
  ignore(locale)
  ignore(psds)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn string_free(pssa : Bytes) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(script_string_free(pssa))
}

///|
#cfg(not(platform="windows"))
pub fn string_free(pssa : Bytes) -> Result[Unit, Int32] {
  ignore(pssa)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn string_validate(ssa : UInt64) -> Result[Unit, Int32] {
  @Win32Runtime.result_from_hresult(script_string_validate(ssa))
}

///|
#cfg(not(platform="windows"))
pub fn string_validate(ssa : UInt64) -> Result[Unit, Int32] {
  ignore(ssa)
  Ok(())
}
