///|
/// Smoke for `@Win32Runtime` pointer helpers (`bytes_ptr` / `cstr_ptr` /
/// `wide_cstr_ptr`) and CreateFile-oriented `@Foundation` share / disposition
/// constants. Generate/check on any host; on Windows also resolves a real
/// `GetModuleHandleA` via `cstr_ptr`.
#cfg(platform="windows")
fn smoke() -> Unit {
  let narrow = b"kernel32.dll\x00"
  let p = @Win32Runtime.cstr_ptr(narrow)
  println("cstr_ptr(kernel32.dll)=\{p}")
  let k32 = @Libloaderapi.get_module_handle_a(p)
  println("GetModuleHandleA=\{k32}")

  // UTF-16LE "hi\0" — address only here (no *W call required for the smoke).
  let wide = b"\x68\x00\x69\x00\x00\x00"
  let wp = @Win32Runtime.wide_cstr_ptr(wide)
  println("wide_cstr_ptr(L\"hi\")=\{wp}")
  println("wide_cstr_ptr non-null=\{wp != @Win32Runtime.null_ptr()}")

  let scratch = Bytes::make(4, 0)
  let sp = @Win32Runtime.bytes_ptr(scratch)
  println("bytes_ptr(scratch4)=\{sp}")

  // CreateFile triad constants are linkable (values only on this smoke).
  let share = @Foundation.FILE_SHARE_READ | @Foundation.FILE_SHARE_WRITE
  println("FILE_SHARE_READ|WRITE=\{share}")
  println("OPEN_EXISTING=\{@Foundation.OPEN_EXISTING}")
  println("FILE_ATTRIBUTE_NORMAL=\{@Foundation.FILE_ATTRIBUTE_NORMAL}")
  println("hresult_ok(S_OK)=\{@Win32Runtime.hresult_ok(0)}")
  println("succeeded(S_FALSE)=\{@Win32Runtime.succeeded(1)}")
}

///|
#cfg(not(platform="windows"))
fn smoke() -> Unit {
  println("ptr_smoke: generate on Mac; run on Windows (MSVC + vcvars64)")
  // Keep `@Libloaderapi` live when the Windows-only GetModuleHandleA path is cfg'd out.
  let _ = @Libloaderapi.WIN32_PACKAGE
  let narrow = b"kernel32.dll\x00"
  let p = @Win32Runtime.cstr_ptr(narrow)
  println("cstr_ptr non-null=\{p != @Win32Runtime.null_ptr()}")
  let wide = b"\x68\x00\x69\x00\x00\x00"
  let wp = @Win32Runtime.wide_cstr_ptr(wide)
  println("wide_cstr_ptr non-null=\{wp != 0UL}")
  let scratch = Bytes::make(8, 0)
  let sp = @Win32Runtime.bytes_ptr(scratch)
  println(
    "bytes_ptr==cstr_ptr same buf=\{sp == @Win32Runtime.bytes_ptr(scratch)}",
  )
  println("FILE_SHARE_READ=\{@Foundation.FILE_SHARE_READ}")
  println("OPEN_EXISTING=\{@Foundation.OPEN_EXISTING}")
  println("hresult_ok(0)=\{@Win32Runtime.hresult_ok(0)}")
  println("succeeded(-1)=\{@Win32Runtime.succeeded(-1)}")
}

///|
fn main {
  smoke()
}
