///|
/// Typed WinRT projection smoke (Wave 7):
///  - WinRT enums as MoonBit enums (`CreationCollisionOption`, `Unrecognized`
///    fallback) and [Flags] enums as newtypes (`FileAttributes`, `|`, Show);
///  - async methods returning `@Win32Runtime.AsyncOperation[T]`: `wait`
///    with a typed result, `on_completed` callbacks (run under the GIL on a
///    pool thread), HRESULT + message errors, timeout and cancel;
///  - overload families merged into one method with optional labelled args
///    (`create_folder_async(name, options?)`, `delete_async(option?)`);
///  - typed Win32 out-buffers as `FixedArray[Byte]` (`wide_buffer` +
///    `from_wide_fixed`);
///  - zero leaked COM pointers / HSTRINGs / delegates / native handlers.

///|
/// Pure enum / flags checks (host and Windows).
fn enum_checks() -> String {
  let opt = @Windows_Storage.CreationCollisionOption::OpenIfExists
  if opt.to_int() != 3 ||
    @Windows_Storage.CreationCollisionOption::from_int(1) != ReplaceExisting ||
    @Windows_Storage.CreationCollisionOption::from_int(99) != Unrecognized(99) ||
    opt.to_string() != "OpenIfExists" {
    abort("CreationCollisionOption mismatch: \{opt} \{opt.to_int()}")
  }
  let attrs = @Windows_Storage.FileAttributes::read_only() |
    @Windows_Storage.FileAttributes::archive()
  if attrs.bits() != 33U ||
    !attrs.contains(@Windows_Storage.FileAttributes::archive()) ||
    attrs.contains(@Windows_Storage.FileAttributes::directory()) ||
    attrs.to_string() != "ReadOnly | Archive" ||
    @Windows_Storage.FileAttributes::from_bits(0x10010U).to_string() !=
    "Directory | 0x10000" {
    abort("FileAttributes mismatch: \{attrs}")
  }
  let st = @Win32Runtime.AsyncStatus::from_int(2)
  if st != Some(Canceled) || @Win32Runtime.AsyncStatus::Error.to_int() != 3 {
    abort("AsyncStatus mismatch")
  }
  "enums=\{opt}/\{attrs}"
}

///|
fn counters() -> String {
  "com=\{@Win32Runtime.live_com_ptrs()} hs=\{@Win32Runtime.live_hstrings()} dlg=\{@Win32Runtime.live_winrt_delegates()} dlg_slots=\{@Win32Runtime.live_winrt_delegate_handlers()} async_handlers=\{@Win32Runtime.live_winrt_async_handlers()}"
}

///|
fn is_clean() -> Bool {
  @Win32Runtime.live_com_ptrs() == 0L &&
  @Win32Runtime.live_hstrings() == 0 &&
  @Win32Runtime.live_winrt_delegates() == 0L &&
  @Win32Runtime.live_winrt_delegate_handlers() == 0 &&
  @Win32Runtime.live_winrt_async_handlers() == 0L
}

///|
/// Canceled operations drop their completion delegates when WinRT finishes
/// them on a pool thread, so allow a short settle time.
fn assert_clean(stage : String) -> Unit {
  let mut spins = 0
  while !is_clean() && spins < 500 {
    @Win32Runtime.sleep_gil_released(10)
    spins += 1
  }
  if !is_clean() {
    abort("\{stage}: leak \{counters()}")
  }
}

///|
#cfg(platform="windows")
fn strip_trailing_backslash(s : String) -> String {
  match s.strip_suffix("\\") {
    Some(v) => v.to_owned()
    None => s
  }
}

///|
#cfg(platform="windows")
/// `HResultError` code (hex) and its system message.
fn describe(e : @Win32Runtime.Win32Failure) -> (Int32, String) {
  match e {
    HResultError(hr) => (hr, e.message())
    _ => abort("expected HResultError, got \{e}")
  }
}

