///|
/// WinRT runtime smoke test:
/// - Verifies `HString` Unicode round-trip (ASCII, CJK, emoji surrogate pairs, empty)
///   and leak-free `live_hstrings() == 0` on all platforms.
/// - On Windows 11 x64 MSVC: initializes WinRT MTA via `Roapi.ro_init_mta()`,
///   activates real WinRT class `"Windows.Foundation.Collections.PropertySet"` via
///   `Roapi.ro_activate_instance`, queries `IInspectable::GetRuntimeClassName` via
///   `Roapi.inspectable_runtime_class_name`, verifies `QueryInterface(iid_iunknown())`,
///   releases all `ComPtr`s, asserts `live_com_ptrs() == 0` and `live_hstrings() == 0`,
///   and calls `Roapi.ro_uninit()`.

///|
fn check_hstring_roundtrip() -> Unit {
  let samples = [
    "",
    "Windows.Foundation.Collections.PropertySet",
    "你好WinRT・日本語",
    "Emoji 🚀🎉🦀 surrogate pairs",
  ]
  for s in samples {
    let h = try {
      @Win32Runtime.HString::from_string(s)
    } catch {
      e => abort("HString::from_string failed for \{s}: \{e}")
    }
    if s.length() == 0 {
      if !h.is_empty() || h.raw_ptr() != 0UL {
        h.delete()
        abort("Expected empty HString for empty input")
      }
    } else if h.is_empty() || h.raw_ptr() == 0UL {
      h.delete()
      abort("Expected non-empty HString for \{s}")
    }
    let back = h.to_string()
    h.delete()
    if back != s {
      abort("HString round-trip mismatch: expected '\{s}', got '\{back}'")
    }
  }
  let live_h = @Win32Runtime.live_hstrings()
  if live_h != 0 {
    abort("HString leak detected: live_hstrings=\{live_h}")
  }
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  try {
    @Roapi.ro_init_mta()
  } catch {
    e => abort("ro_init_mta failed: \{e}")
  }

  check_hstring_roundtrip()

  let target_class = "Windows.Foundation.Collections.PropertySet"
  let obj = try {
    @Roapi.ro_activate_instance(target_class)
  } catch {
    e => {
      @Roapi.ro_uninit()
      abort("ro_activate_instance(\{target_class}) failed: \{e}")
    }
  }

  let runtime_class = try {
    @Roapi.inspectable_runtime_class_name(obj)
  } catch {
    e => {
      let _ = obj.release()
      @Roapi.ro_uninit()
      abort("inspectable_runtime_class_name failed: \{e}")
    }
  }
  if runtime_class != target_class {
    let _ = obj.release()
    @Roapi.ro_uninit()
    abort(
      "RuntimeClassName mismatch: expected '\{target_class}', got '\{runtime_class}'",
    )
  }

  let unk = try {
    obj.query_interface(@Win32Runtime.iid_iunknown())
  } catch {
    e => {
      let _ = obj.release()
      @Roapi.ro_uninit()
      abort("QueryInterface(IUnknown) failed: \{e}")
    }
  }
  if unk.is_null() {
    let _ = unk.release()
    let _ = obj.release()
    @Roapi.ro_uninit()
    abort("QueryInterface(IUnknown) returned null")
  }

  let _ = unk.release()
  let _ = obj.release()

  let live_com = @Win32Runtime.live_com_ptrs()
  let live_hstr = @Win32Runtime.live_hstrings()
  @Roapi.ro_uninit()

  if live_com != 0L {
    abort("ComPtr leak detected: live_com_ptrs=\{live_com}")
  }
  if live_hstr != 0 {
    abort("HString leak detected: live_hstrings=\{live_hstr}")
  }

  println(
    "winrt_smoke ok: class=\{runtime_class} live_com=\{live_com} live_hstr=\{live_hstr}",
  )
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  if @Roapi.RO_INIT_SINGLETHREADED != 0 || @Roapi.RO_INIT_MULTITHREADED != 1 {
    abort("Roapi RO_INIT_* constant mismatch")
  }
  check_hstring_roundtrip()
  let live_com = @Win32Runtime.live_com_ptrs()
  let live_hstr = @Win32Runtime.live_hstrings()
  if live_com != 0L {
    abort("Expected live_com_ptrs == 0, got \{live_com}")
  }
  if live_hstr != 0 {
    abort("Expected live_hstrings == 0, got \{live_hstr}")
  }
  println(
    "winrt_smoke: run on Windows (MSVC + vcvars64); HString Unicode round-trip ok (live_com=\{live_com} live_hstr=\{live_hstr})",
  )
}

///|
fn main {
  run_smoke()
}
