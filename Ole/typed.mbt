///|
/// Typed helpers over Ole drag-and-drop & storage medium bindings (`ole32.lib`).

///|
/// `DoDragDrop` return code: the drag-and-drop operation completed with a drop.
pub const DRAGDROP_S_DROP : Int32 = 0x00040100

///|
/// `DoDragDrop` return code: the drag-and-drop operation was cancelled.
pub const DRAGDROP_S_CANCEL : Int32 = 0x00040101

///|
/// `DoDragDrop` return code: use default cursors.
pub const DRAGDROP_S_USEDEFAULTCURSORS : Int32 = 0x00040102

///|
/// Initialize the COM library on the current apartment as STA and enable OLE
/// drag-and-drop / clipboard (`OleInitialize(NULL)`).
#cfg(platform="windows")
pub fn ole_initialize() -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(ole_initialize_sys(0UL))
}

///|
#cfg(not(platform="windows"))
pub fn ole_initialize() -> Unit raise @Win32Runtime.Win32Failure {
  raise @Win32Runtime.requires_windows("Ole.ole_initialize", 17763)
}

///|
/// Close the OLE/COM library on the current apartment (`OleUninitialize()`).
#cfg(platform="windows")
pub fn ole_uninitialize() -> Unit {
  ole_uninitialize_sys()
}

///|
#cfg(not(platform="windows"))
pub fn ole_uninitialize() -> Unit {
  ()
}

///|
/// Register `hwnd` as an OLE drag-and-drop target (`RegisterDragDrop`).
#cfg(platform="windows")
pub fn register_drag_drop(
  hwnd : UInt64,
  drop_target : @Win32Runtime.ComPtr,
) -> Unit raise @Win32Runtime.Win32Failure {
  let hr = register_drag_drop_sys(hwnd, drop_target.raw())
  @Win32Runtime.keep_alive_com(drop_target)
  @Win32Runtime.check_hresult(hr)
}

///|
#cfg(not(platform="windows"))
pub fn register_drag_drop(
  hwnd : UInt64,
  drop_target : @Win32Runtime.ComPtr,
) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(hwnd)
  ignore(drop_target)
  raise @Win32Runtime.requires_windows("Ole.register_drag_drop", 17763)
}

///|
/// Revoke OLE drag-and-drop registration on `hwnd` (`RevokeDragDrop`).
#cfg(platform="windows")
pub fn revoke_drag_drop(hwnd : UInt64) -> Unit raise @Win32Runtime.Win32Failure {
  @Win32Runtime.check_hresult(revoke_drag_drop_sys(hwnd))
}

///|
#cfg(not(platform="windows"))
pub fn revoke_drag_drop(hwnd : UInt64) -> Unit raise @Win32Runtime.Win32Failure {
  ignore(hwnd)
  raise @Win32Runtime.requires_windows("Ole.revoke_drag_drop", 17763)
}

///|
/// Run a synchronous OLE drag-and-drop loop (`DoDragDrop`).
/// Returns `(hresult, effect)` where `hresult` is typically `DRAGDROP_S_DROP`
/// or `DRAGDROP_S_CANCEL`, and `effect` is a `DROPEFFECT_*` bitmask.
#cfg(platform="windows")
pub fn do_drag_drop(
  data_obj : @Win32Runtime.ComPtr,
  drop_source : @Win32Runtime.ComPtr,
  ok_effects : UInt32,
) -> (Int32, UInt32) raise @Win32Runtime.Win32Failure {
  let effect_buf = Bytes::make(4, b'\x00')
  let hr = do_drag_drop_sys(
    data_obj.raw(),
    drop_source.raw(),
    ok_effects,
    effect_buf,
  )
  @Win32Runtime.keep_alive_com(data_obj)
  @Win32Runtime.keep_alive_com(drop_source)
  @Win32Runtime.check_hresult(hr)
  (hr, @Win32Runtime.read_u32_le(effect_buf, 0))
}

///|
#cfg(not(platform="windows"))
pub fn do_drag_drop(
  data_obj : @Win32Runtime.ComPtr,
  drop_source : @Win32Runtime.ComPtr,
  ok_effects : UInt32,
) -> (Int32, UInt32) raise @Win32Runtime.Win32Failure {
  ignore(data_obj)
  ignore(drop_source)
  ignore(ok_effects)
  raise @Win32Runtime.requires_windows("Ole.do_drag_drop", 17763)
}

///|
/// Free a `STGMEDIUM` structure populated by `IDataObject::get_data`
/// (`ReleaseStgMedium`). `medium` must be at least `SIZEOF_STGMEDIUM` bytes.
#cfg(platform="windows")
pub fn release_stg_medium(medium : Bytes) -> Unit {
  if medium.length() >= SIZEOF_STGMEDIUM {
    release_stg_medium_sys(medium)
  }
}

///|
#cfg(not(platform="windows"))
pub fn release_stg_medium(medium : Bytes) -> Unit {
  ignore(medium)
}
