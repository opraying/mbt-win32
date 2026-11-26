///|
/// Typed helpers over Playsoundapi sys bindings.
/// BOOL → `result_from_bool`; wide/ANSI sound names via cstr helpers.
#cfg(platform="windows")
pub fn play_a(
  psz_sound : UInt64,
  hmod : UInt64,
  fdw_sound : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(play_sound_a(psz_sound, hmod, fdw_sound))
}

///|
#cfg(not(platform="windows"))
pub fn play_a(
  psz_sound : UInt64,
  hmod : UInt64,
  fdw_sound : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(psz_sound)
  ignore(hmod)
  ignore(fdw_sound)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `play_sound`")
pub fn play_w(
  sound_w_z : Bytes,
  hmod : UInt64,
  fdw_sound : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(sound_w_z)
  @Win32Runtime.result_from_bool(
    play_sound_w(@Win32Runtime.wide_cstr_ptr(sound_w_z), hmod, fdw_sound),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `play_sound`")
pub fn play_w(
  sound_w_z : Bytes,
  hmod : UInt64,
  fdw_sound : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(sound_w_z)
  ignore(hmod)
  ignore(fdw_sound)
  Ok(())
}

///|
#cfg(platform="windows")
pub fn snd_play_a(
  psz_sound : UInt64,
  fu_sound : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  @Win32Runtime.result_from_bool(snd_play_sound_a(psz_sound, fu_sound))
}

///|
#cfg(not(platform="windows"))
pub fn snd_play_a(
  psz_sound : UInt64,
  fu_sound : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(psz_sound)
  ignore(fu_sound)
  Ok(())
}

///|
#cfg(platform="windows")
#deprecated("use `snd_play_sound`")
pub fn snd_play_w(
  sound_w_z : Bytes,
  fu_sound : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  defer @Win32Runtime.keep_alive(sound_w_z)
  @Win32Runtime.result_from_bool(
    snd_play_sound_w(@Win32Runtime.wide_cstr_ptr(sound_w_z), fu_sound),
  )
}

///|
#cfg(not(platform="windows"))
#deprecated("use `snd_play_sound`")
pub fn snd_play_w(
  sound_w_z : Bytes,
  fu_sound : UInt32,
) -> Result[Unit, @Win32Runtime.Win32Error] {
  ignore(sound_w_z)
  ignore(fu_sound)
  Ok(())
}
