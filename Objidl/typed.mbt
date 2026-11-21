///|
/// Typed helpers over the `IPersistFile` projection in `objidl.generated.mbt`.

///|
/// `STGM_READ`: default open mode for `IPersistFile::load_from`.
pub const STGM_READ : UInt32 = 0U

///|
/// `IPersistFile::Save(path, remember)`; raises on a failing `HRESULT`.
#cfg(platform="windows")
pub fn IPersistFile::save_to(
  self : IPersistFile,
  path : String,
  remember~ : Bool = true,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hr = @Win32Runtime.with_wide_cstr(path, fn(p) {
    self.save(p, if remember { 1 } else { 0 })
  })
  @Win32Runtime.check_hresult(hr)
}

///|
#cfg(not(platform="windows"))
pub fn IPersistFile::save_to(
  self : IPersistFile,
  path : String,
  remember~ : Bool = true,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(path)
  ignore(remember)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}

///|
/// `IPersistFile::Load(path, mode)` (`mode` = `STGM_*`, default `STGM_READ`).
#cfg(platform="windows")
pub fn IPersistFile::load_from(
  self : IPersistFile,
  path : String,
  mode~ : UInt32 = STGM_READ,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hr = @Win32Runtime.with_wide_cstr(path, fn(p) { self.load(p, mode) })
  @Win32Runtime.check_hresult(hr)
}

///|
#cfg(not(platform="windows"))
pub fn IPersistFile::load_from(
  self : IPersistFile,
  path : String,
  mode~ : UInt32 = STGM_READ,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(path)
  ignore(mode)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}
