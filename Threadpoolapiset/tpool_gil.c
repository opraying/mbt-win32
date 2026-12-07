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
// Finalizer & concurrency safety (WIN32-FIN-7, WIN32-P0-5):
// - Thin GC handle (`win32_tp_handle_t`) wraps a heap-allocated, refcounted
//   `win32_tp_inner_t` with a per-handle mutex (`ctrl_mu`, acquired AFTER
//   `win32_gil_release()`) so `win32_tp_work_wait` cannot UAF against a
//   concurrent `close()`.
// - `tp_box_finalize` NEVER invokes MoonBit `dispatch`, NEVER releases the GIL,
//   and NEVER waits: it enqueues `slot` into a lock-protected C pending-drop
//   list (drained from MoonBit on next register/live check) and offloads OS
//   Wait/Close + `win32_gil_source_release()` to `win32_bg_dispose_submit()`.
// - Closing from inside a pool callback (`g_tp_cb_depth > 0`) also offloads
//   Wait/Close + `win32_gil_source_release()` to the background worker so there
//   is neither self-deadlock nor premature GIL-source release while callbacks
//   are still executing.

#include "../Win32Runtime/win32_target.generated.h" /* windows-target.toml floor */
#include <moonbit.h>
#include <stdint.h>
#include <stdlib.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#else
#include <pthread.h>
#endif

// Defined in Win32Runtime/runtime.c.
int32_t win32_gil_release(void);
void win32_gil_restore(int32_t token);
int32_t win32_gil_callback_enter(void);
void win32_gil_callback_exit(int32_t acquired);
void win32_gil_source_acquire(void);
void win32_gil_source_release(void);
typedef void (*win32_bg_dispose_fn)(void *ctx);
void win32_bg_dispose_init(void);
void win32_bg_dispose_submit(void *ctx, win32_bg_dispose_fn fn);

typedef void (*win32_tp_dispatch_fn)(uint64_t slot, int32_t op);

static win32_tp_dispatch_fn g_tp_dispatch = NULL;

#ifdef _WIN32
static __declspec(thread) int32_t g_tp_cb_depth = 0;
#else
static _Thread_local int32_t g_tp_cb_depth = 0;
#endif

static int32_t tp_atomic_inc_i32(volatile int32_t *p) {
#ifdef _WIN32
  return (int32_t)InterlockedIncrement((volatile LONG *)p);
#else
  return __atomic_add_fetch(p, 1, __ATOMIC_SEQ_CST);
#endif
}

static int32_t tp_atomic_dec_i32(volatile int32_t *p) {
#ifdef _WIN32
  return (int32_t)InterlockedDecrement((volatile LONG *)p);
#else
  return __atomic_sub_fetch(p, 1, __ATOMIC_SEQ_CST);
#endif
}

static int32_t tp_atomic_load_i32(volatile int32_t *p) {
#ifdef _WIN32
  return (int32_t)InterlockedCompareExchange((volatile LONG *)p, 0, 0);
#else
  return __atomic_load_n(p, __ATOMIC_ACQUIRE);
#endif
}

static int32_t tp_atomic_xchg_i32(volatile int32_t *p, int32_t v) {
#ifdef _WIN32
  return (int32_t)InterlockedExchange((volatile LONG *)p, (LONG)v);
#else
  return __atomic_exchange_n(p, v, __ATOMIC_SEQ_CST);
#endif
}

/* ============================================================================
 * Pending finalized slot drop queue (drained by MoonBit, never in finalizer)
 * ============================================================================ */

typedef struct tp_dropped_node {
  uint64_t slot;
  struct tp_dropped_node *next;
} tp_dropped_node_t;

static tp_dropped_node_t *g_tp_dropped_head = NULL;

#ifdef _WIN32
static INIT_ONCE g_tp_drop_once = INIT_ONCE_STATIC_INIT;
static CRITICAL_SECTION g_tp_drop_cs;

static BOOL CALLBACK tp_drop_init_cb(PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  InitializeCriticalSection(&g_tp_drop_cs);
  return TRUE;
}

static void tp_drop_lock(void) {
  InitOnceExecuteOnce(&g_tp_drop_once, tp_drop_init_cb, NULL, NULL);
  EnterCriticalSection(&g_tp_drop_cs);
}

