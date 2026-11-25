///|
/// - **Overlay**: c-procedural
///
/// Typed helpers over Dwrite sys bindings (`dwrite.lib`).
/// Note: `iid_id_write_factory`, `iid_id_write_text_format` and
/// `IDWriteFactory` / `IDWriteTextFormat` are auto-projected in
/// `dwrite.generated.mbt`.

///|
/// Alias for auto-projected `iid_id_write_factory()` (`{b859ee5a-d838-4b5b-a2e8-1adc7d93db48}`).
pub fn iid_idwrite_factory() -> @Win32Runtime.Guid {
  iid_id_write_factory()
}

///|
#cfg(platform="windows")
pub fn create_factory(
  factory_type : Int32,
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  let hr = d_write_create_factory(factory_type, iid.to_bytes(), out)
  @Win32Runtime.check_hresult(hr)
  match @Win32Runtime.ComPtr::from_raw(@Win32Runtime.read_u64_le(out, 0)) {
    Some(p) => p
    None => {
      @Win32Runtime.check_hresult(0x80004003U.reinterpret_as_int())
      abort("unreachable")
    }
  }
}

///|
#cfg(not(platform="windows"))
pub fn create_factory(
  factory_type : Int32,
  iid : @Win32Runtime.Guid,
) -> @Win32Runtime.ComPtr raise @Win32Runtime.Win32Failure {
  ignore(factory_type)
  ignore(iid)
  @Win32Runtime.check_hresult(0x80004001U.reinterpret_as_int())
  abort("unreachable")
}

///|
/// Create a typed DirectWrite factory interface `T` (e.g. `IDWriteFactory`,
/// `IDWriteFactory5`) using `T::iid()` and `T::from_com_ptr(...)`.
pub fn[T : @Win32Runtime.IsComInterface] create_factory_as(
  factory_type : Int32,
) -> T raise @Win32Runtime.Win32Failure {
  T::from_com_ptr(create_factory(factory_type, T::iid()))
}

///|
/// `IDWriteFactory::GetSystemFontCollection` returning an owned
/// `IDWriteFontCollection` (release it with `.release()`).
pub fn IDWriteFactory::system_font_collection(
  self : IDWriteFactory,
  check_for_updates~ : Bool = false,
) -> IDWriteFontCollection raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  @Win32Runtime.check_hresult(
    self.get_system_font_collection(
      @Win32Runtime.bytes_ptr(out),
      if check_for_updates {
        1
      } else {
        0
      },
    ),
  )
  match @Win32Runtime.ComPtr::from_raw(@Win32Runtime.read_u64_le(out, 0)) {
    Some(p) => IDWriteFontCollection::from_com_ptr(p)
    None => {
      @Win32Runtime.check_hresult(0x80004003U.reinterpret_as_int())
      abort("unreachable")
    }
  }
}

///|
/// `IDWriteFactory::CreateTextFormat` against `self.system_font_collection()`,
/// releasing the temporary font collection before returning.
pub fn IDWriteFactory::create_system_text_format(
  self : IDWriteFactory,
  font_family : String,
  font_size : Float,
  weight~ : Int32 = DWRITE_FONT_WEIGHT_NORMAL,
  style~ : Int32 = DWRITE_FONT_STYLE_NORMAL,
  stretch~ : Int32 = DWRITE_FONT_STRETCH_NORMAL,
  locale~ : String = "en-us",
) -> IDWriteTextFormat raise @Win32Runtime.Win32Failure {
  let fonts = self.system_font_collection()
  defer ignore(fonts.release())
  self.create_text_format_checked(
    font_family,
    fonts,
    weight,
    style,
    stretch,
    font_size,
    locale,
  )
}