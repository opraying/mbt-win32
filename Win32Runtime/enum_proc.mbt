///|
/// \`WNDENUMPROC\` callback trampoline (\`EnumWindows\`, \`EnumChildWindows\`,
/// \`EnumThreadWindows\`, \`EnumDesktopWindows\`).
///
/// C (\`runtime.c\`) exports \`BOOL CALLBACK win32_enum_proc_trampoline(HWND,
/// LPARAM)\`; its address comes from \`enum_proc_addr()\`. The \`LPARAM\` passed
/// to the enumeration API is a registry slot id (never a raw MoonBit pointer):
/// each \`with_enum_proc\` call allocates a fresh id, so nested / reentrant
/// enumerations are independent, and a stale id makes the trampoline return
/// \`FALSE\` (stop) instead of touching freed state. The callback runs
/// synchronously on the enumerating thread with the GIL (re-)entered.

///|
/// Enumeration callback: receives an \`HWND\`; return \`true\` to continue,
/// \`false\` to stop. Raising stops the enumeration and the error is re-raised
/// by \`with_enum_proc\` after the slot is unregistered.
pub type EnumProc = (UInt64) -> Bool raise Win32Failure

///|
priv struct EnumSlot {
  f : EnumProc
  mut stopped : Bool
  mut failure : Win32Failure?
}

///|
let enum_slots : Ref[Map[UInt64, EnumSlot]?] = { val: None, }

///|
let enum_next_id : Ref[UInt64] = { val: 1UL, }

///|
let enum_bound : Ref[Bool] = { val: false, }

///|
extern "C" fn win32_enum_proc_bind_dispatch(
  cb : FuncRef[(UInt64, UInt64) -> Int32],
) -> Unit = "win32_enum_proc_bind_dispatch"

///|
extern "C" fn win32_enum_proc_trampoline_addr() -> UInt64 = "win32_enum_proc_trampoline_addr"

///|
fn enum_proc_dispatch(hwnd : UInt64, slot_id : UInt64) -> Int32 {
  match enum_slots.val {
    None => 0
    Some(m) =>
      match m.get(slot_id) {
        None => 0
        Some(slot) => {
          if slot.stopped {
            return 0
          }
          let keep_going = (slot.f)(hwnd) catch {
            e => {
              slot.failure = Some(e)
              false
            }
          }
          if keep_going {
            1
          } else {
            slot.stopped = true
            0
          }
        }
      }
  }
}

///|
fn ensure_enum_bound() -> Unit {
  if !enum_bound.val {
    enum_bound.val = true
    win32_enum_proc_bind_dispatch(fn(hwnd, slot_id) {
      enum_proc_dispatch(hwnd, slot_id)
    })
  }
}

///|
/// Address of the C \`win32_enum_proc_trampoline\` (a \`WNDENUMPROC\`).
pub fn enum_proc_addr() -> UInt64 {
  ensure_enum_bound()
  win32_enum_proc_trampoline_addr()
}

///|
/// Register \`f\` in a fresh slot, invoke \`call(proc_addr, lparam)\` (which must
/// call the Win32 enumeration API with exactly those two values and return
/// its \`BOOL\`), then always unregister the slot — also when \`f\` raises.
///
/// - If \`f\` raised, that \`Win32Failure\` is re-raised.
/// - If \`check_result\` and the API returned \`FALSE\` without \`f\` having
///   asked to stop, raises \`Win32ErrorCode(GetLastError())\`.
/// - Returns \`true\` when the enumeration ran to completion, \`false\` when
///   \`f\` stopped it by returning \`false\`.
pub fn with_enum_proc(
  f : EnumProc,
  call : (UInt64, UInt64) -> Int32,
  check_result~ : Bool = true,
) -> Bool raise Win32Failure {
  let addr = enum_proc_addr()
  let id = enum_next_id.val
  enum_next_id.val = id + 1UL
  let slot = { f, stopped: false, failure: None, }
  let m = match enum_slots.val {
    Some(existing) => existing
    None => {
      let created : Map[UInt64, EnumSlot] = Map([])
      enum_slots.val = Some(created)
      created
    }
  }
  m[id] = slot
  defer m.remove(id)
  let ok = call(addr, id)
  let err = if ok == 0 { get_last_error() } else { 0U }
  if slot.failure is Some(e) {
    raise e
  }
  if slot.stopped {
    return false
  }
  if check_result && ok == 0 {
    raise Win32ErrorCode(err)
  }
  true
}

///|
/// Number of currently registered enumeration slots (leak checks).
pub fn registered_enum_proc_count() -> Int32 {
  match enum_slots.val {
    Some(m) => m.length()
    None => 0
  }
}