static void tp_drop_unlock(void) {
  LeaveCriticalSection(&g_tp_drop_cs);
}
#else
static pthread_mutex_t g_tp_drop_mu = PTHREAD_MUTEX_INITIALIZER;

static void tp_drop_lock(void) {
  pthread_mutex_lock(&g_tp_drop_mu);
}

static void tp_drop_unlock(void) {
  pthread_mutex_unlock(&g_tp_drop_mu);
}
#endif

static void tp_push_dropped_slot(uint64_t slot) {
  if (slot == 0) return;
  tp_dropped_node_t *n = (tp_dropped_node_t *)malloc(sizeof(tp_dropped_node_t));
  if (n == NULL) return;
  n->slot = slot;
  tp_drop_lock();
  n->next = g_tp_dropped_head;
  g_tp_dropped_head = n;
  tp_drop_unlock();
}

uint64_t win32_tp_pop_dropped_slot(void) {
  uint64_t slot = 0;
  tp_drop_lock();
  tp_dropped_node_t *n = g_tp_dropped_head;
  if (n != NULL) {
    g_tp_dropped_head = n->next;
    slot = n->slot;
  }
  tp_drop_unlock();
  free(n);
  return slot;
}

/* ============================================================================
 * Refcounted threadpool inner state + GC handle
 * ============================================================================ */

typedef struct {
  volatile int32_t refs;
  volatile int32_t closed;
  volatile int32_t gil_released;
  void *tp_obj;   /* PTP_WORK (kind=1) or PTP_TIMER (kind=2), NULL once closed */
  uint64_t slot;
  int32_t kind;   /* 1 = work, 2 = timer */
  int32_t cancel_on_close;
#ifdef _WIN32
  CRITICAL_SECTION ctrl_mu;
#endif
} win32_tp_inner_t;

typedef struct {
  win32_tp_inner_t *inner;
} win32_tp_box_t;

static void tp_inner_retain(win32_tp_inner_t *in) {
  if (in != NULL) {
    tp_atomic_inc_i32(&in->refs);
  }
}

static void tp_inner_release(win32_tp_inner_t *in) {
  if (in == NULL) return;
  if (tp_atomic_dec_i32(&in->refs) == 0) {
#ifdef _WIN32
    DeleteCriticalSection(&in->ctrl_mu);
#endif
    free(in);
  }
}

static win32_tp_inner_t *tp_inner_alloc(uint64_t slot, int32_t kind) {
  win32_tp_inner_t *in = (win32_tp_inner_t *)calloc(1, sizeof(win32_tp_inner_t));
  if (in == NULL) return NULL;
  in->refs = 1;
  in->closed = 1;
  in->gil_released = 1;
  in->slot = slot;
  in->kind = kind;
#ifdef _WIN32
  InitializeCriticalSection(&in->ctrl_mu);
#endif
  return in;
}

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

/* Performs OS Wait + Close + GIL source release WITHOUT holding the MoonBit GIL.
 * Always called either on the background dispose worker or on a non-callback
 * thread with GIL released. */
static void tp_teardown_unlocked(win32_tp_inner_t *in, int32_t cancel_pending) {
#ifdef _WIN32
  EnterCriticalSection(&in->ctrl_mu);
  void *obj = in->tp_obj;
  in->tp_obj = NULL;
  if (obj != NULL) {
    if (in->kind == 1) {
      WaitForThreadpoolWorkCallbacks((PTP_WORK)obj, cancel_pending ? TRUE : FALSE);
      CloseThreadpoolWork((PTP_WORK)obj);
    } else if (in->kind == 2) {
      SetThreadpoolTimer((PTP_TIMER)obj, NULL, 0, 0);
      WaitForThreadpoolTimerCallbacks((PTP_TIMER)obj, TRUE);
      CloseThreadpoolTimer((PTP_TIMER)obj);
    }
  }
  LeaveCriticalSection(&in->ctrl_mu);
  if (tp_atomic_xchg_i32(&in->gil_released, 1) == 0) {
    win32_gil_source_release();
  }
#else
  (void)in;
  (void)cancel_pending;
#endif
}

