///|
/// Non-interactive Shell / COM smoke:
/// - `SHGetKnownFolderPath` (LocalAppData, Documents, System) + `CoTaskMemFree`
/// - `SHCreateItemFromParsingName` → `IShellItem::GetDisplayName`
/// - `CLSID_ShellLink` → `IShellLinkW` set path/description/arguments →
///   `IPersistFile::Save` (%TEMP%\\mbt-smoke.lnk) → new ShellLink →
///   `IPersistFile::Load` → read back equal → delete the file
/// - Shlwapi `PathCombineW` / `PathFileExistsW` String helpers
/// Asserts `live_com_ptrs() == 0` and `live_handles() == 0`.

///|
#cfg(platform="windows")
fn same_path(a : String, b : String) -> Bool {
  a == b || a.to_lower() == b.to_lower()
}

///|
#cfg(platform="windows")
fn run_shell() -> String raise @Win32Runtime.Win32Failure {
  // 1. Known folders.
  let local_dir = @Shlobj_core.known_folder_path(
    @Knownfolders.folderid_local_app_data(),
  )
  let docs = @Shlobj_core.known_folder_path(@Knownfolders.folderid_documents())
  let system = @Shlobj_core.known_folder_path(@Knownfolders.folderid_system())
  if local_dir == "" || docs == "" || system == "" {
    abort("known_folder_path returned an empty path")
  }
  if !@Shlwapi.path_exists(local_dir) {
    abort("LocalAppData does not exist: \{local_dir}")
  }

  // 2. IShellItem display names.
  let item = @Shobjidl_core.shell_item_from_path(local_dir)
  let fs_path = item.display_name(@Shobjidl_core.SIGDN_FILESYSPATH)
  let normal = item.display_name(@Shobjidl_core.SIGDN_NORMALDISPLAY)
  ignore(item.release())
  if !same_path(fs_path, local_dir) {
    abort("SIGDN_FILESYSPATH mismatch: \{fs_path} vs \{local_dir}")
  }
  if normal == "" {
    abort("SIGDN_NORMALDISPLAY empty")
  }

  // 3. Shortcut roundtrip.
  let lnk = @Shlwapi.path_combine(@Fileapi.temp_path_string(), "mbt-smoke.lnk")
  let target = @Shlwapi.path_combine(system, "notepad.exe")
  let desc = "mbt-windows shell_smoke shortcut"
  let args = "--mbt-smoke 42"
  let link = @Shobjidl_core.shell_link_new()
  link.put_target_path(target)
  link.put_description(desc)
  link.put_arguments(args)
  let pf : @Objidl.IPersistFile = link.persist_file()
  pf.save_to(lnk)
  ignore(pf.release())
  ignore(link.release())
  if !@Shlwapi.path_exists(lnk) {
    abort("shortcut not written: \{lnk}")
  }
  let back = @Shobjidl_core.shell_link_load(lnk)
  let got_target = back.target_path()
  let got_desc = back.description()
  let got_args = back.arguments()
  ignore(back.release())
  match @Fileapi.delete_file(lnk) {
    Ok(_) => ()
    Err(e) => abort("delete_file(\{lnk}) failed: \{e}")
  }
  if !same_path(got_target, target) {
    abort("GetPath mismatch: \{got_target} vs \{target}")
  }
  if got_desc != desc {
    abort("GetDescription mismatch: \{got_desc}")
  }
  if got_args != args {
    abort("GetArguments mismatch: \{got_args}")
  }
  if @Shlwapi.path_exists(lnk) {
    abort("shortcut still exists after delete: \{lnk}")
  }
  "local=\{local_dir} docs=\{docs} item=\{normal} lnk_target=\{got_target} desc_ok=true args_ok=true"
}

///|
/// `CoInitializeEx(APARTMENTTHREADED)` around `run_shell`; `CoUninitialize` on every path.
#cfg(platform="windows")
fn run_in_sta() -> String raise @Win32Runtime.Win32Failure {
  @Combaseapi.co_init_sta()
  defer @Combaseapi.co_uninit()
  run_shell()
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit {
  try {
    let summary = run_in_sta()
    let live_com = @Win32Runtime.live_com_ptrs()
    let live_handles = @Win32Runtime.live_handles()
    if live_com != 0L {
      abort("ComPtr leak detected: live_com_ptrs=\{live_com}")
    }
    if live_handles != 0L {
      abort("handle leak detected: live_handles=\{live_handles}")
    }
    println(
      "shell_smoke ok: \{summary} live_com=\{live_com} live_handles=\{live_handles}",
    )
  } catch {
    e => abort("shell_smoke failed: \{e}")
  }
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit {
  let _ = @Combaseapi.CLSCTX_INPROC_SERVER
  let _ = @Knownfolders.folderid_local_app_data()
  let _ = @Shlobj_core.WIN32_PACKAGE
  let _ = @Shobjidl_core.clsid_shell_link()
  let _ = @Shobjidl_core.SIGDN_FILESYSPATH
  let _ = @Objidl.STGM_READ
  let _ = @Shlwapi.WIN32_PACKAGE
  let _ = @Fileapi.WIN32_PACKAGE
  let live = @Win32Runtime.live_com_ptrs()
  println(
    "shell_smoke: run on Windows (MSVC + vcvars64) for known folders, IShellItem and .lnk roundtrip (live_com=\{live})",
  )
}

///|
fn main {
  run_smoke()
}