///|
extern "C" fn win32_prepare_gui_console_ffi() -> Unit = "win32_prepare_gui_console"

///|
/// Console handling for a windowed app; call it first thing in `main`.
/// A console-subsystem build started from Explorer drops the console window
/// Windows opened for it; a GUI-subsystem build (`/SUBSYSTEM:WINDOWS`)
/// started from a terminal attaches to that terminal, so `println` still
/// shows there. Redirected output is untouched; calling it again is a no-op.
/// Does nothing off Windows.
pub fn prepare_gui_console() -> Unit {
  win32_prepare_gui_console_ffi()
}
