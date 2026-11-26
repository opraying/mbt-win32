///|
/// Typed helpers over Shobjidl_core (`IShellItem`, `IShellLinkW`, `IFileOpenDialog`,
/// `SHCreateItemFromParsingName`).
/// Every returned interface is owned (+1): call `.release()` when done.

///|
/// `CLSID_ShellLink` = `{00021401-0000-0000-c000-000000000046}`.
pub fn clsid_shell_link() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0x00021401U, 0x0000, 0x0000, b'\xc0', b'\x00', b'\x00', b'\x00', b'\x00', b'\x00',
    b'\x00', b'\x46',
  )
}

///|
/// `SLGP_RAWPATH`: `IShellLinkW::GetPath` flag (no environment-variable expansion).
pub const SLGP_RAWPATH : UInt32 = 4U

///|
#cfg(platform="windows")
/// Wide-char capacity of the scratch buffers used by the `IShellLinkW` getters
/// (`INFOTIPSIZE` = 1024 covers description; paths/arguments fit as well).
const SHELL_LINK_CCH : Int32 = 1024

///|
/// `SHCreateItemFromParsingName(path, NULL, IID_IShellItem)`.
#cfg(platform="windows")
pub fn shell_item_from_path(
  path : String,
) -> IShellItem raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  let iid = iid_i_shell_item().to_bytes()
  let hr = @Win32Runtime.with_wide_cstr(path, fn(p) {
    sh_create_item_from_parsing_name(p, @Win32Runtime.null_ptr(), iid, out)
  })
  @Win32Runtime.check_hresult(hr)
  match IShellItem::from_raw(@Win32Runtime.read_u64_le(out, 0)) {
    Some(item) => item
    None => @Win32Runtime.raise_hresult(0x80004003U.reinterpret_as_int())
  }
}

///|
#cfg(not(platform="windows"))
pub fn shell_item_from_path(
  path : String,
) -> IShellItem raise @Win32Runtime.Win32Failure {
  ignore(path)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}

///|
/// `IShellItem::GetDisplayName(sigdn)` (`SIGDN_*`); the shell-allocated
/// string is freed with `CoTaskMemFree`.
#cfg(platform="windows")
pub fn IShellItem::display_name(
  self : IShellItem,
  sigdn : Int32,
) -> String raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  let hr = self.get_display_name(sigdn, @Win32Runtime.bytes_ptr(out))
  let s = @Combaseapi.take_co_task_wstr(@Win32Runtime.read_u64_le(out, 0))
  @Win32Runtime.check_hresult(hr)
  s
}

///|
#cfg(not(platform="windows"))
pub fn IShellItem::display_name(
  self : IShellItem,
  sigdn : Int32,
) -> String raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(sigdn)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}

///|
/// `CoCreateInstance(CLSID_ShellLink, IID_IShellLinkW)`: a new, empty shortcut object.
/// Requires COM to be initialized on the calling thread.
#cfg(platform="windows")
pub fn shell_link_new() -> IShellLinkW raise @Win32Runtime.Win32Failure {
  IShellLinkW::from_com_ptr(
    @Combaseapi.create_instance(clsid_shell_link(), iid_i_shell_link_w()),
  )
}

///|
#cfg(not(platform="windows"))
pub fn shell_link_new() -> IShellLinkW raise @Win32Runtime.Win32Failure {
  ignore(@Combaseapi.WIN32_PACKAGE)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}

///|
#cfg(platform="windows")
fn shell_link_set(
  setter : (UInt64) -> Int32,
  value : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(@Win32Runtime.with_wide_cstr(value, setter))
}

///|
#cfg(platform="windows")
fn shell_link_get(
  getter : (UInt64, Int32) -> Int32,
) -> String raise @Win32Runtime.Win32Failure {
  let buf = Bytes::make(SHELL_LINK_CCH * 2, b'\x00')
  defer @Win32Runtime.keep_alive(buf)
  @Win32Runtime.check_hresult(
    getter(@Win32Runtime.bytes_ptr(buf), SHELL_LINK_CCH),
  )
  @Win32Runtime.from_wide_cstr(buf)
}

///|
/// `IShellLinkW::SetPath`.
#cfg(platform="windows")
pub fn IShellLinkW::put_target_path(
  self : IShellLinkW,
  path : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  shell_link_set(fn(p) { self.set_path(p) }, path)
}

///|
#cfg(not(platform="windows"))
pub fn IShellLinkW::put_target_path(
  self : IShellLinkW,
  path : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(path)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}