static void tp_bg_dispose_cb(void *ctx) {
  win32_tp_inner_t *in = (win32_tp_inner_t *)ctx;
  if (in == NULL) return;
  tp_teardown_unlocked(in, in->cancel_on_close);
  tp_inner_release(in);
}

static void tp_box_close_explicit(win32_tp_box_t *box, int32_t cancel_pending) {
  if (box == NULL || box->inner == NULL) {
    return;
  }
  win32_tp_inner_t *in = box->inner;
  if (tp_atomic_xchg_i32(&in->closed, 1) != 0) {
    return;
  }
  in->cancel_on_close = cancel_pending;
#ifdef _WIN32
  if (g_tp_cb_depth > 0) {
    /* Closed from inside a pool callback: offload Wait+Close+gil_source_release
     * to background dispose worker so we neither self-deadlock nor drop the
     * GIL source while callbacks are still running. */
    tp_inner_retain(in);
    win32_bg_dispose_submit(in, tp_bg_dispose_cb);
    return;
  }
  tp_inner_retain(in);
  int32_t tok = win32_gil_release();
  tp_teardown_unlocked(in, cancel_pending);
  win32_gil_restore(tok);
  tp_inner_release(in);
#else
  (void)cancel_pending;
  (void)g_tp_cb_depth;
  (void)tp_bg_dispose_cb;
#endif
}

static void tp_box_finalize(void *self) {
  win32_tp_box_t *box = (win32_tp_box_t *)self;
  if (box == NULL) return;
  win32_tp_inner_t *in = box->inner;
  box->inner = NULL;
  if (in == NULL) return;
  if (tp_atomic_xchg_i32(&in->closed, 1) == 0) {
    /* Never call MoonBit dispatch or release GIL inside a Perceus finalizer. */
    tp_push_dropped_slot(in->slot);
    in->cancel_on_close = 1;
#ifdef _WIN32
    /* Transfer handle's ref to background dispose worker. */
    win32_bg_dispose_submit(in, tp_bg_dispose_cb);
    return;
#endif
  }
  tp_inner_release(in);
}

static win32_tp_box_t *tp_box_alloc(uint64_t slot, int32_t kind) {
  win32_tp_inner_t *in = tp_inner_alloc(slot, kind);
  win32_tp_box_t *box = (win32_tp_box_t *)moonbit_make_external_object(
      tp_box_finalize, sizeof(win32_tp_box_t));
  box->inner = in;
  return box;
}

