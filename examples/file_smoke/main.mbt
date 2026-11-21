///|
/// Smoke for the W2 package wave: Fileapi / Processenv / Memoryapi /
/// Debugapi / Stringapiset. Generate on any host; run on Windows + MSVC.

#cfg(platform="windows")
fn smoke() -> Unit {
  let ansi = @Fileapi.are_file_apis_ansi()
  println("AreFileApisANSI=\{ansi}")

  let attrs = @Win32Runtime.with_cstr("C:\\", p => @Fileapi.get_file_attributes_a(p))
  println("GetFileAttributesA(C:\\)=\{attrs}")

  let tmp = Bytes::make(520, 0)
  let ntmp = @Fileapi.get_temp_path_a(260U, @Win32Runtime.bytes_ptr(tmp))
  @Win32Runtime.keep_alive(tmp)
  println("GetTempPathA len=\{ntmp}")

  let cwd = Bytes::make(520, 0)
  let ncwd = @Processenv.get_current_directory_a(260U, @Win32Runtime.bytes_ptr(cwd))
  @Win32Runtime.keep_alive(cwd)
  println("GetCurrentDirectoryA len=\{ncwd}")

  let stdout_h = @Processenv.get_std_handle(0xFFFFFFF5U) // STD_OUTPUT_HANDLE ((DWORD)-11)
  println("GetStdHandle(STD_OUTPUT)=\{stdout_h}")

  let large = @Memoryapi.get_large_page_minimum()
  println("GetLargePageMinimum=\{large}")

  let dbg = @Debugapi.is_debugger_present()
  println("IsDebuggerPresent=\{dbg}")
  @Win32Runtime.with_cstr("mbt-windows file_smoke", p => @Debugapi.output_debug_string_a(p))

  // CP_ACP=0; fixed out buffer.
  let wide = Bytes::make(16, 0)
  let wrote = @Win32Runtime.with_cstr("hi", src_p => {
    @Stringapiset.multi_byte_to_wide_char(
      0U,
      0,
      src_p,
      -1,
      @Win32Runtime.bytes_ptr(wide),
      8,
    )
  })
  @Win32Runtime.keep_alive(wide)
  println("MultiByteToWideChar wrote=\{wrote} decoded=\{@Win32Runtime.from_wide_cstr(wide)}")
}

#cfg(not(platform="windows"))
fn smoke() -> Unit {
  println("file_smoke: generate on Mac; run on Windows (MSVC + vcvars64)")
}

///|
fn main {
  smoke()
}
