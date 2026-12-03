// Thread pool work / timer trampolines for Typed Threadpoolapiset.
//
// Same GIL model as Win32Runtime spawn_thread (see Win32Runtime/runtime.c,
// ARCHITECTURE.md §3 "GIL ownership"): each work/timer object is a GIL
// source from create to close (win32_gil_source_acquire/_release; the
// creating thread adopts the GIL while any source is live), pool callbacks
// enter it (win32_gil_callback_enter/exit) before dispatching to MoonBit by
// slot id, and the blocking waits (WaitForThreadpool*Callbacks) run with the
// GIL released so pending callbacks can finish instead of deadlocking.
//
// Each ThreadpoolWork / ThreadpoolTimer owns an external-object box
// (`moonbit_make_external_object`) whose Perceus finalizer safely cancels and
// closes unclosed kernel handles, clears `tp_slots[slot]`, and releases the
// GIL source. If finalized (or closed) from inside a pool callback thread,
// `WaitForThreadpool*Callbacks` is skipped to avoid self-deadlock while
// `CloseThreadpool*` defers kernel teardown until the callback returns.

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

typedef void (*win32_tp_dispatch_fn)(uint64_t slot, int32_t op);

static win32_tp_dispatch_fn g_tp_dispatch = NULL;

#ifdef _WIN32
static __declspec(thread) int32_t g_tp_cb_depth = 0;
#else
static _Thread_local int32_t g_tp_cb_depth = 0;
#endif

typedef struct {
  void *tp_obj;   /* PTP_WORK (kind=1) or PTP_TIMER (kind=2), NULL once closed */
  uint64_t slot;
  int32_t kind;   /* 1 = work, 2 = timer */
  int32_t closed;
} win32_tp_box_t;

MOONBIT_FFI_EXPORT
void win32_tp_bind_dispatch(win32_tp_dispatch_fn fn) {
  g_tp_dispatch = fn;
}

static void tp_run_dispatch(uint64_t slot) {
  int32_t acquired = win32_gil_callback_enter();
  win32_tp_dispatch_fn dispatch = g_tp_dispatch;
  if (dispatch != NULL) {
    dispatch(slot, 0);
  }
  win32_gil_callback_exit(acquired);
}

static void tp_box_cleanup(
    win32_tp_box_t *box, int32_t cancel_pending, int32_t notify_slot) {
  if (box == NULL || box->closed) {
    return;
  }
  box->closed = 1;
  void *obj = box->tp_obj;
  box->tp_obj = NULL;
  if (notify_slot) {
    win32_tp_dispatch_fn dispatch = g_tp_dispatch;
    if (dispatch != NULL) {
      dispatch(box->slot, -1);
    }
  }
#ifdef _WIN32
  if (obj != NULL) {
    if (box->kind == 1) {
      if (g_tp_cb_depth == 0) {
        int32_t tok = win32_gil_release();
        WaitForThreadpoolWorkCallbacks(
            (PTP_WORK)obj, cancel_pending ? TRUE : FALSE);
        win32_gil_restore(tok);
      }
      CloseThreadpoolWork((PTP_WORK)obj);
      win32_gil_source_release();
    } else if (box->kind == 2) {
      SetThreadpoolTimer((PTP_TIMER)obj, NULL, 0, 0);
      if (g_tp_cb_depth == 0) {
        int32_t tok = win32_gil_release();
        WaitForThreadpoolTimerCallbacks((PTP_TIMER)obj, TRUE);
        win32_gil_restore(tok);
      }
      CloseThreadpoolTimer((PTP_TIMER)obj);
      win32_gil_source_release();
    }
  }
#else
  (void)cancel_pending;
  (void)obj;
  (void)g_tp_cb_depth;
#endif
}

static void tp_box_finalize(void *self) {
  tp_box_cleanup((win32_tp_box_t *)self, 1, 1);
}

static win32_tp_box_t *tp_box_alloc(uint64_t slot, int32_t kind) {
  win32_tp_box_t *box = (win32_tp_box_t *)moonbit_make_external_object(
      tp_box_finalize, sizeof(win32_tp_box_t));
  box->tp_obj = NULL;
  box->slot = slot;
  box->kind = kind;
  box->closed = 1;
  return box;
}

MOONBIT_FFI_EXPORT
uint64_t win32_tp_box_raw(void *obj) {
  win32_tp_box_t *box = (win32_tp_box_t *)obj;
  if (box == NULL || box->closed) {
    return 0;
  }
  return (uint64_t)(uintptr_t)box->tp_obj;
}

#ifdef _WIN32
static VOID CALLBACK tp_work_cb(
    PTP_CALLBACK_INSTANCE inst, PVOID ctx, PTP_WORK work) {
  (void)inst;
  (void)work;
  g_tp_cb_depth++;
  tp_run_dispatch((uint64_t)(uintptr_t)ctx);
  g_tp_cb_depth--;
}

