// Thread pool work / timer trampolines for Typed Threadpoolapiset.
//
// Same GIL model as Win32Runtime spawn_thread (see Win32Runtime/runtime.c,
// ARCHITECTURE.md §3 "GIL ownership"): each work/timer object is a GIL
// source from create to close (win32_gil_source_acquire/_release; the
// creating thread adopts the GIL while any source is live), pool callbacks
// enter it (win32_gil_callback_enter/exit) before dispatching to MoonBit by
// slot id, and the blocking waits (WaitForThreadpool*Callbacks) run with the
// GIL released so pending callbacks can finish instead of deadlocking. The
// source is released only after the final wait, so no callback can enter
// MoonBit once ownership has been given back.

#include "../Win32Runtime/win32_target.generated.h" /* windows-target.toml floor */
#include <moonbit.h>
#include <stdint.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#endif

// Defined in Win32Runtime/runtime.c.
int32_t win32_gil_release(void);
void win32_gil_restore(int32_t token);
int32_t win32_gil_callback_enter(void);
void win32_gil_callback_exit(int32_t acquired);
void win32_gil_source_acquire(void);
void win32_gil_source_release(void);

typedef void (*win32_tp_dispatch_fn)(uint64_t slot);

static win32_tp_dispatch_fn g_tp_dispatch = NULL;

MOONBIT_FFI_EXPORT
void win32_tp_bind_dispatch(win32_tp_dispatch_fn fn) {
  g_tp_dispatch = fn;
}

static void tp_run_dispatch(uint64_t slot) {
  int32_t acquired = win32_gil_callback_enter();
  win32_tp_dispatch_fn dispatch = g_tp_dispatch;
  if (dispatch != NULL) {
    dispatch(slot);
  }
  win32_gil_callback_exit(acquired);
}

#ifdef _WIN32
static VOID CALLBACK tp_work_cb(
    PTP_CALLBACK_INSTANCE inst, PVOID ctx, PTP_WORK work) {
  (void)inst;
  (void)work;
  tp_run_dispatch((uint64_t)(uintptr_t)ctx);
}

static VOID CALLBACK tp_timer_cb(
    PTP_CALLBACK_INSTANCE inst, PVOID ctx, PTP_TIMER timer) {
  (void)inst;
  (void)timer;
  tp_run_dispatch((uint64_t)(uintptr_t)ctx);
}

MOONBIT_FFI_EXPORT
uint64_t win32_tp_work_create(uint64_t slot) {
  win32_gil_source_acquire();
  PTP_WORK w = CreateThreadpoolWork(tp_work_cb, (PVOID)(uintptr_t)slot, NULL);
  if (w == NULL) {
    DWORD err = GetLastError();
    win32_gil_source_release();
    SetLastError(err);
  }
  return (uint64_t)(uintptr_t)w;
}

MOONBIT_FFI_EXPORT
void win32_tp_work_submit(uint64_t work) {
  SubmitThreadpoolWork((PTP_WORK)(uintptr_t)work);
}

MOONBIT_FFI_EXPORT
void win32_tp_work_wait(uint64_t work, int32_t cancel_pending) {
  int32_t tok = win32_gil_release();
  WaitForThreadpoolWorkCallbacks(
      (PTP_WORK)(uintptr_t)work, cancel_pending ? TRUE : FALSE);
  win32_gil_restore(tok);
}

// Callers wait (GIL released) for outstanding callbacks first
// (ThreadpoolWork::close), so no callback can enter MoonBit after the source
// is released.
MOONBIT_FFI_EXPORT
void win32_tp_work_close(uint64_t work) {
  CloseThreadpoolWork((PTP_WORK)(uintptr_t)work);
  win32_gil_source_release();
}

MOONBIT_FFI_EXPORT
uint64_t win32_tp_timer_create(uint64_t slot) {
  win32_gil_source_acquire();
  PTP_TIMER t = CreateThreadpoolTimer(tp_timer_cb, (PVOID)(uintptr_t)slot, NULL);
  if (t == NULL) {
    DWORD err = GetLastError();
    win32_gil_source_release();
    SetLastError(err);
  }
  return (uint64_t)(uintptr_t)t;
}

// due_ms is relative (negative FILETIME in 100 ns units); period_ms 0 = one-shot.
MOONBIT_FFI_EXPORT
void win32_tp_timer_set(uint64_t timer, uint32_t due_ms, uint32_t period_ms) {
  ULARGE_INTEGER due;
  FILETIME ft;
  due.QuadPart = (ULONGLONG)(-((LONGLONG)due_ms * 10000LL));
  ft.dwLowDateTime = due.LowPart;
  ft.dwHighDateTime = due.HighPart;
  SetThreadpoolTimer((PTP_TIMER)(uintptr_t)timer, &ft, (DWORD)period_ms, 0);
}

// Cancel, wait (GIL released) for running callbacks, then close.
MOONBIT_FFI_EXPORT
void win32_tp_timer_shutdown(uint64_t timer) {
  PTP_TIMER t = (PTP_TIMER)(uintptr_t)timer;
  SetThreadpoolTimer(t, NULL, 0, 0);
  int32_t tok = win32_gil_release();
  WaitForThreadpoolTimerCallbacks(t, TRUE);
  win32_gil_restore(tok);
  CloseThreadpoolTimer(t);
  win32_gil_source_release();
}
#else
// POSIX host: no thread pool; creation fails (callers raise).
MOONBIT_FFI_EXPORT
uint64_t win32_tp_work_create(uint64_t slot) {
  (void)slot;
  (void)tp_run_dispatch;
  return 0;
}
MOONBIT_FFI_EXPORT
void win32_tp_work_submit(uint64_t work) { (void)work; }
MOONBIT_FFI_EXPORT
void win32_tp_work_wait(uint64_t work, int32_t cancel_pending) {
  (void)work;
  (void)cancel_pending;
}
MOONBIT_FFI_EXPORT
void win32_tp_work_close(uint64_t work) { (void)work; }
MOONBIT_FFI_EXPORT
uint64_t win32_tp_timer_create(uint64_t slot) {
  (void)slot;
  return 0;
}
MOONBIT_FFI_EXPORT
void win32_tp_timer_set(uint64_t timer, uint32_t due_ms, uint32_t period_ms) {
  (void)timer;
  (void)due_ms;
  (void)period_ms;
}
MOONBIT_FFI_EXPORT
void win32_tp_timer_shutdown(uint64_t timer) { (void)timer; }
#endif