///|
/// `IShellLinkW::GetPath(.., NULL, flags)` (default `SLGP_RAWPATH`).
#cfg(platform="windows")
pub fn IShellLinkW::target_path(
  self : IShellLinkW,
  flags~ : UInt32 = SLGP_RAWPATH,
) -> String raise @Win32Runtime.Win32Failure {
  shell_link_get(fn(p, cch) {
    self.get_path(p, cch, @Win32Runtime.null_ptr(), flags)
  })
}

///|
#cfg(not(platform="windows"))
pub fn IShellLinkW::target_path(
  self : IShellLinkW,
  flags~ : UInt32 = SLGP_RAWPATH,
) -> String raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(flags)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}

///|
/// `IShellLinkW::SetDescription`.
#cfg(platform="windows")
pub fn IShellLinkW::put_description(
  self : IShellLinkW,
  text : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  shell_link_set(fn(p) { self.set_description(p) }, text)
}

///|
#cfg(not(platform="windows"))
pub fn IShellLinkW::put_description(
  self : IShellLinkW,
  text : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(text)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}

///|
/// `IShellLinkW::GetDescription`.
#cfg(platform="windows")
pub fn IShellLinkW::description(
  self : IShellLinkW,
) -> String raise @Win32Runtime.Win32Failure {
  shell_link_get(fn(p, cch) { self.get_description(p, cch) })
}

///|
#cfg(not(platform="windows"))
pub fn IShellLinkW::description(
  self : IShellLinkW,
) -> String raise @Win32Runtime.Win32Failure {
  ignore(self)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}

///|
/// `IShellLinkW::SetArguments`.
#cfg(platform="windows")
pub fn IShellLinkW::put_arguments(
  self : IShellLinkW,
  args : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  shell_link_set(fn(p) { self.set_arguments(p) }, args)
}

///|
#cfg(not(platform="windows"))
pub fn IShellLinkW::put_arguments(
  self : IShellLinkW,
  args : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(self)
  ignore(args)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}

///|
/// `IShellLinkW::GetArguments`.
#cfg(platform="windows")
pub fn IShellLinkW::arguments(
  self : IShellLinkW,
) -> String raise @Win32Runtime.Win32Failure {
  shell_link_get(fn(p, cch) { self.get_arguments(p, cch) })
}

///|
#cfg(not(platform="windows"))
pub fn IShellLinkW::arguments(
  self : IShellLinkW,
) -> String raise @Win32Runtime.Win32Failure {
  ignore(self)
  @Win32Runtime.raise_hresult(0x80004001U.reinterpret_as_int())
}

///|
/// `QueryInterface(IID_IPersistFile)`: owned `IPersistFile` view of the shortcut.
pub fn IShellLinkW::persist_file(
  self : IShellLinkW,
) -> @Objidl.IPersistFile raise @Win32Runtime.Win32Failure {
  @Objidl.IPersistFile::from_com_ptr(
    self.as_com_ptr().query_interface(@Objidl.iid_i_persist_file()),
  )
}

///|
/// Save the shortcut to `path` (`.lnk`) via `IPersistFile::Save`.
pub fn IShellLinkW::save_lnk(
  self : IShellLinkW,
  path : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  let pf = self.persist_file()
  defer ignore(pf.release())
  pf.save_to(path)
}

///|
/// Load an existing `.lnk` into a new `ShellLink` object (`IPersistFile::Load`).
pub fn shell_link_load(
  path : String,
) -> IShellLinkW raise @Win32Runtime.Win32Failure {
  let link = shell_link_new()
  errdefer ignore(link.release())
  let pf = link.persist_file()
  defer ignore(pf.release())
  pf.load_from(path)
  link
}

///|
/// `CLSID_FileOpenDialog` = `{dc1c5a9c-e88a-4dde-a5a1-60f82a20aef7}`.
pub fn clsid_file_open_dialog() -> @Win32Runtime.Guid {
  @Win32Runtime.Guid::new(
    0xDC1C5A9CU, 0xE88A, 0x4DDE, b'\xA5', b'\xA1', b'\x60', b'\xF8', b'\x2A', b'\x20',
    b'\xAE', b'\xF7',
  )
}

///|
/// `CoCreateInstance(CLSID_FileOpenDialog, IID_IFileOpenDialog)`: a new,
/// not-yet-shown Common Item Dialog. Requires COM on the calling thread (STA
/// if the dialog will ever be shown). `show` blocks on user input.
pub fn file_open_dialog_new() -> IFileOpenDialog raise @Win32Runtime.Win32Failure {
  IFileOpenDialog::from_com_ptr(
    @Combaseapi.create_instance(
      clsid_file_open_dialog(),
      iid_i_file_open_dialog(),
    ),
  )
}

