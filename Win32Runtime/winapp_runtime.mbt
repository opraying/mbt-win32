///|
/// Windows App Runtime for unpackaged WinUI 3 (`Microsoft.UI.Xaml.*`)
/// desktop applications: `WinAppRuntime::ensure` picks the packaged,
/// self-contained or system-installed runtime; `WinAppRuntimeDep` is the
/// dynamic dependency on an installed runtime package.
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

///|
extern "C" fn c_winapp_is_packaged() -> Int32 = "win32_winapp_is_packaged"

///|
#borrow(buf)
extern "C" fn c_winapp_exe_dir(buf : FixedArray[Byte], cap : Int32) -> Int32 = "win32_winapp_exe_dir"

///|
#borrow(out_hr)
extern "C" fn c_winapp_load_local(out_hr : FixedArray[Int32]) -> Int32 = "win32_winapp_load_local"

///|
#borrow(out_hr)
extern "C" fn c_winapp_bootstrap(
  major_minor : UInt32,
  show_ui : Int32,
  out_hr : FixedArray[Int32],
) -> Int32 = "win32_winapp_bootstrap"

///|
extern "C" fn c_winapp_prompt_install(major : UInt32, minor : UInt32) -> Int32 = "win32_winapp_prompt_install"

///|
/// The Windows App Runtime release this binding targets (major, minor).
pub let winapp_runtime_release : (UInt32, UInt32) = (1, 8)

///|
/// Where the Windows App Runtime of this process comes from.
#derive(Eq, Debug)
pub(all) enum WinAppRuntimeMode {
  /// The process has package identity (MSIX); the OS resolved the framework.
  Packaged
  /// Self-contained: `Microsoft.WindowsAppRuntime.dll` and the rest of the
  /// runtime ship next to the exe (directory given), activated reg-free.
  SelfContained(String)
  /// Framework-dependent: `Microsoft.WindowsAppRuntime.Bootstrap.dll` next to
  /// the exe found the installed runtime (Windows 10 1809+).
  Bootstrapped
  /// The system-installed runtime package attached by dynamic dependency
  /// (package full name).
  Attached(String)
}

///|
/// The Windows App Runtime a WinUI 3 process runs on. Get one with
/// `WinAppRuntime::ensure` before any `Microsoft.UI.Xaml` call.
pub struct WinAppRuntime {
  mode : WinAppRuntimeMode
  priv dep : WinAppRuntimeDep?
}

///|
fn exe_dir() -> String {
  let buf = FixedArray::make(2048, b'\x00')
  let n = c_winapp_exe_dir(buf, 2048)
  if n <= 0 {
    return ""
  }
  @utf8.decode(Bytes::makei(n, fn(i) { buf[i] })) catch {
    _ => ""
  }
}

///|
/// Make the Windows App Runtime available to this process, in order:
///
/// 1. packaged process (MSIX with a `PackageDependency`): nothing to do;
/// 2. self-contained: the runtime next to the exe is loaded and
///    `WindowsAppRuntime_EnsureIsLoaded` sets up reg-free activation (works
///    on Windows 10 1809+ without any installed runtime). The exe must embed
///    the runtime's activatable-class manifest (the `<file>` /
///    `<activatableClass>` list a self-contained Windows App SDK build
///    generates, e.g. `mt -manifest <manifest> -outputresource:<exe>;#1`):
///    without it `Application.Start` fails with `REGDB_E_CLASSNOTREG`
///    (0x80040154);
/// 3. framework-dependent: `Microsoft.WindowsAppRuntime.Bootstrap.dll` next
///    to the exe initializes the installed runtime (Windows 10 1809+); with
///    `prompt_install`, a missing runtime shows the runtime's own install
///    dialog;
/// 4. otherwise the installed runtime is attached (`attach_default`,
///    Windows 11+); with `prompt_install`, failure asks the user to install
///    the runtime and opens the official installer download.
///
/// A runtime or Bootstrap DLL next to the exe that fails raises instead of
/// trying the next step, so a broken package never runs on a different
/// runtime.
pub fn WinAppRuntime::ensure(
  prompt_install~ : Bool = false,
) -> WinAppRuntime raise Win32Failure {
  if c_winapp_is_packaged() == 1 {
    return { mode: Packaged, dep: None, }
  }
  let out_hr : FixedArray[Int32] = [0]
  match c_winapp_load_local(out_hr) {
    1 => return { mode: SelfContained(exe_dir()), dep: None, }
    0 => ()
    _ => raise Win32Failure::HResultError(out_hr[0])
  }
  let (major, minor) = winapp_runtime_release
  let show_ui = if prompt_install { 1 } else { 0 }
  match c_winapp_bootstrap((major << 16) | minor, show_ui, out_hr) {
    1 => return { mode: Bootstrapped, dep: None, }
    0 => ()
    _ => raise Win32Failure::HResultError(out_hr[0])
  }
  let dep = {
    errdefer (if prompt_install {
      ignore(c_winapp_prompt_install(major, minor))
    })
    WinAppRuntimeDep::attach_default()
  }
  { mode: Attached(dep.package_full_name()), dep: Some(dep), }
}

///|
/// A short description for logs and diagnostics: `packaged`,
/// `self-contained <dir>`, `bootstrap` or `installed <package full name>`.
pub fn WinAppRuntimeMode::label(self : WinAppRuntimeMode) -> String {
  match self {
    Packaged => "packaged"
    SelfContained(dir) => "self-contained \{dir}"
    Bootstrapped => "bootstrap"
    Attached(name) => "installed \{name}"
  }
}

///|
pub fn WinAppRuntime::mode(self : WinAppRuntime) -> WinAppRuntimeMode {
  self.mode
}

///|
/// Release the dynamic dependency, if one was attached. An app-local or
/// packaged runtime stays loaded for the life of the process.
pub fn WinAppRuntime::close(self : WinAppRuntime) -> Unit {
  match self.dep {
    Some(dep) => dep.close()
    None => ()
  }
}
