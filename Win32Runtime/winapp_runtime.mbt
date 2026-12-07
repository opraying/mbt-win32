///|
/// Pure-code Windows App Runtime dynamic dependency handle for unpackaged
/// WinUI 3 (`Microsoft.UI.Xaml.*`) desktop applications.
///
/// Wraps `kernelbase.dll!TryCreatePackageDependency` + `AddPackageDependency`
/// so native executables can activate WinUI 3 without MSIX packaging or
/// `Microsoft.WindowsAppRuntime.Bootstrap.dll`.
pub struct WinAppRuntimeDep {
  mut raw : UInt64
  full_name : String
}

///|
#borrow(family, out_hr)
extern "C" fn c_winapp_dep_attach(
  family : Bytes,
  family_len : Int32,
  min_major : UInt16,
  out_hr : FixedArray[Int32],
) -> UInt64 = "win32_winapp_dep_attach"

///|
#borrow(buf)
extern "C" fn c_winapp_dep_full_name(
  handle : UInt64,
  buf : FixedArray[Byte],
  cap : Int32,
) -> Int32 = "win32_winapp_dep_full_name"

///|
extern "C" fn c_winapp_dep_close(handle : UInt64) -> Unit = "win32_winapp_dep_close"

///|
/// Default Windows App Runtime package family candidates probed in order by
/// `WinAppRuntimeDep::attach_default()`.
pub let default_winapp_runtime_families : ReadOnlyArray[(String, UInt16)] = [
  ("Microsoft.WindowsAppRuntime.1.8_8wekyb3d8bbwe", (8000 : UInt16)),
  ("Microsoft.WindowsAppRuntime.1.7_8wekyb3d8bbwe", (7000 : UInt16)),
  ("Microsoft.WindowsAppRuntime.1.6_8wekyb3d8bbwe", (6000 : UInt16)),
  ("Microsoft.WindowsAppRuntime.2_8wekyb3d8bbwe", (2 : UInt16)),
]

///|
/// Attach a specific Windows App Runtime package family to the current process.
/// Raises `Win32Failure::RequiresWindows` on non-Windows hosts or Windows builds
/// without the Dynamic Dependency API.
pub fn WinAppRuntimeDep::attach(
  family_name : String,
  min_major~ : UInt16 = (0 : UInt16),
) -> WinAppRuntimeDep raise Win32Failure {
  let bytes = @utf8.encode(family_name)
  let out_hr : FixedArray[Int32] = [0]
  let raw = c_winapp_dep_attach(bytes, bytes.length(), min_major, out_hr)
  if raw == 0UL {
    let hr = out_hr[0]
    if hr == -2147467263 {
      // E_NOTIMPL (0x80004001) on non-Windows or unsupported OS builds
      raise Win32Failure::RequiresWindows(
        "TryCreatePackageDependency",
        22000,
        os_build(),
      )
    }
    raise Win32Failure::HResultError(hr)
  }
  let buf = FixedArray::make(512, b'\x00')
  let n = c_winapp_dep_full_name(raw, buf, 512)
  let name = if n > 0 {
    let out = Bytes::makei(n, fn(i) { buf[i] })
    @utf8.decode(out) catch {
      _ => ""
    }
  } else {
    ""
  }
  { raw, full_name: name, }
}

///|
/// Probe installed Windows App Runtime packages (`1.8` → `1.7` → `1.6` → `2`)
/// and attach the first available runtime to the current process.
pub fn WinAppRuntimeDep::attach_default() -> WinAppRuntimeDep raise Win32Failure {
  let mut last_err : Win32Failure = Win32Failure::RequiresWindows(
    "TryCreatePackageDependency",
    22000,
    os_build(),
  )
  for pair in default_winapp_runtime_families {
    let (family, min_major) = pair
    let res : Result[WinAppRuntimeDep, Win32Failure] = Ok(
      WinAppRuntimeDep::attach(family, min_major~),
    ) catch {
      e => Err(e)
    }
    match res {
      Ok(dep) => return dep
      Err(Win32Failure::RequiresWindows(_, _, _) as e) => raise e
      Err(e) => last_err = e
    }
  }
  raise last_err
}

///|
/// Package full name of the attached Windows App Runtime (e.g.
/// `Microsoft.WindowsAppRuntime.1.8_8000.994.2142.0_x64__8wekyb3d8bbwe`).
pub fn WinAppRuntimeDep::package_full_name(self : WinAppRuntimeDep) -> String {
  self.full_name
}

///|
/// True while this dynamic dependency handle is still attached.
pub fn WinAppRuntimeDep::is_attached(self : WinAppRuntimeDep) -> Bool {
  self.raw != 0UL
}

///|
/// Detach and delete the process-scoped package dependency. Safe to call
/// multiple times.
pub fn WinAppRuntimeDep::close(self : WinAppRuntimeDep) -> Unit {
  if self.raw != 0UL {
    c_winapp_dep_close(self.raw)
    self.raw = 0UL
  }
}
