///|
/// Smoke for the W2 package wave: Fileapi / Processenv / Memoryapi /
/// Debugapi / Stringapiset. Generate on any host; run on Windows + MSVC.
#cfg(platform="windows")
fn smoke() -> Unit {
  let ansi = @Fileapi.are_file_apis_ansi()
  println("AreFileApisANSI=\{ansi}")

  let attrs = @Win32Runtime.with_cstr("C:\\", p => {
    @Fileapi.get_file_attributes_a(p)
  })
  println("GetFileAttributesA(C:\\)=\{attrs}")

  let tmp = Bytes::make(520, 0)
  let ntmp = @Fileapi.get_temp_path_a(260U, @Win32Runtime.bytes_ptr(tmp))
  @Win32Runtime.keep_alive(tmp)
  println("GetTempPathA len=\{ntmp}")

  let cwd = Bytes::make(520, 0)
  let ncwd = @Processenv.get_current_directory_a(
    260U,
    @Win32Runtime.bytes_ptr(cwd),
  )
  @Win32Runtime.keep_alive(cwd)
  println("GetCurrentDirectoryA len=\{ncwd}")

  let stdout_h = @Processenv.get_std_handle_sys(0xFFFFFFF5U) // STD_OUTPUT_HANDLE ((DWORD)-11)
  println("GetStdHandle(STD_OUTPUT)=\{stdout_h}")

  let large = @Memoryapi.get_large_page_minimum()
  println("GetLargePageMinimum=\{large}")

  let dbg = @Debugapi.is_debugger_present()
  println("IsDebuggerPresent=\{dbg}")
  @Win32Runtime.with_cstr("mbt-win32 file_smoke", p => {
    @Debugapi.output_debug_string_a(p)
  })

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
  println(
    "MultiByteToWideChar wrote=\{wrote} decoded=\{@Win32Runtime.from_wide_cstr(wide)}",
  )
  typed_file_roundtrip()
}

///|
/// Generated idiomatic wrappers (`[typed]` in Fileapi/translation-config.toml):
/// String paths, `raise Win32Failure`, [Out] values returned.
#cfg(platform="windows")
fn typed_file_roundtrip() -> Unit {
  let dir = @Fileapi.temp_path_string() +
    "mbt-typed-\{@Sysinfoapi.tick_ms()}-ü"
  let path = dir + "\\probe.bin"
  try {
    @Fileapi.create_directory(dir)
    // GENERIC_READ | GENERIC_WRITE, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL
    let h = @Fileapi.create_file(path, 0xC0000000U, 0U, 2U, 0x80U)
    let pos = @Fileapi.set_file_pointer_ex(h, 4096L, 0U) // FILE_BEGIN
    @Fileapi.set_end_of_file(h)
    let size = @Fileapi.get_file_size_ex(h)
    @Fileapi.flush_file_buffers(h)
    @Handleapi.close_handle(h)
    let (avail, total, _) = @Fileapi.get_disk_free_space_ex(directory_name=dir)
    let attrs = @Fileapi.get_file_attributes(path)
    @Fileapi.delete_file(path)
    // Failure path: the error carries GetLastError (ERROR_FILE_NOT_FOUND = 2).
    let missing = try @Fileapi.delete_file(path) catch {
      e => e.code()
    } noraise {
      _ => 0U
    }
    @Fileapi.remove_directory(dir)
    if pos != 4096L ||
      size != 4096L ||
      missing != 2U ||
      avail == 0UL ||
      total < avail {
      abort(
        "typed file roundtrip mismatch: pos=\{pos} size=\{size} missing=\{missing}",
      )
    }
    println(
      "typed file roundtrip ok: size=\{size} attrs=\{attrs} missing_err=\{missing} disk_total>0=\{total > 0UL}",
    )
  } catch {
    e => abort("typed file roundtrip failed: \{e}")
  }
}

///|
#cfg(not(platform="windows"))
fn smoke() -> Unit {
  println("file_smoke: generate on Mac; run on Windows (MSVC + vcvars64)")
}

///|
fn main {
  smoke()
}