///|
/// `CoCreateInstance(CLSID_FileSaveDialog, IID_IFileSaveDialog)`: a new,
/// not-yet-shown Common Item Save Dialog. Requires COM on the calling thread
/// (STA if the dialog will ever be shown). `show` blocks on user input.
pub fn file_save_dialog_new() -> IFileSaveDialog raise @Win32Runtime.Win32Failure {
  IFileSaveDialog::from_com_ptr(
    @Combaseapi.create_instance(
      clsid_file_save_dialog(),
      iid_i_file_save_dialog(),
    ),
  )
}

///|
/// `IFileDialog::SetTitle`.
pub fn IFileOpenDialog::put_title(
  self : IFileOpenDialog,
  title : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hr = @Win32Runtime.with_wide_cstr(title, fn(p) { self.set_title(p) })
  @Win32Runtime.check_hresult(hr)
}

///|
/// `IFileDialog::SetFileName` (initial text of the file-name box).
pub fn IFileOpenDialog::put_file_name(
  self : IFileOpenDialog,
  name : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hr = @Win32Runtime.with_wide_cstr(name, fn(p) { self.set_file_name(p) })
  @Win32Runtime.check_hresult(hr)
}

///|
/// `IFileDialog::GetFileName` (`CoTaskMemFree`d); `""` when empty.
pub fn IFileOpenDialog::file_name(
  self : IFileOpenDialog,
) -> String raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(8, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  let hr = self.get_file_name(@Win32Runtime.bytes_ptr(out))
  let s = @Combaseapi.take_co_task_wstr(@Win32Runtime.read_u64_le(out, 0))
  @Win32Runtime.check_hresult(hr)
  s
}

///|
/// `IFileDialog::SetOptions` (`FOS_*` bit set; replaces all options).
pub fn IFileOpenDialog::put_options(
  self : IFileOpenDialog,
  fos : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(self.set_options(fos))
}