static VOID CALLBACK tp_timer_cb(
    PTP_CALLBACK_INSTANCE inst, PVOID ctx, PTP_TIMER timer) {
  (void)inst;
  (void)timer;
  g_tp_cb_depth++;
  tp_run_dispatch((uint64_t)(uintptr_t)ctx);
  g_tp_cb_depth--;
}

MOONBIT_FFI_EXPORT
void *win32_tp_work_create(uint64_t slot) {
  win32_tp_box_t *box = tp_box_alloc(slot, 1);
  win32_gil_source_acquire();
  PTP_WORK w = CreateThreadpoolWork(tp_work_cb, (PVOID)(uintptr_t)slot, NULL);
  if (w == NULL) {
    DWORD err = GetLastError();
    win32_gil_source_release();
    SetLastError(err);
    return box;
  }
  box->tp_obj = w;
  box->closed = 0;
  return box;
}

MOONBIT_FFI_EXPORT
void win32_tp_work_submit(void *obj) {
  win32_tp_box_t *box = (win32_tp_box_t *)obj;
  if (box != NULL && !box->closed && box->tp_obj != NULL) {
    SubmitThreadpoolWork((PTP_WORK)box->tp_obj);
  }
}

MOONBIT_FFI_EXPORT
void win32_tp_work_wait(void *obj, int32_t cancel_pending) {
  win32_tp_box_t *box = (win32_tp_box_t *)obj;
  if (box == NULL || box->closed || box->tp_obj == NULL || g_tp_cb_depth != 0) {
    return;
  }
  PTP_WORK w = (PTP_WORK)box->tp_obj;
  int32_t tok = win32_gil_release();
  WaitForThreadpoolWorkCallbacks(w, cancel_pending ? TRUE : FALSE);
  win32_gil_restore(tok);
}

MOONBIT_FFI_EXPORT
void win32_tp_work_close(void *obj) {
  tp_box_cleanup((win32_tp_box_t *)obj, 0, 0);
}

MOONBIT_FFI_EXPORT
void *win32_tp_timer_create(uint64_t slot) {
  win32_tp_box_t *box = tp_box_alloc(slot, 2);
  win32_gil_source_acquire();
  PTP_TIMER t = CreateThreadpoolTimer(tp_timer_cb, (PVOID)(uintptr_t)slot, NULL);
  if (t == NULL) {
    DWORD err = GetLastError();
    win32_gil_source_release();
    SetLastError(err);
    return box;
  }
  box->tp_obj = t;
  box->closed = 0;
  return box;
}

// due_ms is relative (negative FILETIME in 100 ns units); period_ms 0 = one-shot.
MOONBIT_FFI_EXPORT
void win32_tp_timer_set(void *obj, uint32_t due_ms, uint32_t period_ms) {
  win32_tp_box_t *box = (win32_tp_box_t *)obj;
  if (box == NULL || box->closed || box->tp_obj == NULL) {
    return;
  }
  ULARGE_INTEGER due;
  FILETIME ft;
  due.QuadPart = (ULONGLONG)(-((LONGLONG)due_ms * 10000LL));
  ft.dwLowDateTime = due.LowPart;
  ft.dwHighDateTime = due.HighPart;
  SetThreadpoolTimer((PTP_TIMER)box->tp_obj, &ft, (DWORD)period_ms, 0);
}

// Cancel, wait (GIL released, unless on a callback thread), then close.
MOONBIT_FFI_EXPORT
void win32_tp_timer_shutdown(void *obj) {
  tp_box_cleanup((win32_tp_box_t *)obj, 1, 0);
}
#else
// POSIX host: no thread pool; creation fails (callers raise).
MOONBIT_FFI_EXPORT
void *win32_tp_work_create(uint64_t slot) {
  (void)tp_run_dispatch;
  return tp_box_alloc(slot, 1);
}

MOONBIT_FFI_EXPORT
void win32_tp_work_submit(void *obj) { (void)obj; }

MOONBIT_FFI_EXPORT
void win32_tp_work_wait(void *obj, int32_t cancel_pending) {
  (void)obj;
  (void)cancel_pending;
}

MOONBIT_FFI_EXPORT
void win32_tp_work_close(void *obj) {
  tp_box_cleanup((win32_tp_box_t *)obj, 0, 0);
}

MOONBIT_FFI_EXPORT
void *win32_tp_timer_create(uint64_t slot) {
  return tp_box_alloc(slot, 2);
}

MOONBIT_FFI_EXPORT
void win32_tp_timer_set(void *obj, uint32_t due_ms, uint32_t period_ms) {
  (void)obj;
  (void)due_ms;
  (void)period_ms;
}

MOONBIT_FFI_EXPORT
void win32_tp_timer_shutdown(void *obj) {
  tp_box_cleanup((win32_tp_box_t *)obj, 1, 0);
}
#endif