///|
#cfg(platform="windows")
fn storage_checks() -> String raise @Win32Runtime.Win32Failure {
  let timeout = 15000U
  let tmp = strip_trailing_backslash(@Fileapi.temp_path_string())
  let statics = @Windows_Storage.storage_folder_statics()
  defer statics.release()
  // wait() with a typed result.
  let op = statics.get_folder_from_path_op(tmp)
  let root = op.wait(timeout_ms=timeout)
  if op.status() != Completed {
    abort("status after wait: \{op.status()}")
  }
  op.release()
  defer root.release()
  // Merged overloads + typed enum argument.
  let name = "mbt_winrt_enum_async_smoke"
  let mk = root.create_folder_op(name, options=ReplaceExisting)
  let sub = mk.wait(timeout_ms=timeout)
  mk.release()
  let item = @Windows_Storage.IStorageItem::query(sub.as_com())
  let attrs = item.attributes()
  if !attrs.contains(@Windows_Storage.FileAttributes::directory()) {
    abort("folder attributes: \{attrs}")
  }
  // on_completed: the callback runs on a WinRT pool thread under the GIL
  // while this thread parks with the GIL released.
  let got : Ref[String] = { val: "", }
  let mkfile = sub.create_file_op("a.txt", options=GenerateUniqueName)
  mkfile.on_completed(r => {
    match r {
      Ok(file) => {
        got.val = "ok"
        ignore(file.release())
      }
      Err(e) => got.val = "err \{e}"
    }
  })
  let mut spins = 0
  while got.val == "" && spins < 1500 {
    @Win32Runtime.sleep_gil_released(10)
    spins += 1
  }
  mkfile.release()
  if got.val != "ok" {
    abort("on_completed: '\{got.val}'")
  }
  // Error path: FailIfExists on an existing folder -> HRESULT + message.
  let dup = root.create_folder_op(name, options=FailIfExists)
  let (dup_hr, dup_msg) = try {
    ignore(dup.wait(timeout_ms=timeout))
    abort("FailIfExists did not raise")
  } catch {
    e => describe(e)
  }
  if dup.status() != Error || dup.error_code() != dup_hr {
    abort("dup status \{dup.status()} error_code=\{dup.error_code()}")
  }
  dup.release()
  // Missing folder: raises from the operation (or synchronously).
  let (miss_hr, miss_msg) = try {
    let m = statics.get_folder_from_path_op(tmp + "\\mbt_missing_7c41\\x")
    defer m.release()
    ignore(m.wait(timeout_ms=timeout))
    abort("missing folder did not raise")
  } catch {
    e => describe(e)
  }
  if dup_hr >= 0 || miss_hr >= 0 || dup_msg == "" || miss_msg == "" {
    abort(
      "error details: dup=\{dup_hr} '\{dup_msg}' missing=\{miss_hr} '\{miss_msg}'",
    )
  }
  // Merged IAsyncAction overload with an enum option.
  let del = item.delete_op(option=PermanentDelete)
  del.wait(timeout_ms=timeout)
  del.release()
  item.release()
  sub.release()
  "attrs=\{attrs} dup=0x\{dup_hr.reinterpret_as_uint().to_string(radix=16)} ('\{dup_msg.trim().to_owned()}') missing=0x\{miss_hr.reinterpret_as_uint().to_string(radix=16)}"
}

///|
/// Timeout, explicit cancel and a callback dropped before completion on a slow
/// operation (enumerating System32).
#cfg(platform="windows")
fn cancel_checks(windir : String) -> String raise @Win32Runtime.Win32Failure {
  let statics = @Windows_Storage.storage_folder_statics()
  defer statics.release()
  let fop = statics.get_folder_from_path_op(windir + "\\System32")
  let sys32 = fop.wait(timeout_ms=15000)
  fop.release()
  defer sys32.release()
  // wait(timeout_ms=0): times out (and cancels) unless already done.
  let a = sys32.get_files_op()
  let timeout = outcome(() => ignore(a.wait(timeout_ms=0).release()))
  a.release()
  // cancel() then wait(): E_ASYNC_CANCELED unless it won the race.
  let b = sys32.get_files_op()
  b.cancel()
  let canceled = outcome(() => ignore(b.wait(timeout_ms=15000).release()))
  b.release()
  // Callback dropped by release() before completion never runs.
  let ran : Ref[Bool] = { val: false, }
  let c = sys32.get_files_op()
  c.on_completed(r => {
    ran.val = true
    match r {
      Ok(v) => ignore(v.release())
      Err(_) => ()
    }
  })
  c.release()
  @Win32Runtime.sleep_gil_released(50)
  "timeout0=\{timeout} cancel=\{canceled} dropped_callback_ran=\{ran.val}"
}

///|
#cfg(platform="windows")
/// "completed" / "timeout" / "canceled" for a wait that may lose a race.
fn outcome(f : () -> Unit raise @Win32Runtime.Win32Failure) -> String {
  try {
    f()
    "completed"
  } catch {
    HResultError(hr) if hr == @Win32Runtime.E_ASYNC_TIMEOUT => "timeout"
    HResultError(hr) if hr == @Win32Runtime.E_ASYNC_CANCELED => "canceled"
    e => abort("unexpected: \{e}")
  }
}

///|
/// Typed Win32 out-buffers are `FixedArray[Byte]` (no Bytes copy).
#cfg(platform="windows")
fn buffer_checks() -> (String, String) raise @Win32Runtime.Win32Failure {
  let path = @Win32Runtime.wide_buffer(260)
  @Shlobj_core.sh_get_folder_path(0x24, path) // CSIDL_WINDOWS
  let windir = @Win32Runtime.from_wide_fixed(path)
  if !windir.to_lower().has_suffix("windows") {
    abort("SHGetFolderPathW(CSIDL_WINDOWS) = '\{windir}'")
  }
  let year = @Win32Runtime.wide_buffer(16)
  let n = @Datetimeapi.get_date_format_ex(16, format="yyyy", date_str=year)
  let y = @Win32Runtime.from_wide_fixed(year)
  if n != 5 || y.length() != 4 {
    abort("GetDateFormatEx(yyyy) = \{n} '\{y}'")
  }
  (windir, y)
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  let enums = enum_checks()
  let (windir, year) = buffer_checks() catch {
    e => abort("buffer checks failed: \{e}")
  }
  @Roapi.ro_init_mta() catch {
    e => abort("ro_init_mta failed: \{e}")
  }
  let storage = storage_checks() catch {
    e => abort("storage checks failed: \{e}")
  }
  let cancel = cancel_checks(windir) catch {
    e => abort("cancel checks failed: \{e}")
  }
  assert_clean("after WinRT calls")
  @Roapi.ro_uninit()
  println(
    "winrt_enum_async_smoke ok: \{enums} \{storage} \{cancel} windir=\{windir} year=\{year} \{counters()}",
  )
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  let enums = enum_checks()
  assert_clean("host")
  println(
    "winrt_enum_async_smoke: run on Windows (MSVC + vcvars64); \{enums} \{counters()}",
  )
}

///|
fn main {
  run_smoke()
}