uint64_t win32_tp_box_raw(void *obj) {
  win32_tp_box_t *box = (win32_tp_box_t *)obj;
  if (box == NULL || box->inner == NULL || tp_atomic_load_i32(&box->inner->closed)) {
    return 0;
  }
  return (uint64_t)(uintptr_t)box->inner->tp_obj;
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

void *win32_tp_work_create(uint64_t slot) {
  win32_bg_dispose_init();
  win32_tp_box_t *box = tp_box_alloc(slot, 1);
  if (box == NULL || box->inner == NULL) {
    SetLastError(ERROR_NOT_ENOUGH_MEMORY);
    return box;
  }
  win32_gil_source_acquire();
  PTP_WORK w = CreateThreadpoolWork(tp_work_cb, (PVOID)(uintptr_t)slot, NULL);
  if (w == NULL) {
    DWORD err = GetLastError();
    win32_gil_source_release();
    SetLastError(err);
    return box;
  }
  box->inner->tp_obj = w;
  box->inner->gil_released = 0;
  tp_atomic_xchg_i32(&box->inner->closed, 0);
  return box;
}

void win32_tp_work_submit(void *obj) {
  win32_tp_box_t *box = (win32_tp_box_t *)obj;
  if (box == NULL || box->inner == NULL) return;
  win32_tp_inner_t *in = box->inner;
  if (!tp_atomic_load_i32(&in->closed)) {
    EnterCriticalSection(&in->ctrl_mu);
    if (!tp_atomic_load_i32(&in->closed) && in->tp_obj != NULL) {
      SubmitThreadpoolWork((PTP_WORK)in->tp_obj);
    }
    LeaveCriticalSection(&in->ctrl_mu);
  }
}

void win32_tp_work_wait(void *obj, int32_t cancel_pending) {
  win32_tp_box_t *box = (win32_tp_box_t *)obj;
  if (box == NULL || box->inner == NULL || g_tp_cb_depth != 0) {
    return;
  }
  win32_tp_inner_t *in = box->inner;
  if (tp_atomic_load_i32(&in->closed)) {
    return;
  }
  tp_inner_retain(in);
  int32_t tok = win32_gil_release();
  EnterCriticalSection(&in->ctrl_mu);
  if (!tp_atomic_load_i32(&in->closed) && in->tp_obj != NULL) {
    WaitForThreadpoolWorkCallbacks(
        (PTP_WORK)in->tp_obj, cancel_pending ? TRUE : FALSE);
  }
  LeaveCriticalSection(&in->ctrl_mu);
  win32_gil_restore(tok);
  tp_inner_release(in);
}

void win32_tp_work_close(void *obj) {
  tp_box_close_explicit((win32_tp_box_t *)obj, 0);
}

void *win32_tp_timer_create(uint64_t slot) {
  win32_bg_dispose_init();
  win32_tp_box_t *box = tp_box_alloc(slot, 2);
  if (box == NULL || box->inner == NULL) {
    SetLastError(ERROR_NOT_ENOUGH_MEMORY);
    return box;
  }
  win32_gil_source_acquire();
  PTP_TIMER t = CreateThreadpoolTimer(tp_timer_cb, (PVOID)(uintptr_t)slot, NULL);
  if (t == NULL) {
    DWORD err = GetLastError();
    win32_gil_source_release();
    SetLastError(err);
    return box;
  }
  box->inner->tp_obj = t;
  box->inner->gil_released = 0;
  tp_atomic_xchg_i32(&box->inner->closed, 0);
  return box;
}

// due_ms is relative (negative FILETIME in 100 ns units); period_ms 0 = one-shot.
void win32_tp_timer_set(void *obj, uint32_t due_ms, uint32_t period_ms) {
  win32_tp_box_t *box = (win32_tp_box_t *)obj;
  if (box == NULL || box->inner == NULL) return;
  win32_tp_inner_t *in = box->inner;
  if (tp_atomic_load_i32(&in->closed)) return;
  ULARGE_INTEGER due;
  FILETIME ft;
  due.QuadPart = (ULONGLONG)(-((LONGLONG)due_ms * 10000LL));
  ft.dwLowDateTime = due.LowPart;
  ft.dwHighDateTime = due.HighPart;
  EnterCriticalSection(&in->ctrl_mu);
  if (!tp_atomic_load_i32(&in->closed) && in->tp_obj != NULL) {
    SetThreadpoolTimer((PTP_TIMER)in->tp_obj, &ft, (DWORD)period_ms, 0);
  }
  LeaveCriticalSection(&in->ctrl_mu);
}

// Cancel, wait (GIL released, unless on a callback thread), then close.
void win32_tp_timer_shutdown(void *obj) {
  tp_box_close_explicit((win32_tp_box_t *)obj, 1);
}
#else
// POSIX host: no thread pool; creation fails (callers raise).
void *win32_tp_work_create(uint64_t slot) {
  (void)tp_run_dispatch;
  (void)tp_inner_retain;
  (void)tp_teardown_unlocked;
  return tp_box_alloc(slot, 1);
}

void win32_tp_work_submit(void *obj) { (void)obj; }

void win32_tp_work_wait(void *obj, int32_t cancel_pending) {
  (void)obj;
  (void)cancel_pending;
}

void win32_tp_work_close(void *obj) {
  tp_box_close_explicit((win32_tp_box_t *)obj, 0);
}

void *win32_tp_timer_create(uint64_t slot) {
  return tp_box_alloc(slot, 2);
}

void win32_tp_timer_set(void *obj, uint32_t due_ms, uint32_t period_ms) {
  (void)obj;
  (void)due_ms;
  (void)period_ms;
}

void win32_tp_timer_shutdown(void *obj) {
  tp_box_close_explicit((win32_tp_box_t *)obj, 1);
}
#endif