///|
/// `IFileDialog::GetOptions` (`FOS_*` bit set).
pub fn IFileOpenDialog::options(
  self : IFileOpenDialog,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(4, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  @Win32Runtime.check_hresult(self.get_options(@Win32Runtime.bytes_ptr(out)))
  @Win32Runtime.read_u32_le(out, 0)
}

///|
fn file_dialog_put_file_types(
  set_fn : (UInt32, UInt64) -> Int32,
  types : ArrayView[(String, String)],
) -> Unit raise @Win32Runtime.Win32Failure {
  let n = types.length()
  if n == 0 {
    @Win32Runtime.raise_hresult(0x80070057U.reinterpret_as_int()) // E_INVALIDARG
  }
  let strings : Array[Bytes] = []
  let spec = FixedArray::make(n * SIZEOF_COMDLG_FILTERSPEC, b'\x00')
  for i, t in types {
    let name = @Win32Runtime.to_wide_cstr(t.0)
    let pattern = @Win32Runtime.to_wide_cstr(t.1)
    strings.push(name)
    strings.push(pattern)
    let base = i * SIZEOF_COMDLG_FILTERSPEC
    @Win32Runtime.write_u64_le(
      spec,
      base + OFF_COMDLG_FILTERSPEC_pszName,
      @Win32Runtime.bytes_ptr(name),
    )
    @Win32Runtime.write_u64_le(
      spec,
      base + OFF_COMDLG_FILTERSPEC_pszSpec,
      @Win32Runtime.bytes_ptr(pattern),
    )
  }
  let spec_b = Bytes::from_array(spec)
  let hr = set_fn(n.reinterpret_as_uint(), @Win32Runtime.bytes_ptr(spec_b))
  @Win32Runtime.keep_alive(spec_b)
  for s in strings {
    @Win32Runtime.keep_alive(s)
  }
  @Win32Runtime.check_hresult(hr)
}

///|
/// `IFileDialog::SetFileTypes` from `(display name, pattern)` pairs, e.g.
/// `[("Text files", "*.txt"), ("All files", "*.*")]`. The `COMDLG_FILTERSPEC`
/// array and its strings are pinned for the call (the dialog copies them).
pub fn IFileOpenDialog::put_file_types(
  self : IFileOpenDialog,
  types : ArrayView[(String, String)],
) -> Unit raise @Win32Runtime.Win32Failure {
  file_dialog_put_file_types(fn(c, p) { self.set_file_types(c, p) }, types)
}

///|
/// `IFileDialog::SetFileTypeIndex` (1-based index into the file types).
pub fn IFileOpenDialog::put_file_type_index(
  self : IFileOpenDialog,
  index : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(self.set_file_type_index(index))
}

///|
/// `IFileDialog::GetFileTypeIndex` (1-based).
pub fn IFileOpenDialog::file_type_index(
  self : IFileOpenDialog,
) -> UInt32 raise @Win32Runtime.Win32Failure {
  let out = Bytes::make(4, b'\x00')
  defer @Win32Runtime.keep_alive(out)
  let hr = self.get_file_type_index(@Win32Runtime.bytes_ptr(out))
  @Win32Runtime.check_hresult(hr)
  @Win32Runtime.read_u32_le(out, 0)
}

///|
/// `HRESULT_FROM_WIN32(ERROR_CANCELLED)` (`0x800704C7`): returned by
/// `IModalWindow::Show` when the user cancels the dialog.
pub const HRESULT_ERROR_CANCELLED : Int32 = -2147023673

///|
fn is_cancelled_hresult(hr : Int32) -> Bool {
  hr == HRESULT_ERROR_CANCELLED
}

///|
fn file_dialog_show_and_result_path(
  show_fn : (UInt64) -> Int32,
  get_result_fn : () -> IShellItem raise @Win32Runtime.Win32Failure,
  hwnd_owner : UInt64,
) -> String? raise @Win32Runtime.Win32Failure {
  let hr = show_fn(hwnd_owner)
  if is_cancelled_hresult(hr) {
    return None
  }
  @Win32Runtime.check_hresult(hr)
  let item = get_result_fn()
  defer ignore(item.release())
  Some(item.display_name(SIGDN_FILESYSPATH))
}

///|
/// Show the open dialog and return the chosen filesystem path (`SIGDN_FILESYSPATH`),
/// or `None` when the user cancels (`HRESULT_FROM_WIN32(ERROR_CANCELLED)` = `0x800704C7`).
pub fn IFileOpenDialog::result_path(
  self : IFileOpenDialog,
  hwnd_owner~ : UInt64 = 0UL,
) -> String? raise @Win32Runtime.Win32Failure {
  file_dialog_show_and_result_path(
    fn(h) { self.show(h) },
    () => self.get_result_checked(),
    hwnd_owner,
  )
}

///|
/// Show the open dialog (typically with `FOS_ALLOWMULTISELECT`) and return all
/// chosen filesystem paths (`SIGDN_FILESYSPATH`), or `[]` when the user cancels
/// (`HRESULT_FROM_WIN32(ERROR_CANCELLED)` = `0x800704C7`).
pub fn IFileOpenDialog::results_paths(
  self : IFileOpenDialog,
  hwnd_owner~ : UInt64 = 0UL,
) -> Array[String] raise @Win32Runtime.Win32Failure {
  let hr = self.show(hwnd_owner)
  if is_cancelled_hresult(hr) {
    return []
  }
  @Win32Runtime.check_hresult(hr)
  let arr = self.get_results_checked()
  defer ignore(arr.release())
  let count = arr.get_count_checked()
  let paths : Array[String] = []
  for i = 0U; i < count; i = i + 1U {
    let item = arr.get_item_at_checked(i)
    defer ignore(item.release())
    paths.push(item.display_name(SIGDN_FILESYSPATH))
  }
  paths
}

///|
/// `IFileDialog::SetTitle` on `IFileSaveDialog`.
pub fn IFileSaveDialog::put_title(
  self : IFileSaveDialog,
  title : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.set_title_checked(title)
}

///|
/// `IFileDialog::SetFileName` on `IFileSaveDialog` (initial text of the file-name box).
pub fn IFileSaveDialog::put_file_name(
  self : IFileSaveDialog,
  name : String,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.set_file_name_checked(name)
}

///|
/// `IFileDialog::SetFileTypes` on `IFileSaveDialog` from `(display name, pattern)` pairs.
pub fn IFileSaveDialog::put_file_types(
  self : IFileSaveDialog,
  types : ArrayView[(String, String)],
) -> Unit raise @Win32Runtime.Win32Failure {
  file_dialog_put_file_types(fn(c, p) { self.set_file_types(c, p) }, types)
}

///|
/// `IFileDialog::SetOptions` on `IFileSaveDialog` (`FOS_*` bit set).
pub fn IFileSaveDialog::put_options(
  self : IFileSaveDialog,
  fos : UInt32,
) -> Unit raise @Win32Runtime.Win32Failure {
  self.set_options_checked(fos)
}

///|
/// Show the save dialog and return the chosen filesystem path (`SIGDN_FILESYSPATH`),
/// or `None` when the user cancels (`HRESULT_FROM_WIN32(ERROR_CANCELLED)` = `0x800704C7`).
pub fn IFileSaveDialog::result_path(
  self : IFileSaveDialog,
  hwnd_owner~ : UInt64 = 0UL,
) -> String? raise @Win32Runtime.Win32Failure {
  file_dialog_show_and_result_path(
    fn(h) { self.show(h) },
    () => self.get_result_checked(),
    hwnd_owner,
  )
}
