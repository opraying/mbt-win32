///|
/// Win32 callback trampoline smoke:
/// - \`WNDENUMPROC\`: \`@Winuser.enum_windows\` finds our own hidden top-level
///   window (title checked via \`GetWindowTextW\`), early stop and raising
///   callbacks unregister their slot; \`@Winuser.enum_child_windows\` returns
///   exactly the 2 child windows we created.
/// - \`THREAD_START_ROUTINE\`: \`@Win32Runtime.spawn_thread\` runs MoonBit
///   closures on new OS threads under the GIL; exit codes via
///   \`GetExitCodeThread\`; one worker itself runs a nested enumeration.
/// - Asserts 0 leaked enum slots, threads, WndProc handlers and handles.

///|
#cfg(platform="windows")
const WS_CHILD : UInt32 = 0x40000000U

///|
#cfg(platform="windows")
extern "C" fn create_window_ex_w_raw(
  dw_ex_style : UInt32,
  lp_class_name : UInt64,
  lp_window_name : UInt64,
  dw_style : UInt32,
  x : Int32,
  y : Int32,
  n_width : Int32,
  n_height : Int32,
  h_wnd_parent : UInt64,
  h_menu : UInt64,
  h_instance : UInt64,
  lp_param : UInt64,
) -> UInt64 = "CreateWindowExW"

///|
#cfg(platform="windows")
fn create_child(parent : UInt64, id : UInt64) -> UInt64 {
  let class_w = @Win32Runtime.to_wide_cstr("STATIC")
  let text_w = @Win32Runtime.to_wide_cstr("child")
  let h = create_window_ex_w_raw(
    0U,
    @Win32Runtime.bytes_ptr(class_w),
    @Win32Runtime.bytes_ptr(text_w),
    WS_CHILD,
    0,
    0,
    10,
    10,
    parent,
    id,
    0UL,
    0UL,
  )
  @Win32Runtime.keep_alive(class_w)
  @Win32Runtime.keep_alive(text_w)
  if h == 0UL {
    abort("CreateWindowExW(STATIC child) failed: GetLastError=\{@Win32Runtime.get_last_error()}")
  }
  h
}

///|
#cfg(platform="windows")
fn run_smoke() -> Unit raise @Win32Runtime.Win32Failure {
  let class_name = "MbtWin32CallbackSmokeClass"
  let title = "MbtWin32CallbackSmoke"
  let (hwnd, _atom) = @Winuser.create_message_window(
    class_name,
    title,
    fn(_h, _m, _w, _l) { @Win32Runtime.WNDPROC_DEFAULT },
  )
  let c1 = create_child(hwnd, 1UL)
  let c2 = create_child(hwnd, 2UL)

  // 1. EnumWindows: count top-level windows and find ours by HWND + title.
  let count : Ref[Int] = { val: 0 }
  let found : Ref[Bool] = { val: false }
  let completed = @Winuser.enum_windows(fn(h) {
    count.val += 1
    if h == hwnd && @Winuser.get_window_text(h) == title {
      found.val = true
    }
    true
  })
  if !completed || count.val < 1 || !found.val {
    abort("enum_windows: completed=\{completed} count=\{count.val} found=\{found.val}")
  }

  // Early stop: returning false stops and is not an error.
  let visited : Ref[Int] = { val: 0 }
  let stopped = !@Winuser.enum_windows(fn(_h) {
    visited.val += 1
    false
  })
  if !stopped || visited.val != 1 {
    abort("enum_windows early stop: stopped=\{stopped} visited=\{visited.val}")
  }

  // Raising callback: error re-raised, slot removed.
  let raised = try {
    let _ = @Winuser.enum_windows(fn(_h) raise @Win32Runtime.Win32Failure {
      @Win32Runtime.set_last_error(1223U) // ERROR_CANCELLED
      @Win32Runtime.check_win32_bool(0)
      true
    })
    false
  } catch {
    @Win32Runtime.Win32ErrorCode(1223U) => true
    _ => false
  }
  if !raised || @Win32Runtime.registered_enum_proc_count() != 0 {
    abort("enum_windows raise: raised=\{raised} slots=\{@Win32Runtime.registered_enum_proc_count()}")
  }

  // 2. EnumChildWindows: exactly our two children (nested enum inside enum).
  let kids = @Winuser.child_windows(hwnd)
  if kids.length() != 2 || !kids.contains(c1) || !kids.contains(c2) {
    abort("enum_child_windows: got \{kids.length()} children")
  }
  let nested : Ref[Int] = { val: 0 }
  let _ = @Winuser.enum_windows(fn(h) raise @Win32Runtime.Win32Failure {
    if h == hwnd {
      nested.val = @Winuser.child_windows(h).length()
    }
    true
  })
  if nested.val != 2 {
    abort("nested enum_child_windows: \{nested.val}")
  }

  // 3. spawn_thread: closure on a new OS thread under the GIL.
  let counter : Ref[Int] = { val: 0 }
  let t1 = @Win32Runtime.spawn_thread(fn() {
    counter.val += 1
    42U
  })
  let code1 = @Win32Runtime.join_thread(t1)
  let code1b = @Win32Runtime.thread_exit_code(t1)
  ignore(t1.close())
  if code1 != 42U || code1b != 42U || counter.val != 1 {
    abort("spawn_thread: code=\{code1}/\{code1b} counter=\{counter.val}")
  }

  // Worker thread running a WNDENUMPROC enumeration (GIL re-entry on a
  // foreign thread).
  let t2 = @Win32Runtime.spawn_thread(fn() {
    let n = @Winuser.child_windows(hwnd) catch { _ => [] }
    n.length().reinterpret_as_uint()
  })
  let code2 = @Win32Runtime.join_thread(t2)
  ignore(t2.close())
  if code2 != 2U {
    abort("worker enum_child_windows: \{code2}")
  }

  @Winuser.destroy_message_window(hwnd, class_name)
  if @Winuser.window_is(c1) || @Winuser.window_is(c2) {
    abort("children survived parent destroy")
  }

  let slots = @Win32Runtime.registered_enum_proc_count()
  let threads = @Win32Runtime.live_threads()
  let handlers = @Win32Runtime.registered_wndproc_count()
  let handles = @Win32Runtime.live_handles()
  if slots != 0 || threads != 0 || handlers != 0 || handles != 0L {
    abort("Leak detected: slots=\{slots} threads=\{threads} handlers=\{handlers} handles=\{handles}")
  }
  println(
    "callback_smoke ok: top_level=\{count.val} found_self=\{found.val} children=\{kids.length()} thread_exit=\{code1} worker_children=\{code2} leaks=0",
  )
}

///|
#cfg(not(platform="windows"))
fn run_smoke() -> Unit raise @Win32Runtime.Win32Failure {
  let _ = @Winuser.WIN32_PACKAGE
  let addr = @Win32Runtime.enum_proc_addr()
  if addr == 0UL {
    abort("enum_proc_addr() returned 0")
  }
  let t = @Win32Runtime.spawn_thread(fn() { 42U })
  let code = @Win32Runtime.join_thread(t)
  ignore(t.close())
  println("callback_smoke: run on Windows (MSVC + vcvars64); host thread exit=\{code}")
}

///|
fn main {
  run_smoke() catch {
    e => abort("callback_smoke failed: \{e}")
  }
}
