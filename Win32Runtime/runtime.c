#include "runtime.h"
#include <moonbit.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#include <objbase.h>
#define WIN32_COM_CALL __stdcall
#else
#include <pthread.h>
#define WIN32_COM_CALL
#endif

/* ============================================================================
 * Atomic counters
 * ============================================================================ */

static volatile int64_t g_live_handles = 0;
static volatile int64_t g_live_com_ptrs = 0;
static volatile int64_t g_live_hstrings = 0;
static volatile int64_t g_mock_com_live = 0;

static int64_t atomic_inc_i64(volatile int64_t *p) {
#ifdef _WIN32
  return InterlockedIncrement64((volatile LONG64 *)p);
#else
  return __atomic_add_fetch(p, 1, __ATOMIC_SEQ_CST);
#endif
}

static int64_t atomic_dec_i64(volatile int64_t *p) {
#ifdef _WIN32
  return InterlockedDecrement64((volatile LONG64 *)p);
#else
  return __atomic_sub_fetch(p, 1, __ATOMIC_SEQ_CST);
#endif
}

static int64_t atomic_load_i64(volatile int64_t *p) {
#ifdef _WIN32
  return InterlockedCompareExchange64((volatile LONG64 *)p, 0, 0);
#else
  return __atomic_load_n(p, __ATOMIC_SEQ_CST);
#endif
}

static int64_t atomic_cas_i64(
    volatile int64_t *p, int64_t expected, int64_t desired) {
#ifdef _WIN32
  return (int64_t)InterlockedCompareExchange64(
      (volatile LONG64 *)p, (LONG64)desired, (LONG64)expected);
#else
  int64_t exp = expected;
  __atomic_compare_exchange_n(
      p, &exp, desired, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST);
  return exp;
#endif
}

static int32_t atomic_load_i32(volatile int32_t *p) {
#ifdef _WIN32
  return (int32_t)InterlockedCompareExchange((volatile LONG *)p, 0, 0);
#else
  return __atomic_load_n(p, __ATOMIC_SEQ_CST);
#endif
}

static void atomic_store_i32(volatile int32_t *p, int32_t v) {
#ifdef _WIN32
  InterlockedExchange((volatile LONG *)p, (LONG)v);
#else
  __atomic_store_n(p, v, __ATOMIC_SEQ_CST);
#endif
}

static int32_t atomic_exchange_i32(volatile int32_t *p, int32_t v) {
#ifdef _WIN32
  return (int32_t)InterlockedExchange((volatile LONG *)p, (LONG)v);
#else
  return __atomic_exchange_n(p, v, __ATOMIC_SEQ_CST);
#endif
}

static int32_t atomic_cas_i32(
    volatile int32_t *p, int32_t expected, int32_t desired) {
#ifdef _WIN32
  return (int32_t)InterlockedCompareExchange(
      (volatile LONG *)p, (LONG)desired, (LONG)expected);
#else
  int32_t exp = expected;
  __atomic_compare_exchange_n(
      p, &exp, desired, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST);
  return exp;
#endif
}

static void *atomic_load_ptr(void *volatile *p) {
#ifdef _WIN32
  return InterlockedCompareExchangePointer((PVOID volatile *)p, NULL, NULL);
#else
  return __atomic_load_n(p, __ATOMIC_SEQ_CST);
#endif
}

static void *atomic_exchange_ptr(void *volatile *p, void *v) {
#ifdef _WIN32
  return InterlockedExchangePointer((PVOID volatile *)p, v);
#else
  return __atomic_exchange_n(p, v, __ATOMIC_SEQ_CST);
#endif
}

/* ============================================================================
 * MoonBit GIL (single-threaded RC protection across Win32/COM calls)
 * ============================================================================ */

#ifdef _WIN32
static INIT_ONCE g_gil_once = INIT_ONCE_STATIC_INIT;
static CRITICAL_SECTION g_gil_cs;
#ifdef _MSC_VER
#define GIL_TLS __declspec(thread)
#else
#define GIL_TLS _Thread_local
#endif

static BOOL CALLBACK gil_init_cb(PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  InitializeCriticalSection(&g_gil_cs);
  return TRUE;
}

static void gil_ensure_init(void) {
  InitOnceExecuteOnce(&g_gil_once, gil_init_cb, NULL, NULL);
}

static volatile int32_t g_gil_waiters = 0;

static void gil_lock(void) {
  gil_ensure_init();
  if (!TryEnterCriticalSection(&g_gil_cs)) {
    InterlockedIncrement((volatile LONG *)&g_gil_waiters);
    EnterCriticalSection(&g_gil_cs);
    InterlockedDecrement((volatile LONG *)&g_gil_waiters);
  }
}

static void gil_unlock(void) {
  LeaveCriticalSection(&g_gil_cs);
}
#else
static pthread_mutex_t g_gil_mu = PTHREAD_MUTEX_INITIALIZER;
static volatile int32_t g_gil_waiters = 0;
#define GIL_TLS _Thread_local

static void gil_lock(void) {
  if (__builtin_expect(pthread_mutex_trylock(&g_gil_mu) != 0, 0)) {
    __atomic_add_fetch(&g_gil_waiters, 1, __ATOMIC_RELAXED);
    pthread_mutex_lock(&g_gil_mu);
    __atomic_sub_fetch(&g_gil_waiters, 1, __ATOMIC_RELAXED);
  }
}

static void gil_unlock(void) {
  pthread_mutex_unlock(&g_gil_mu);
}
#endif

/*
 * Scoped GIL ownership (see ARCHITECTURE.md §3 "GIL ownership").
 *
 * Per-thread state; invariant: the thread holds the lock (exactly once)
 * iff GIL_HELD(), i.e. g_gil_depth > 0 || g_gil_base.
 *
 * - g_gil_depth: nesting of win32_gil_enter (callbacks re-entering MoonBit).
 * - g_gil_base: the thread "adopted" the GIL because a foreign-callback
 *   source (spawned thread, pool work/timer, WinRT delegate, ThreadScope) is
 *   live. The adopting ("home") thread is the one that runs MoonBit outside
 *   any callback; it keeps the lock while it runs MoonBit so callbacks on
 *   other threads only run while it is parked in a GIL-releasing call.
 * - g_gil_foreign: inside a foreign-callback trampoline that had to acquire
 *   the lock (win32_gil_callback_enter). Sources created there never set
 *   g_gil_base (the home thread already owns the adoption; a pool thread that
 *   kept the lock after its callback would deadlock everyone).
 *
 * g_gil_sources (process-wide) counts live sources. When it drops to 0 the
 * home thread gives its adoption back at the next boundary on that thread:
 * win32_gil_source_release (if it closed the last source itself),
 * win32_gil_exit, or win32_gil_restore (e.g. after join_thread / sleep_ms).
 * A source closed on another thread (a worker's own exit) is therefore
 * noticed when the home thread returns from its GIL-releasing wait.
 */
typedef struct {
  win32_defer_fn fn;
  void *ctx;
} win32_defer_entry_t;

#define WIN32_DEFER_INLINE_CAP 64

typedef struct {
  win32_defer_entry_t inline_buf[WIN32_DEFER_INLINE_CAP];
  win32_defer_entry_t *heap_buf;
  size_t len;
  size_t cap;
  int32_t draining;
  int32_t in_exit;
} win32_defer_queue_t;

typedef struct {
  int32_t depth;
  int32_t base;
  int32_t foreign;
  int32_t out_sp;
  int32_t last_com_hr;
  uint64_t out_slots[16];
  win32_defer_queue_t *defer_q;
} win32_gil_tls_t;
static GIL_TLS win32_gil_tls_t g_win32_tls = {0, 0, 0, 0, 0, {0}, NULL};
#define g_gil_depth (g_win32_tls.depth)
#define g_gil_base (g_win32_tls.base)
#define g_gil_foreign (g_win32_tls.foreign)
static volatile int64_t g_gil_sources = 0;

#define GIL_HELD() (g_gil_depth > 0 || g_gil_base != 0)

static void win32_drain_deferred_releases_unlocked(void);

#ifdef _WIN32
static INIT_ONCE g_defer_fls_once = INIT_ONCE_STATIC_INIT;
static DWORD g_defer_fls_idx = FLS_OUT_OF_INDEXES;

static VOID WINAPI win32_defer_fls_dtor(PVOID p) {
  win32_defer_queue_t *q = (win32_defer_queue_t *)p;
  if (q == NULL) return;
  q->in_exit = 1;
  if (!q->draining) {
    q->draining = 1;
    while (q->len > 0) {
      size_t idx = --q->len;
      win32_defer_entry_t e = (idx < WIN32_DEFER_INLINE_CAP)
                                  ? q->inline_buf[idx]
                                  : q->heap_buf[idx - WIN32_DEFER_INLINE_CAP];
      if (e.fn != NULL) {
        e.fn(e.ctx);
      }
    }
    q->draining = 0;
  }
  if (g_win32_tls.defer_q == q) {
    g_win32_tls.defer_q = NULL;
  }
  free(q->heap_buf);
  free(q);
}

static BOOL CALLBACK win32_defer_fls_init_cb(
    PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  g_defer_fls_idx = FlsAlloc(win32_defer_fls_dtor);
  return TRUE;
}
#else
static pthread_once_t g_defer_key_once = PTHREAD_ONCE_INIT;
static pthread_key_t g_defer_key;
static int g_defer_key_ready = 0;

static void win32_defer_pthread_dtor(void *p) {
  win32_defer_queue_t *q = (win32_defer_queue_t *)p;
  if (q == NULL) return;
  q->in_exit = 1;
  if (!q->draining) {
    q->draining = 1;
    while (q->len > 0) {
      size_t idx = --q->len;
      win32_defer_entry_t e = (idx < WIN32_DEFER_INLINE_CAP)
                                  ? q->inline_buf[idx]
                                  : q->heap_buf[idx - WIN32_DEFER_INLINE_CAP];
      if (e.fn != NULL) {
        e.fn(e.ctx);
      }
    }
    q->draining = 0;
  }
  if (g_win32_tls.defer_q == q) {
    g_win32_tls.defer_q = NULL;
  }
  free(q->heap_buf);
  free(q);
}

static void win32_defer_key_init(void) {
  if (pthread_key_create(&g_defer_key, win32_defer_pthread_dtor) == 0) {
    g_defer_key_ready = 1;
  }
}
#endif

static win32_defer_queue_t *win32_defer_get_queue(void) {
  win32_defer_queue_t *q = g_win32_tls.defer_q;
  if (q != NULL) {
    return q;
  }
  q = (win32_defer_queue_t *)calloc(1, sizeof(win32_defer_queue_t));
  if (q == NULL) {
    return NULL;
  }
  g_win32_tls.defer_q = q;
#ifdef _WIN32
  InitOnceExecuteOnce(&g_defer_fls_once, win32_defer_fls_init_cb, NULL, NULL);
  if (g_defer_fls_idx != FLS_OUT_OF_INDEXES) {
    FlsSetValue(g_defer_fls_idx, q);
  }
#else
  pthread_once(&g_defer_key_once, win32_defer_key_init);
  if (g_defer_key_ready) {
    pthread_setspecific(g_defer_key, q);
  }
#endif
  return q;
}

static size_t win32_defer_queue_len(void) {
  win32_defer_queue_t *q = g_win32_tls.defer_q;
  return q != NULL ? q->len : 0;
}

void win32_defer_same_thread(void *ctx, win32_defer_fn fn) {
  if (fn == NULL) return;
  win32_defer_queue_t *q = win32_defer_get_queue();
  if (q == NULL) {
    return;
  }
  if (q->len < WIN32_DEFER_INLINE_CAP) {
    q->inline_buf[q->len].fn = fn;
    q->inline_buf[q->len].ctx = ctx;
    q->len += 1;
    return;
  }
  size_t heap_idx = q->len - WIN32_DEFER_INLINE_CAP;
  if (heap_idx >= q->cap) {
    size_t new_cap = q->cap == 0 ? 64 : q->cap * 2;
    win32_defer_entry_t *nb = (win32_defer_entry_t *)realloc(
        q->heap_buf, new_cap * sizeof(win32_defer_entry_t));
    if (nb == NULL) {
      return;
    }
    q->heap_buf = nb;
    q->cap = new_cap;
  }
  q->heap_buf[heap_idx].fn = fn;
  q->heap_buf[heap_idx].ctx = ctx;
  q->len += 1;
}

static void win32_defer_com_release_cb(void *raw_com) {
  if (raw_com == NULL) return;
  typedef uint32_t(WIN32_COM_CALL * rel_fn)(void *);
  void **vtbl = *(void ***)raw_com;
  rel_fn fn = (rel_fn)vtbl[2];
  (void)fn(raw_com);
}

void win32_defer_com_release(void *raw_com) {
  if (raw_com == NULL) return;
  win32_defer_same_thread(raw_com, win32_defer_com_release_cb);
}

static void win32_defer_gil_source_release_cb(void *unused) {
  (void)unused;
  win32_gil_source_release();
}

void win32_defer_gil_source_release(void) {
  win32_defer_same_thread(NULL, win32_defer_gil_source_release_cb);
}

static void win32_drain_deferred_releases_unlocked(void) {
  win32_defer_queue_t *q = g_win32_tls.defer_q;
  if (q == NULL || q->len == 0 || q->draining) {
    return;
  }
#ifdef _WIN32
  DWORD saved_err = GetLastError();
#endif
  q->draining = 1;
  while (q->len > 0) {
    size_t idx = --q->len;
    win32_defer_entry_t e = (idx < WIN32_DEFER_INLINE_CAP)
                                ? q->inline_buf[idx]
                                : q->heap_buf[idx - WIN32_DEFER_INLINE_CAP];
    if (e.fn != NULL) {
      e.fn(e.ctx);
    }
  }
  q->draining = 0;
#ifdef _WIN32
  SetLastError(saved_err);
#endif
}

void win32_drain_deferred_releases(void) {
  win32_defer_queue_t *q = g_win32_tls.defer_q;
  if (q == NULL || q->len == 0 || q->draining) {
    return;
  }
#ifdef _WIN32
  DWORD saved_err = GetLastError();
#endif
  int32_t tok = 0;
  if (GIL_HELD()) {
    tok = (g_gil_depth << 1) | (g_gil_base ? 1 : 0);
    g_gil_depth = 0;
    g_gil_base = 0;
    gil_unlock();
  }
  q->draining = 1;
  while (q->len > 0) {
    size_t idx = --q->len;
    win32_defer_entry_t e = (idx < WIN32_DEFER_INLINE_CAP)
                                ? q->inline_buf[idx]
                                : q->heap_buf[idx - WIN32_DEFER_INLINE_CAP];
    if (e.fn != NULL) {
      e.fn(e.ctx);
    }
  }
  q->draining = 0;
  if (tok > 0) {
    win32_gil_restore(tok);
  }
#ifdef _WIN32
  SetLastError(saved_err);
#endif
}

/* ============================================================================
 * Reusable background dispose worker (never acquires the MoonBit GIL)
 * ============================================================================ */

typedef struct win32_bg_task {
  win32_bg_dispose_fn fn;
  void *ctx;
  struct win32_bg_task *next;
} win32_bg_task_t;

static win32_bg_task_t *g_bg_head = NULL;
static win32_bg_task_t *g_bg_tail = NULL;
static int64_t g_bg_pending = 0;
static int32_t g_bg_started = 0;

#ifdef _WIN32
static INIT_ONCE g_bg_once = INIT_ONCE_STATIC_INIT;
static CRITICAL_SECTION g_bg_cs;
static CONDITION_VARIABLE g_bg_cv;
static CONDITION_VARIABLE g_bg_idle_cv;

static BOOL CALLBACK win32_bg_init_cb(PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  InitializeCriticalSection(&g_bg_cs);
  InitializeConditionVariable(&g_bg_cv);
  InitializeConditionVariable(&g_bg_idle_cv);
  return TRUE;
}

static DWORD WINAPI win32_bg_worker_thread(LPVOID param) {
  (void)param;
  for (;;) {
    EnterCriticalSection(&g_bg_cs);
    while (g_bg_head == NULL) {
      SleepConditionVariableCS(&g_bg_cv, &g_bg_cs, INFINITE);
    }
    win32_bg_task_t *task = g_bg_head;
    g_bg_head = task->next;
    if (g_bg_head == NULL) {
      g_bg_tail = NULL;
    }
    LeaveCriticalSection(&g_bg_cs);

    if (task->fn != NULL) {
      task->fn(task->ctx);
    }
    free(task);

    EnterCriticalSection(&g_bg_cs);
    g_bg_pending -= 1;
    if (g_bg_pending == 0) {
      WakeAllConditionVariable(&g_bg_idle_cv);
    }
    LeaveCriticalSection(&g_bg_cs);
  }
  return 0;
}

static void win32_bg_ensure_started_locked(void) {
  if (!g_bg_started) {
    HANDLE h = CreateThread(NULL, 0, win32_bg_worker_thread, NULL, 0, NULL);
    if (h != NULL) {
      CloseHandle(h);
      g_bg_started = 1;
    }
  }
}

void win32_bg_dispose_init(void) {
  InitOnceExecuteOnce(&g_bg_once, win32_bg_init_cb, NULL, NULL);
  EnterCriticalSection(&g_bg_cs);
  win32_bg_ensure_started_locked();
  LeaveCriticalSection(&g_bg_cs);
}

void win32_bg_dispose_submit(void *ctx, win32_bg_dispose_fn fn) {
  if (fn == NULL) return;
  win32_bg_task_t *task = (win32_bg_task_t *)malloc(sizeof(win32_bg_task_t));
  if (task == NULL) return;
  task->fn = fn;
  task->ctx = ctx;
  task->next = NULL;
  InitOnceExecuteOnce(&g_bg_once, win32_bg_init_cb, NULL, NULL);
  EnterCriticalSection(&g_bg_cs);
  win32_bg_ensure_started_locked();
  if (!g_bg_started) {
    LeaveCriticalSection(&g_bg_cs);
    free(task);
    return;
  }
  if (g_bg_tail != NULL) {
    g_bg_tail->next = task;
  } else {
    g_bg_head = task;
  }
  g_bg_tail = task;
  g_bg_pending += 1;
  WakeConditionVariable(&g_bg_cv);
  LeaveCriticalSection(&g_bg_cs);
}

void win32_bg_dispose_wait_idle(void) {
  InitOnceExecuteOnce(&g_bg_once, win32_bg_init_cb, NULL, NULL);
  int32_t tok = win32_gil_release();
  EnterCriticalSection(&g_bg_cs);
  while (g_bg_pending > 0) {
    SleepConditionVariableCS(&g_bg_idle_cv, &g_bg_cs, INFINITE);
  }
  LeaveCriticalSection(&g_bg_cs);
  win32_gil_restore(tok);
}
#else
static pthread_mutex_t g_bg_mu = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t g_bg_cv = PTHREAD_COND_INITIALIZER;
static pthread_cond_t g_bg_idle_cv = PTHREAD_COND_INITIALIZER;

static void *win32_bg_worker_thread(void *param) {
  (void)param;
  for (;;) {
    pthread_mutex_lock(&g_bg_mu);
    while (g_bg_head == NULL) {
      pthread_cond_wait(&g_bg_cv, &g_bg_mu);
    }
    win32_bg_task_t *task = g_bg_head;
    g_bg_head = task->next;
    if (g_bg_head == NULL) {
      g_bg_tail = NULL;
    }
    pthread_mutex_unlock(&g_bg_mu);

    if (task->fn != NULL) {
      task->fn(task->ctx);
    }
    free(task);

    pthread_mutex_lock(&g_bg_mu);
    g_bg_pending -= 1;
    if (g_bg_pending == 0) {
      pthread_cond_broadcast(&g_bg_idle_cv);
    }
    pthread_mutex_unlock(&g_bg_mu);
  }
  return NULL;
}

static void win32_bg_ensure_started_locked(void) {
  if (!g_bg_started) {
    pthread_attr_t attr;
    pthread_t th;
    pthread_attr_init(&attr);
    pthread_attr_setdetachstate(&attr, PTHREAD_CREATE_DETACHED);
    if (pthread_create(&th, &attr, win32_bg_worker_thread, NULL) == 0) {
      g_bg_started = 1;
    }
    pthread_attr_destroy(&attr);
  }
}

void win32_bg_dispose_init(void) {
  pthread_mutex_lock(&g_bg_mu);
  win32_bg_ensure_started_locked();
  pthread_mutex_unlock(&g_bg_mu);
}

void win32_bg_dispose_submit(void *ctx, win32_bg_dispose_fn fn) {
  if (fn == NULL) return;
  win32_bg_task_t *task = (win32_bg_task_t *)malloc(sizeof(win32_bg_task_t));
  if (task == NULL) return;
  task->fn = fn;
  task->ctx = ctx;
  task->next = NULL;
  pthread_mutex_lock(&g_bg_mu);
  win32_bg_ensure_started_locked();
  if (!g_bg_started) {
    pthread_mutex_unlock(&g_bg_mu);
    free(task);
    return;
  }
  if (g_bg_tail != NULL) {
    g_bg_tail->next = task;
  } else {
    g_bg_head = task;
  }
  g_bg_tail = task;
  g_bg_pending += 1;
  pthread_cond_signal(&g_bg_cv);
  pthread_mutex_unlock(&g_bg_mu);
}

void win32_bg_dispose_wait_idle(void) {
  int32_t tok = win32_gil_release();
  pthread_mutex_lock(&g_bg_mu);
  while (g_bg_pending > 0) {
    pthread_cond_wait(&g_bg_idle_cv, &g_bg_mu);
  }
  pthread_mutex_unlock(&g_bg_mu);
  win32_gil_restore(tok);
}
#endif

static volatile int32_t g_abort_on_rt_gil = -1; /* -1 unset, 0 off, 1 on */

int32_t win32_is_realtime_thread(void) {
#ifdef _WIN32
  int prio = GetThreadPriority(GetCurrentThread());
  if (prio != THREAD_PRIORITY_ERROR_RETURN &&
      prio >= THREAD_PRIORITY_TIME_CRITICAL) {
    return 1;
  }
  DWORD pclass = GetPriorityClass(GetCurrentProcess());
  if (pclass == REALTIME_PRIORITY_CLASS) {
    return 1;
  }
  return 0;
#else
  return 0;
#endif
}

static int32_t gil_abort_on_rt_enabled(void) {
  int32_t v = atomic_load_i32(&g_abort_on_rt_gil);
  if (v >= 0) {
    return v;
  }
#ifdef _WIN32
  char buf[8];
  DWORD n = GetEnvironmentVariableA("WIN32_ABORT_ON_RT_GIL", buf, (DWORD)sizeof(buf));
  v = (n == 1 && buf[0] == '1') ? 1 : 0;
#else
  const char *env = getenv("WIN32_ABORT_ON_RT_GIL");
  v = (env != NULL && env[0] == '1' && env[1] == '\0') ? 1 : 0;
#endif
  atomic_store_i32(&g_abort_on_rt_gil, v);
  return v;
}

static void gil_check_rt_guard(void) {
  if (gil_abort_on_rt_enabled() && win32_is_realtime_thread()) {
    abort();
  }
}

static void gil_maybe_drop(void) {
  if (g_gil_base && atomic_load_i64(&g_gil_sources) <= 0) {
    g_gil_base = 0;
    if (g_gil_depth == 0) {
      gil_unlock();
    }
  }
}

int32_t win32_gil_enter(void) {
  gil_check_rt_guard();
  if (GIL_HELD()) {
    g_gil_depth += 1;
    return 0;
  }
  gil_lock();
  g_gil_depth = 1;
  return 1;
}

void win32_gil_exit(int32_t acquired) {
  (void)acquired; /* the lock is dropped when the thread stops holding it */
  if (g_gil_depth > 0) {
    g_gil_depth -= 1;
    if (!GIL_HELD()) {
      gil_unlock();
    }
  }
  gil_maybe_drop();
  if (!GIL_HELD()) {
    win32_drain_deferred_releases_unlocked();
  }
}

/* Token: (depth << 1) | base, 0 when the thread did not hold the GIL. */
int32_t win32_gil_release(void) {
  win32_gil_tls_t *t = &g_win32_tls;
  int32_t token = 0;
  if (t->depth > 0 || t->base != 0) {
    token = (t->depth << 1) | (t->base ? 1 : 0);
    t->depth = 0;
    t->base = 0;
    gil_unlock();
  }
  win32_drain_deferred_releases_unlocked();
  return token;
}

int32_t win32_gil_leaf_release(void) {
  win32_gil_tls_t *t = &g_win32_tls;
  if (t->depth <= 0 && t->base == 0) {
    if (win32_defer_queue_len() >= WIN32_DEFER_INLINE_CAP) {
      win32_drain_deferred_releases_unlocked();
    }
    return 0;
  }
  if (atomic_load_i32(&g_gil_waiters) == 0 &&
      win32_defer_queue_len() < WIN32_DEFER_INLINE_CAP) {
    return 0;
  }
  int32_t token = (t->depth << 1) | (t->base ? 1 : 0);
  t->depth = 0;
  t->base = 0;
  gil_unlock();
  win32_drain_deferred_releases_unlocked();
  return token;
}

void win32_gil_restore(int32_t token) {
  if (token <= 0) {
    return;
  }
  win32_gil_tls_t *t = &g_win32_tls;
  int need_lock = (t->depth <= 0 && t->base == 0);
  int maybe_drop = ((token & 1) != 0 && atomic_load_i64(&g_gil_sources) <= 0);
#ifdef _WIN32
  DWORD saved_err = (need_lock || maybe_drop) ? GetLastError() : 0;
#endif
  /* Always re-acquire the GIL before checking g_gil_sources: a foreign
   * callback may have decremented g_gil_sources to 0 while still holding the
   * lock (before win32_gil_callback_exit). Acquiring first guarantees mutual
   * exclusion; gil_maybe_drop() then immediately unlocks if sources == 0. */
  if (need_lock) {
    gil_lock();
  }
  t->depth = token >> 1;
  if (token & 1) {
    t->base = 1;
  }
  gil_maybe_drop();
  if (!GIL_HELD()) {
    win32_drain_deferred_releases_unlocked();
  }
#ifdef _WIN32
  if (need_lock || maybe_drop) {
    SetLastError(saved_err);
  }
#endif
}

int32_t win32_gil_callback_enter(void) {
  int32_t acquired = win32_gil_enter();
  if (acquired) {
    g_gil_foreign += 1;
  }
  return acquired;
}

void win32_gil_callback_exit(int32_t acquired) {
  if (acquired && g_gil_foreign > 0) {
    g_gil_foreign -= 1;
  }
  win32_gil_exit(acquired);
}

void win32_gil_source_acquire(void) {
  if (g_gil_foreign == 0 && !g_gil_base) {
    if (!GIL_HELD()) {
      gil_lock();
    }
    g_gil_base = 1;
  }
  atomic_inc_i64(&g_gil_sources);
}

void win32_gil_source_release(void) {
  if (atomic_dec_i64(&g_gil_sources) < 0) {
    atomic_inc_i64(&g_gil_sources); /* unbalanced release: clamp at 0 */
  }
  gil_maybe_drop();
}

int64_t win32_gil_sources(void) {
  win32_drain_deferred_releases();
  return atomic_load_i64(&g_gil_sources);
}

int32_t win32_gil_adopted(void) {
  win32_drain_deferred_releases();
  return g_gil_base ? 1 : 0;
}

/* Legacy (Wave 6-9): permanent adoption = a source that is never released. */
void win32_gil_adopt(void) {
  win32_gil_source_acquire();
}

int32_t win32_gil_held(void) {
  win32_drain_deferred_releases();
  return GIL_HELD() ? 1 : 0;
}

/* Host/unit tests: can another OS thread take the GIL right now? */
#ifdef _WIN32
static DWORD WINAPI gil_probe_free_thread(LPVOID param) {
  gil_ensure_init();
  int32_t ok = TryEnterCriticalSection(&g_gil_cs) ? 1 : 0;
  if (ok) {
    LeaveCriticalSection(&g_gil_cs);
  }
  *(int32_t *)param = ok;
  return 0;
}

static DWORD WINAPI gil_probe_callback_thread(LPVOID param) {
  int32_t acquired = win32_gil_callback_enter();
  int32_t held = GIL_HELD() ? 1 : 0;
  int32_t foreign = g_gil_foreign;
  win32_gil_source_acquire(); /* must not adopt on a callback thread */
  int32_t base = g_gil_base;
  win32_gil_source_release();
  win32_gil_callback_exit(acquired);
  int32_t after = GIL_HELD() ? 1 : 0;
  *(int32_t *)param = acquired + held * 2 + foreign * 4 + base * 8 + after * 16;
  return 0;
}

static int32_t gil_run_probe(LPTHREAD_START_ROUTINE fn) {
  int32_t out = -1;
  HANDLE h = CreateThread(NULL, 0, fn, &out, 0, NULL);
  if (h == NULL) return -1;
  WaitForSingleObject(h, INFINITE);
  CloseHandle(h);
  return out;
}
#else
static void *gil_probe_free_thread(void *param) {
  int32_t ok = pthread_mutex_trylock(&g_gil_mu) == 0 ? 1 : 0;
  if (ok) {
    pthread_mutex_unlock(&g_gil_mu);
  }
  *(int32_t *)param = ok;
  return NULL;
}

static void *gil_probe_callback_thread(void *param) {
  int32_t acquired = win32_gil_callback_enter();
  int32_t held = GIL_HELD() ? 1 : 0;
  int32_t foreign = g_gil_foreign;
  win32_gil_source_acquire(); /* must not adopt on a callback thread */
  int32_t base = g_gil_base;
  win32_gil_source_release();
  win32_gil_callback_exit(acquired);
  int32_t after = GIL_HELD() ? 1 : 0;
  *(int32_t *)param = acquired + held * 2 + foreign * 4 + base * 8 + after * 16;
  return NULL;
}

static int32_t gil_run_probe(void *(*fn)(void *)) {
  int32_t out = -1;
  pthread_t t;
  if (pthread_create(&t, NULL, fn, &out) != 0) return -1;
  pthread_join(t, NULL);
  return out;
}
#endif

/* 1 if no thread holds the GIL (probed from a fresh OS thread). Call while
 * the current thread does NOT hold it, or expect 0. */
int32_t win32_test_gil_free_elsewhere(void) {
  return gil_run_probe(gil_probe_free_thread);
}

#ifndef _WIN32
#include <time.h>
#include <unistd.h>
#ifdef __APPLE__
#include <mach/mach.h>
#endif
#endif

int64_t win32_test_now_ns(void) {
#ifdef _WIN32
  LARGE_INTEGER freq, cnt;
  QueryPerformanceFrequency(&freq);
  QueryPerformanceCounter(&cnt);
  return (int64_t)((cnt.QuadPart * 1000000000LL) / freq.QuadPart);
#else
  struct timespec ts;
  clock_gettime(CLOCK_MONOTONIC, &ts);
  return (int64_t)ts.tv_sec * 1000000000LL + (int64_t)ts.tv_nsec;
#endif
}

int64_t win32_process_rss_kb(void) {
#ifdef _WIN32
  typedef struct {
    DWORD cb;
    DWORD PageFaultCount;
    SIZE_T PeakWorkingSetSize;
    SIZE_T WorkingSetSize;
    SIZE_T QuotaPeakPagedPoolUsage;
    SIZE_T QuotaPagedPoolUsage;
    SIZE_T QuotaPeakNonPagedPoolUsage;
    SIZE_T QuotaNonPagedPoolUsage;
    SIZE_T PagefileUsage;
    SIZE_T PeakPagefileUsage;
  } win32_pmc_t;
  typedef BOOL(WINAPI *k32_get_pmc_fn)(HANDLE, win32_pmc_t *, DWORD);
  HMODULE hk32 = GetModuleHandleW(L"kernel32.dll");
  if (hk32 != NULL) {
    k32_get_pmc_fn fn = (k32_get_pmc_fn)GetProcAddress(hk32, "K32GetProcessMemoryInfo");
    if (fn != NULL) {
      win32_pmc_t pmc;
      memset(&pmc, 0, sizeof(pmc));
      pmc.cb = sizeof(pmc);
      if (fn(GetCurrentProcess(), &pmc, sizeof(pmc))) {
        return (int64_t)(pmc.WorkingSetSize / 1024u);
      }
    }
  }
  return 0;
#elif defined(__APPLE__)
  struct mach_task_basic_info info;
  mach_msg_type_number_t count = MACH_TASK_BASIC_INFO_COUNT;
  if (task_info(mach_task_self(), MACH_TASK_BASIC_INFO,
                (task_info_t)&info, &count) == KERN_SUCCESS) {
    return (int64_t)(info.resident_size / 1024u);
  }
  return 0;
#else
  FILE *f = fopen("/proc/self/statm", "r");
  if (!f) return 0;
  long size = 0, resident = 0;
  int ok = fscanf(f, "%ld %ld", &size, &resident);
  fclose(f);
  if (ok == 2) {
    long ps = sysconf(_SC_PAGESIZE);
    return (int64_t)((resident * ps) / 1024L);
  }
  return 0;
#endif
}

typedef struct {
  int64_t shared_non_atomic; /* mutated ONLY while holding the GIL */
  int32_t iters;
  int32_t err_mismatch;
} gil_stress_ctx_t;

#ifdef _WIN32
static DWORD WINAPI gil_stress_worker(LPVOID param) {
#else
static void *gil_stress_worker(void *param) {
#endif
  gil_stress_ctx_t *ctx = (gil_stress_ctx_t *)param;
  int32_t i;
  for (i = 0; i < ctx->iters; i++) {
    int32_t acq = win32_gil_callback_enter();
    /* Simulate non-atomic MoonBit RC mutation + nested release/restore */
    int64_t v = ctx->shared_non_atomic;
    ctx->shared_non_atomic = v + 1;
    if ((i & 63) == 0) {
      /* Exercise source_acquire/release inside foreign callback (must not adopt) */
      win32_gil_source_acquire();
      win32_gil_source_release();
    }
    if ((i & 127) == 0) {
      int32_t tok = win32_gil_release();
#ifdef _WIN32
      SetLastError(12345u);
      win32_gil_restore(tok);
      if (GetLastError() != 12345u) {
        ctx->err_mismatch = 1;
      }
#else
      win32_gil_restore(tok);
#endif
    }
    win32_gil_callback_exit(acq);
  }
  win32_gil_source_release();
#ifdef _WIN32
  return 0;
#else
  return NULL;
#endif
}

int64_t win32_test_gil_stress(int32_t nthreads, int32_t iters) {
  if (nthreads <= 0 || nthreads > 32 || iters <= 0) return -1;
  gil_stress_ctx_t ctx = {0, iters, 0};
  int32_t i;
#ifdef _WIN32
  HANDLE hs[32];
  for (i = 0; i < nthreads; i++) {
    win32_gil_source_acquire();
    hs[i] = CreateThread(NULL, 0, gil_stress_worker, &ctx, 0, NULL);
    if (hs[i] == NULL) {
      win32_gil_source_release();
      return -1;
    }
  }
  /* Main thread repeatedly releases/restores GIL while workers hammer it */
  for (i = 0; i < iters; i++) {
    int32_t tok = win32_gil_release();
    SetLastError(54321u);
    win32_gil_restore(tok);
    if (GetLastError() != 54321u) {
      ctx.err_mismatch = 1;
    }
    if (GIL_HELD()) {
      ctx.shared_non_atomic += 1;
    } else {
      break;
    }
  }
  int32_t tok = win32_gil_release();
  WaitForMultipleObjects((DWORD)nthreads, hs, TRUE, INFINITE);
  win32_gil_restore(tok);
  for (i = 0; i < nthreads; i++) CloseHandle(hs[i]);
#else
  pthread_t ts[32];
  for (i = 0; i < nthreads; i++) {
    win32_gil_source_acquire();
    if (pthread_create(&ts[i], NULL, gil_stress_worker, &ctx) != 0) {
      win32_gil_source_release();
      return -1;
    }
  }
  /* Main thread repeatedly releases/restores GIL while workers hammer it */
  int64_t main_incs = 0;
  for (i = 0; i < iters; i++) {
    int32_t tok = win32_gil_release();
    win32_gil_restore(tok);
    if (GIL_HELD()) {
      ctx.shared_non_atomic += 1;
      main_incs += 1;
    } else {
      /* All workers already finished and dropped g_gil_sources to 0 */
      break;
    }
  }
  int32_t tok = win32_gil_release();
  for (i = 0; i < nthreads; i++) pthread_join(ts[i], NULL);
  win32_gil_restore(tok);
  if (ctx.err_mismatch || GIL_HELD() || atomic_load_i64(&g_gil_sources) != 0) {
    return -1;
  }
  return ctx.shared_non_atomic - main_incs;
#endif
  if (ctx.err_mismatch || GIL_HELD() || atomic_load_i64(&g_gil_sources) != 0) {
    return -1;
  }
  return (int64_t)nthreads * (int64_t)iters;
}

typedef struct {
  volatile int64_t entered;
  volatile int64_t in_callback;
  volatile int64_t sources_dropped;
} gil_restore_race_ctx_t;

#ifdef _WIN32
static DWORD WINAPI gil_restore_race_worker(LPVOID param) {
#else
static void *gil_restore_race_worker(void *param) {
#endif
  gil_restore_race_ctx_t *ctx = (gil_restore_race_ctx_t *)param;
  int32_t acquired = win32_gil_callback_enter();
  atomic_inc_i64(&ctx->in_callback);
  atomic_inc_i64(&ctx->entered);
  /* Drop the last source while still holding the GIL and executing work. */
  win32_gil_source_release();
  atomic_inc_i64(&ctx->sources_dropped);
#ifdef _WIN32
  Sleep(20);
#else
  usleep(20000);
#endif
  atomic_dec_i64(&ctx->in_callback);
  win32_gil_callback_exit(acquired);
#ifdef _WIN32
  return 0;
#else
  return NULL;
#endif
}

/* Regression test for the Scoped GIL restore race:
 * Main thread adopts the GIL (1 source), releases it, and waits until a worker
 * enters win32_gil_callback_enter and drops g_gil_sources to 0 while still
 * inside the callback. Main then calls win32_gil_restore(tok) and checks that
 * the worker has already exited (in_callback == 0). Returns 1 on pass. */
int32_t win32_test_gil_restore_race(void) {
  gil_restore_race_ctx_t ctx = {0, 0, 0};
  win32_gil_source_acquire();
  int32_t tok = win32_gil_release();
#ifdef _WIN32
  HANDLE h = CreateThread(NULL, 0, gil_restore_race_worker, &ctx, 0, NULL);
  if (h == NULL) {
    win32_gil_restore(tok);
    win32_gil_source_release();
    return 0;
  }
  while (atomic_load_i64(&ctx.sources_dropped) == 0) {
    Sleep(1);
  }
#else
  pthread_t t;
  if (pthread_create(&t, NULL, gil_restore_race_worker, &ctx) != 0) {
    win32_gil_restore(tok);
    win32_gil_source_release();
    return 0;
  }
  while (atomic_load_i64(&ctx.sources_dropped) == 0) {
    usleep(1000);
  }
#endif
  /* Worker dropped g_gil_sources to 0 but still holds the GIL for ~20ms. */
  win32_gil_restore(tok);
  int64_t still_in_cb = atomic_load_i64(&ctx.in_callback);
#ifdef _WIN32
  WaitForSingleObject(h, INFINITE);
  CloseHandle(h);
#else
  pthread_join(t, NULL);
#endif
  return (still_in_cb == 0 && !GIL_HELD() && atomic_load_i64(&g_gil_sources) == 0) ? 1 : 0;
}

/* Simulate a foreign callback arriving on a fresh OS thread (must only be
 * called while no thread owns the GIL, else it blocks until released).
 * Returns bits: 1 acquired, 2 held inside, 4 foreign-flagged, 8 adopted by a
 * source created inside (expected 0), 16 still held after exit (expected 0). */
int32_t win32_test_gil_foreign_callback(void) {
  return gil_run_probe(gil_probe_callback_thread);
}

/* ============================================================================
 * Raw pointer & memory helpers
 * ============================================================================ */

static volatile uint64_t g_keep_alive_sink = 0;

void win32_keep_alive(moonbit_bytes_t b) {
  g_keep_alive_sink = (uint64_t)(uintptr_t)b;
}

void win32_keep_alive_string(moonbit_string_t s) {
  g_keep_alive_sink = (uint64_t)(uintptr_t)s;
}

void win32_keep_alive_com(void *obj) {
  g_keep_alive_sink = (uint64_t)(uintptr_t)obj;
}

uint64_t win32_fixed_bytes_ptr(moonbit_bytes_t b) {
  return (uint64_t)(uintptr_t)b;
}

uint32_t win32_ptr_read_u8(uint64_t addr) {
  if (addr == 0) return 0;
  return (uint32_t)(*(const uint8_t *)(uintptr_t)addr);
}

uint32_t win32_ptr_read_u16(uint64_t addr) {
  if (addr == 0) return 0;
  uint16_t v = 0;
  memcpy(&v, (const void *)(uintptr_t)addr, sizeof(v));
  return (uint32_t)v;
}

uint32_t win32_ptr_read_u32(uint64_t addr) {
  if (addr == 0) return 0;
  uint32_t v = 0;
  memcpy(&v, (const void *)(uintptr_t)addr, sizeof(v));
  return v;
}

uint64_t win32_ptr_read_u64(uint64_t addr) {
  if (addr == 0) return 0;
  uint64_t v = 0;
  memcpy(&v, (const void *)(uintptr_t)addr, sizeof(v));
  return v;
}

void win32_ptr_write_u8(uint64_t addr, uint32_t v) {
  if (addr == 0) return;
  *(uint8_t *)(uintptr_t)addr = (uint8_t)v;
}

void win32_ptr_write_u16(uint64_t addr, uint32_t v) {
  if (addr == 0) return;
  uint16_t x = (uint16_t)v;
  memcpy((void *)(uintptr_t)addr, &x, sizeof(x));
}

void win32_ptr_write_u32(uint64_t addr, uint32_t v) {
  if (addr == 0) return;
  memcpy((void *)(uintptr_t)addr, &v, sizeof(v));
}

void win32_ptr_write_u64(uint64_t addr, uint64_t v) {
  if (addr == 0) return;
  memcpy((void *)(uintptr_t)addr, &v, sizeof(v));
}

void win32_ptr_copy_to_bytes(uint64_t src, moonbit_bytes_t dst, int32_t len) {
  if (src == 0 || dst == NULL || len <= 0) return;
  int32_t avail = (int32_t)Moonbit_array_length(dst);
  if (len > avail) len = avail;
  if (len <= 0) return;
  memcpy(dst, (const void *)(uintptr_t)src, (size_t)len);
}

void win32_ptr_copy_from_bytes(uint64_t dst, moonbit_bytes_t src, int32_t len) {
  if (dst == 0 || src == NULL || len <= 0) return;
  int32_t avail = (int32_t)Moonbit_array_length(src);
  if (len > avail) len = avail;
  if (len <= 0) return;
  memcpy((void *)(uintptr_t)dst, src, (size_t)len);
}

int32_t win32_ptr_cstr_len(uint64_t addr, int32_t max_len) {
  if (addr == 0 || max_len <= 0) return 0;
  const uint8_t *p = (const uint8_t *)(uintptr_t)addr;
  int32_t i = 0;
  while (i < max_len && p[i] != 0) {
    i += 1;
  }
  return i;
}

int32_t win32_ptr_wcstr_len(uint64_t addr, int32_t max_units) {
  if (addr == 0 || max_units <= 0) return 0;
  const uint8_t *p = (const uint8_t *)(uintptr_t)addr;
  int32_t i = 0;
  while (i < max_units) {
    uint16_t u = 0;
    memcpy(&u, p + (size_t)i * 2, sizeof(u));
    if (u == 0) break;
    i += 1;
  }
  return i;
}

/* ============================================================================
 * OwnedHandle (RAII external object with CloseHandle finalizer)
 * ============================================================================ */

/* Handle families with their own close function. Kind 0 (kernel HANDLE) uses
 * CloseHandle; the others are resolved lazily with LoadLibraryW/GetProcAddress
 * so Win32Runtime itself keeps linking only kernel32.lib. Keep in sync with
 * the `HandleKind` enum in handle.mbt. */
enum {
  WIN32_HANDLE_KERNEL = 0,
  WIN32_HANDLE_WINHTTP = 1,
  WIN32_HANDLE_CERT_STORE = 2,
  WIN32_HANDLE_KIND_COUNT = 3
};

typedef struct {
  uint64_t handle;
  int32_t closed;
  int32_t kind;
} win32_owned_handle_t;

static volatile int64_t g_live_handles_by_kind[WIN32_HANDLE_KIND_COUNT] = {0, 0, 0};

static int32_t handle_kind_ok(int32_t kind) {
  return kind >= 0 && kind < WIN32_HANDLE_KIND_COUNT;
}

static void live_handle_inc(int32_t kind) {
  atomic_inc_i64(&g_live_handles);
  atomic_inc_i64(&g_live_handles_by_kind[kind]);
}

static void live_handle_dec(int32_t kind) {
  atomic_dec_i64(&g_live_handles);
  atomic_dec_i64(&g_live_handles_by_kind[kind]);
}

static int32_t handle_is_invalid_raw(uint64_t h) {
  return h == 0 || h == UINT64_MAX;
}

#ifdef _WIN32
typedef BOOL(WINAPI *win32_close_handle1_fn)(void *);
typedef BOOL(WINAPI *win32_close_handle2_fn)(void *, DWORD);

static INIT_ONCE g_winhttp_close_once = INIT_ONCE_STATIC_INIT;
static INIT_ONCE g_cert_close_once = INIT_ONCE_STATIC_INIT;
static win32_close_handle1_fn g_winhttp_close_handle = NULL;
static win32_close_handle2_fn g_cert_close_store = NULL;

static BOOL CALLBACK winhttp_close_init_cb(PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  HMODULE mod = LoadLibraryExW(L"winhttp.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  if (mod != NULL) {
    g_winhttp_close_handle =
        (win32_close_handle1_fn)GetProcAddress(mod, "WinHttpCloseHandle");
  }
  return TRUE;
}

static BOOL CALLBACK cert_close_init_cb(PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  HMODULE mod = LoadLibraryExW(L"crypt32.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  if (mod != NULL) {
    g_cert_close_store = (win32_close_handle2_fn)GetProcAddress(mod, "CertCloseStore");
  }
  return TRUE;
}
#endif

/* Close `h` directly without touching the GIL (for background dispose worker
 * and non-blocking KERNEL CloseHandle inside finalizer). */
static int32_t close_raw_handle_kind_direct(uint64_t h, int32_t kind, uint32_t flags) {
  if (handle_is_invalid_raw(h)) {
    return 1;
  }
#ifdef _WIN32
  BOOL ok = FALSE;
  switch (kind) {
  case WIN32_HANDLE_WINHTTP:
    InitOnceExecuteOnce(&g_winhttp_close_once, winhttp_close_init_cb, NULL, NULL);
    if (g_winhttp_close_handle != NULL) {
      ok = g_winhttp_close_handle((void *)(uintptr_t)h);
    } else {
      SetLastError(ERROR_PROC_NOT_FOUND);
    }
    break;
  case WIN32_HANDLE_CERT_STORE:
    InitOnceExecuteOnce(&g_cert_close_once, cert_close_init_cb, NULL, NULL);
    if (g_cert_close_store != NULL) {
      ok = g_cert_close_store((void *)(uintptr_t)h, (DWORD)flags);
    } else {
      SetLastError(ERROR_PROC_NOT_FOUND);
    }
    break;
  default:
    ok = CloseHandle((HANDLE)(uintptr_t)h);
    break;
  }
  return ok ? 1 : 0;
#else
  (void)h;
  (void)kind;
  (void)flags;
  return 1;
#endif
}

/* Close `h` explicitly from MoonBit with leaf GIL release and GetLastError()
 * preserved across GIL restore. */
static int32_t close_raw_handle_kind(uint64_t h, int32_t kind, uint32_t flags) {
  if (handle_is_invalid_raw(h)) {
    return 1;
  }
#ifdef _WIN32
  int32_t tok = win32_gil_leaf_release();
  int32_t ok = close_raw_handle_kind_direct(h, kind, flags);
  DWORD err = GetLastError();
  win32_gil_restore(tok);
  SetLastError(err);
  return ok;
#else
  (void)h;
  (void)kind;
  (void)flags;
  return 1;
#endif
}

typedef struct {
  uint64_t handle;
  int32_t kind;
} win32_bg_handle_close_t;

static void win32_bg_close_handle_cb(void *ctx) {
  win32_bg_handle_close_t *t = (win32_bg_handle_close_t *)ctx;
  if (t == NULL) return;
  (void)close_raw_handle_kind_direct(t->handle, t->kind, 0);
  free(t);
}

static void win32_handle_finalize(void *p) {
  if (p == NULL) return;
  win32_owned_handle_t *oh = (win32_owned_handle_t *)p;
  if (!oh->closed) {
    oh->closed = 1;
    uint64_t h = oh->handle;
    int32_t kind = oh->kind;
    oh->handle = 0;
    if (!handle_is_invalid_raw(h)) {
      live_handle_dec(kind);
      if (kind == WIN32_HANDLE_KERNEL) {
        /* Fast non-blocking kernel CloseHandle: no GIL release in finalizer. */
        (void)close_raw_handle_kind_direct(h, kind, 0);
      } else {
        /* WinHTTP / CertStore close may block: offload to background dispose worker. */
        win32_bg_handle_close_t *t =
            (win32_bg_handle_close_t *)malloc(sizeof(win32_bg_handle_close_t));
        if (t != NULL) {
          t->handle = h;
          t->kind = kind;
          win32_bg_dispose_submit(t, win32_bg_close_handle_cb);
        }
      }
    }
  }
}

void *win32_handle_wrap_kind(uint64_t raw_handle, int32_t kind) {
  int32_t safe_kind = handle_kind_ok(kind) ? kind : WIN32_HANDLE_KERNEL;
  if (safe_kind != WIN32_HANDLE_KERNEL && !handle_is_invalid_raw(raw_handle)) {
    win32_bg_dispose_init();
  }
  win32_owned_handle_t *oh = (win32_owned_handle_t *)moonbit_make_external_object(
      win32_handle_finalize, sizeof(win32_owned_handle_t));
  oh->kind = safe_kind;
  if (handle_is_invalid_raw(raw_handle)) {
    oh->handle = 0;
    oh->closed = 1;
  } else {
    oh->handle = raw_handle;
    oh->closed = 0;
    live_handle_inc(oh->kind);
  }
  return oh;
}

void *win32_handle_wrap(uint64_t raw_handle) {
  return win32_handle_wrap_kind(raw_handle, WIN32_HANDLE_KERNEL);
}

int32_t win32_handle_kind(void *obj) {
  if (obj == NULL) return WIN32_HANDLE_KERNEL;
  return ((win32_owned_handle_t *)obj)->kind;
}

uint64_t win32_handle_raw(void *obj) {
  if (obj == NULL) return 0;
  win32_owned_handle_t *oh = (win32_owned_handle_t *)obj;
  return oh->closed ? 0 : oh->handle;
}

int32_t win32_handle_is_valid(void *obj) {
  if (obj == NULL) return 0;
  win32_owned_handle_t *oh = (win32_owned_handle_t *)obj;
  return (!oh->closed && !handle_is_invalid_raw(oh->handle)) ? 1 : 0;
}

int32_t win32_handle_close_flags(void *obj, uint32_t flags) {
  if (obj == NULL) return 1;
  win32_owned_handle_t *oh = (win32_owned_handle_t *)obj;
  if (oh->closed) return 1;
  oh->closed = 1;
  uint64_t h = oh->handle;
  oh->handle = 0;
  if (handle_is_invalid_raw(h)) return 1;
  live_handle_dec(oh->kind);
  return close_raw_handle_kind(h, oh->kind, flags);
}

int32_t win32_handle_close(void *obj) {
  return win32_handle_close_flags(obj, 0);
}

uint64_t win32_handle_take(void *obj) {
  if (obj == NULL) return 0;
  win32_owned_handle_t *oh = (win32_owned_handle_t *)obj;
  if (oh->closed) return 0;
  oh->closed = 1;
  uint64_t h = oh->handle;
  oh->handle = 0;
  if (!handle_is_invalid_raw(h)) {
    live_handle_dec(oh->kind);
  }
  return h;
}

int64_t win32_live_handles_kind(int32_t kind) {
  if (!handle_kind_ok(kind)) return 0;
  return atomic_load_i64(&g_live_handles_by_kind[kind]);
}

int64_t win32_live_handles(void) {
  return atomic_load_i64(&g_live_handles);
}

/* ============================================================================
 * ComPtr (IUnknown* external object + generic vtable dispatch trampolines)
 * ============================================================================ */

typedef int32_t(WIN32_COM_CALL *com_qi_fn)(void *, const void *, void **);
typedef uint32_t(WIN32_COM_CALL *com_addref_fn)(void *);
typedef uint32_t(WIN32_COM_CALL *com_release_fn)(void *);

typedef int32_t(WIN32_COM_CALL *com_fn0)(void *);
typedef int32_t(WIN32_COM_CALL *com_fn1)(void *, uint64_t);
typedef int32_t(WIN32_COM_CALL *com_fn2)(void *, uint64_t, uint64_t);
typedef int32_t(WIN32_COM_CALL *com_fn3)(void *, uint64_t, uint64_t, uint64_t);
typedef int32_t(WIN32_COM_CALL *com_fn4)(void *, uint64_t, uint64_t, uint64_t, uint64_t);
typedef int32_t(WIN32_COM_CALL *com_fn5)(void *, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t);
typedef int32_t(WIN32_COM_CALL *com_fn6)(void *, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t);

typedef struct {
  void *ptr;
} win32_com_ptr_t;

static void **com_vtable(void *com_obj) {
  return *(void ***)com_obj;
}

static uint32_t com_invoke_release(void *com_obj) {
  if (com_obj == NULL) return 0;
  void **vtbl = com_vtable(com_obj);
  com_release_fn fn = (com_release_fn)vtbl[2];
  int32_t tok = win32_gil_release();
  uint32_t rc = fn(com_obj);
  win32_gil_restore(tok);
  return rc;
}

static uint32_t com_invoke_addref(void *com_obj) {
  if (com_obj == NULL) return 0;
  void **vtbl = com_vtable(com_obj);
  com_addref_fn fn = (com_addref_fn)vtbl[1];
  int32_t tok = win32_gil_leaf_release();
  uint32_t rc = fn(com_obj);
  win32_gil_restore(tok);
  return rc;
}

static void win32_com_finalize(void *p) {
  if (p == NULL) return;
  win32_com_ptr_t *cp = (win32_com_ptr_t *)p;
  if (cp->ptr != NULL) {
    void *raw = cp->ptr;
    cp->ptr = NULL;
    atomic_dec_i64(&g_live_com_ptrs);
    /* Defer IUnknown::Release to the same thread outside Perceus decref. */
    win32_defer_com_release(raw);
  }
}

void *win32_com_wrap(uint64_t raw_ptr) {
  if (win32_defer_queue_len() >= WIN32_DEFER_INLINE_CAP) {
    win32_drain_deferred_releases();
  }
  win32_com_ptr_t *cp = (win32_com_ptr_t *)moonbit_make_external_object(
      win32_com_finalize, sizeof(win32_com_ptr_t));
  cp->ptr = (void *)(uintptr_t)raw_ptr;
  if (cp->ptr != NULL) {
    atomic_inc_i64(&g_live_com_ptrs);
  }
  return cp;
}

uint64_t win32_com_raw(void *obj) {
  if (obj == NULL) return 0;
  win32_com_ptr_t *cp = (win32_com_ptr_t *)obj;
  return (uint64_t)(uintptr_t)cp->ptr;
}

int32_t win32_com_is_null(void *obj) {
  if (obj == NULL) return 1;
  win32_com_ptr_t *cp = (win32_com_ptr_t *)obj;
  return cp->ptr == NULL ? 1 : 0;
}

void *win32_com_clone(void *obj) {
  if (obj == NULL) return win32_com_wrap(0);
  win32_com_ptr_t *cp = (win32_com_ptr_t *)obj;
  void *raw = cp->ptr;
  if (raw == NULL) return win32_com_wrap(0);
  (void)com_invoke_addref(raw);
  return win32_com_wrap((uint64_t)(uintptr_t)raw);
}

uint32_t win32_com_release(void *obj) {
  if (obj == NULL) return 0;
  win32_com_ptr_t *cp = (win32_com_ptr_t *)obj;
  if (cp->ptr == NULL) {
    win32_drain_deferred_releases();
    return 0;
  }
  void *raw = cp->ptr;
  cp->ptr = NULL;
  atomic_dec_i64(&g_live_com_ptrs);
  uint32_t rc = com_invoke_release(raw);
  win32_drain_deferred_releases();
  return rc;
}

int32_t win32_com_query_interface_bytes(void *obj, moonbit_bytes_t iid16, moonbit_bytes_t out8) {
  if (obj == NULL || iid16 == NULL || out8 == NULL) {
    return (int32_t)0x80004003u; /* E_POINTER */
  }
  if (Moonbit_array_length(iid16) < 16 || Moonbit_array_length(out8) < 8) {
    return (int32_t)0x80070057u; /* E_INVALIDARG */
  }
  win32_com_ptr_t *cp = (win32_com_ptr_t *)obj;
  void *raw = cp->ptr;
  if (raw == NULL) {
    return (int32_t)0x80004003u; /* E_POINTER */
  }
  uint8_t iid_copy[16];
  memcpy(iid_copy, iid16, 16);
  void **vtbl = com_vtable(raw);
  com_qi_fn fn = (com_qi_fn)vtbl[0];
  void *out = NULL;
  int32_t tok = win32_gil_leaf_release();
  int32_t hr = fn(raw, (const void *)iid_copy, &out);
  win32_gil_restore(tok);
  uint64_t out_u64 = (uint64_t)(uintptr_t)out;
  memcpy(out8, &out_u64, sizeof(out_u64));
  return hr;
}

int32_t win32_com_query_interface(void *obj, const uint8_t *iid16, uint64_t *out_ptr) {
  if (obj == NULL || iid16 == NULL || out_ptr == NULL) {
    return (int32_t)0x80004003u;
  }
  if (Moonbit_array_length((moonbit_bytes_t)iid16) < 16 ||
      Moonbit_array_length(out_ptr) < 1) {
    return (int32_t)0x80070057u; /* E_INVALIDARG */
  }
  win32_com_ptr_t *cp = (win32_com_ptr_t *)obj;
  void *raw = cp->ptr;
  if (raw == NULL) {
    return (int32_t)0x80004003u;
  }
  uint8_t iid_copy[16];
  memcpy(iid_copy, iid16, 16);
  void **vtbl = com_vtable(raw);
  com_qi_fn fn = (com_qi_fn)vtbl[0];
  void *out = NULL;
  int32_t tok = win32_gil_leaf_release();
  int32_t hr = fn(raw, (const void *)iid_copy, &out);
  win32_gil_restore(tok);
  *out_ptr = (uint64_t)(uintptr_t)out;
  return hr;
}

int32_t win32_last_com_hr(void) {
  return g_win32_tls.last_com_hr;
}

uint64_t win32_com_query_interface_raw(void *obj, moonbit_bytes_t iid16) {
  if (obj == NULL || iid16 == NULL) {
    g_win32_tls.last_com_hr = (int32_t)0x80004003u;
    return 0;
  }
  if (Moonbit_array_length(iid16) < 16) {
    g_win32_tls.last_com_hr = (int32_t)0x80070057u; /* E_INVALIDARG */
    return 0;
  }
  win32_com_ptr_t *cp = (win32_com_ptr_t *)obj;
  void *raw = cp->ptr;
  if (raw == NULL) {
    g_win32_tls.last_com_hr = (int32_t)0x80004003u;
    return 0;
  }
  uint8_t iid_copy[16];
  memcpy(iid_copy, iid16, 16);
  void **vtbl = com_vtable(raw);
  com_qi_fn fn = (com_qi_fn)vtbl[0];
  void *out = NULL;
  int32_t tok = win32_gil_leaf_release();
  int32_t hr = fn(raw, (const void *)iid_copy, &out);
  win32_gil_restore(tok);
  if (hr < 0 || out == NULL) {
    g_win32_tls.last_com_hr = hr < 0 ? hr : (int32_t)0x80004003u;
    return 0;
  }
  g_win32_tls.last_com_hr = 0;
  return (uint64_t)(uintptr_t)out;
}

uint64_t win32_com_out_slot_alloc(void) {
  win32_gil_tls_t *t = &g_win32_tls;
  if (t->out_sp >= 0 && t->out_sp < 16) {
    uint64_t *slot = &t->out_slots[t->out_sp++];
    *slot = 0;
    return (uint64_t)(uintptr_t)slot;
  }
  uint64_t *heap_slot = (uint64_t *)calloc(1, sizeof(uint64_t));
  return (uint64_t)(uintptr_t)heap_slot;
}

void win32_com_out_slot_free(uint64_t addr) {
  if (addr == 0) return;
  win32_gil_tls_t *t = &g_win32_tls;
  uintptr_t p = (uintptr_t)addr;
  uintptr_t base = (uintptr_t)&t->out_slots[0];
  uintptr_t end = (uintptr_t)&t->out_slots[16];
  if (p >= base && p < end) {
    if (t->out_sp > 0 && p == (uintptr_t)&t->out_slots[t->out_sp - 1]) {
      t->out_sp -= 1;
    }
    return;
  }
  free((void *)p);
}

uint64_t win32_com_out_slot_read_u64(uint64_t addr) {
  if (addr == 0) return 0;
  uint64_t v = 0;
  memcpy(&v, (const void *)(uintptr_t)addr, sizeof(v));
  return v;
}

double win32_com_out_slot_read_f64(uint64_t addr) {
  if (addr == 0) return 0.0;
  double v = 0.0;
  memcpy(&v, (const void *)(uintptr_t)addr, sizeof(v));
  return v;
}

float win32_com_out_slot_read_f32(uint64_t addr) {
  if (addr == 0) return 0.0f;
  float v = 0.0f;
  memcpy(&v, (const void *)(uintptr_t)addr, sizeof(v));
  return v;
}

int64_t win32_live_com_ptrs(void) {
  win32_drain_deferred_releases();
  return atomic_load_i64(&g_live_com_ptrs);
}

int32_t win32_co_initialize_ex(uint32_t dw_co_init) {
#ifdef _WIN32
  int32_t tok = win32_gil_release();
  HRESULT hr = CoInitializeEx(NULL, (DWORD)dw_co_init);
  win32_gil_restore(tok);
  return (int32_t)hr;
#else
  (void)dw_co_init;
  return (int32_t)0x80004001u; /* E_NOTIMPL */
#endif
}

void win32_co_uninitialize(void) {
#ifdef _WIN32
  int32_t tok = win32_gil_release();
  CoUninitialize();
  win32_gil_restore(tok);
#endif
}

/* ============================================================================
 * Console of a GUI app
 * ============================================================================ */

#ifdef _WIN32
static int win32_std_handle_ok(DWORD which) {
  HANDLE h = GetStdHandle(which);
  return h != NULL && h != INVALID_HANDLE_VALUE;
}

static void win32_reopen_conout(DWORD which, FILE *stream) {
  FILE *f = NULL;
  freopen_s(&f, "CONOUT$", "w", stream);
  HANDLE h = CreateFileW(L"CONOUT$", GENERIC_READ | GENERIC_WRITE,
                         FILE_SHARE_READ | FILE_SHARE_WRITE, NULL,
                         OPEN_EXISTING, 0, NULL);
  if (h != INVALID_HANDLE_VALUE) SetStdHandle(which, h);
}
#endif

/* A console-subsystem build started from Explorer gets a console window of its
 * own: drop it. A GUI-subsystem build started from a terminal has no stdout:
 * attach to the terminal's console. Redirected streams are left alone, and a
 * second call changes nothing. */
void win32_prepare_gui_console(void) {
#ifdef _WIN32
  if (GetConsoleWindow() != NULL) {
    DWORD pids[2];
    if (GetConsoleProcessList(pids, 2) == 1) FreeConsole();
    return;
  }
  int out_ok = win32_std_handle_ok(STD_OUTPUT_HANDLE);
  int err_ok = win32_std_handle_ok(STD_ERROR_HANDLE);
  if (out_ok && err_ok) return;
  if (!AttachConsole(ATTACH_PARENT_PROCESS)) return;
  if (!out_ok) win32_reopen_conout(STD_OUTPUT_HANDLE, stdout);
  if (!err_ok) win32_reopen_conout(STD_ERROR_HANDLE, stderr);
#endif
}

static int32_t win32_co_create_instance_impl(
    const uint8_t *clsid16, uint32_t clsctx, const uint8_t *iid16, uint64_t *out_ptr) {
  if (out_ptr != NULL) {
    uint64_t zero = 0;
    memcpy(out_ptr, &zero, sizeof(zero));
  }
  if (clsid16 == NULL || iid16 == NULL || out_ptr == NULL) {
    return (int32_t)0x80004003u; /* E_POINTER */
  }
#ifdef _WIN32
  CLSID clsid;
  IID iid;
  memcpy(&clsid, clsid16, sizeof(CLSID));
  memcpy(&iid, iid16, sizeof(IID));
  void *out = NULL;
  int32_t tok = win32_gil_release();
  HRESULT hr = CoCreateInstance(&clsid, NULL, (DWORD)clsctx, &iid, &out);
  win32_gil_restore(tok);
  uint64_t out_u64 = (uint64_t)(uintptr_t)out;
  memcpy(out_ptr, &out_u64, sizeof(out_u64));
  return (int32_t)hr;
#else
  (void)clsctx;
  return (int32_t)0x80004001u; /* E_NOTIMPL */
#endif
}

int32_t win32_co_create_instance(
    const uint8_t *clsid16, uint32_t clsctx, const uint8_t *iid16, uint64_t *out_ptr) {
  if (clsid16 == NULL || iid16 == NULL || out_ptr == NULL) {
    return (int32_t)0x80004003u; /* E_POINTER */
  }
  if (Moonbit_array_length((moonbit_bytes_t)clsid16) < 16 ||
      Moonbit_array_length((moonbit_bytes_t)iid16) < 16 ||
      Moonbit_array_length(out_ptr) < 1) {
    return (int32_t)0x80070057u; /* E_INVALIDARG */
  }
  return win32_co_create_instance_impl(clsid16, clsctx, iid16, out_ptr);
}

uint64_t win32_co_create_instance_raw(
    moonbit_bytes_t clsid16, uint32_t clsctx, moonbit_bytes_t iid16) {
  if (clsid16 == NULL || iid16 == NULL) {
    g_win32_tls.last_com_hr = (int32_t)0x80004003u;
    return 0;
  }
  if (Moonbit_array_length(clsid16) < 16 || Moonbit_array_length(iid16) < 16) {
    g_win32_tls.last_com_hr = (int32_t)0x80070057u;
    return 0;
  }
  uint64_t out = 0;
  int32_t hr = win32_co_create_instance_impl(
      (const uint8_t *)clsid16, clsctx, (const uint8_t *)iid16, &out);
  if (hr < 0 || out == 0) {
    g_win32_tls.last_com_hr = hr < 0 ? hr : (int32_t)0x80004003u;
    return 0;
  }
  g_win32_tls.last_com_hr = 0;
  return out;
}

uint64_t win32_com_call_out_ptr_0(void *obj, int32_t slot) {
  if (obj == NULL || slot < 0) {
    g_win32_tls.last_com_hr = (int32_t)0x80004003u;
    return 0;
  }
  win32_com_ptr_t *cp = (win32_com_ptr_t *)obj;
  void *raw = cp->ptr;
  if (raw == NULL) {
    g_win32_tls.last_com_hr = (int32_t)0x80004003u;
    return 0;
  }
  void **vtbl = com_vtable(raw);
  com_fn1 fn = (com_fn1)vtbl[slot];
  void *out = NULL;
  int32_t tok = win32_gil_leaf_release();
  int32_t hr = fn(raw, (uint64_t)(uintptr_t)&out);
  win32_gil_restore(tok);
  if (hr < 0 || out == NULL) {
    g_win32_tls.last_com_hr = hr < 0 ? hr : (int32_t)0x80004003u;
    return 0;
  }
  g_win32_tls.last_com_hr = 0;
  return (uint64_t)(uintptr_t)out;
}

uint64_t win32_com_call_out_ptr_1(void *obj, int32_t slot, uint64_t a0) {
  if (obj == NULL || slot < 0) {
    g_win32_tls.last_com_hr = (int32_t)0x80004003u;
    return 0;
  }
  win32_com_ptr_t *cp = (win32_com_ptr_t *)obj;
  void *raw = cp->ptr;
  if (raw == NULL) {
    g_win32_tls.last_com_hr = (int32_t)0x80004003u;
    return 0;
  }
  void **vtbl = com_vtable(raw);
  com_fn2 fn = (com_fn2)vtbl[slot];
  void *out = NULL;
  int32_t tok = win32_gil_leaf_release();
  int32_t hr = fn(raw, a0, (uint64_t)(uintptr_t)&out);
  win32_gil_restore(tok);
  if (hr < 0 || out == NULL) {
    g_win32_tls.last_com_hr = hr < 0 ? hr : (int32_t)0x80004003u;
    return 0;
  }
  g_win32_tls.last_com_hr = 0;
  return (uint64_t)(uintptr_t)out;
}

uint64_t win32_com_call_out_ptr_2(void *obj, int32_t slot, uint64_t a0, uint64_t a1) {
  if (obj == NULL || slot < 0) {
    g_win32_tls.last_com_hr = (int32_t)0x80004003u;
    return 0;
  }
  win32_com_ptr_t *cp = (win32_com_ptr_t *)obj;
  void *raw = cp->ptr;
  if (raw == NULL) {
    g_win32_tls.last_com_hr = (int32_t)0x80004003u;
    return 0;
  }
  void **vtbl = com_vtable(raw);
  com_fn3 fn = (com_fn3)vtbl[slot];
  void *out = NULL;
  int32_t tok = win32_gil_leaf_release();
  int32_t hr = fn(raw, a0, a1, (uint64_t)(uintptr_t)&out);
  win32_gil_restore(tok);
  if (hr < 0 || out == NULL) {
    g_win32_tls.last_com_hr = hr < 0 ? hr : (int32_t)0x80004003u;
    return 0;
  }
  g_win32_tls.last_com_hr = 0;
  return (uint64_t)(uintptr_t)out;
}

#define COM_TRAMPOLINE_PREAMBLE(obj, slot)                                     \
  if ((obj) == NULL || (slot) < 0) return (int32_t)0x80004003u;                \
  win32_com_ptr_t *cp_ = (win32_com_ptr_t *)(obj);                             \
  void *raw_ = cp_->ptr;                                                       \
  if (raw_ == NULL) return (int32_t)0x80004003u;                               \
  void **vtbl_ = com_vtable(raw_);

int32_t win32_com_call_0(void *obj, int32_t slot) {
  COM_TRAMPOLINE_PREAMBLE(obj, slot);
  com_fn0 fn = (com_fn0)vtbl_[slot];
  int32_t tok = win32_gil_release();
  int32_t hr = fn(raw_);
  win32_gil_restore(tok);
  return hr;
}

int32_t win32_com_call_1(void *obj, int32_t slot, uint64_t a0) {
  COM_TRAMPOLINE_PREAMBLE(obj, slot);
  com_fn1 fn = (com_fn1)vtbl_[slot];
  int32_t tok = win32_gil_release();
  int32_t hr = fn(raw_, a0);
  win32_gil_restore(tok);
  return hr;
}

int32_t win32_com_call_2(void *obj, int32_t slot, uint64_t a0, uint64_t a1) {
  COM_TRAMPOLINE_PREAMBLE(obj, slot);
  com_fn2 fn = (com_fn2)vtbl_[slot];
  int32_t tok = win32_gil_release();
  int32_t hr = fn(raw_, a0, a1);
  win32_gil_restore(tok);
  return hr;
}

int32_t win32_com_call_3(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2) {
  COM_TRAMPOLINE_PREAMBLE(obj, slot);
  com_fn3 fn = (com_fn3)vtbl_[slot];
  int32_t tok = win32_gil_release();
  int32_t hr = fn(raw_, a0, a1, a2);
  win32_gil_restore(tok);
  return hr;
}

int32_t win32_com_call_4(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3) {
  COM_TRAMPOLINE_PREAMBLE(obj, slot);
  com_fn4 fn = (com_fn4)vtbl_[slot];
  int32_t tok = win32_gil_release();
  int32_t hr = fn(raw_, a0, a1, a2, a3);
  win32_gil_restore(tok);
  return hr;
}

int32_t win32_com_call_5(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4) {
  COM_TRAMPOLINE_PREAMBLE(obj, slot);
  com_fn5 fn = (com_fn5)vtbl_[slot];
  int32_t tok = win32_gil_release();
  int32_t hr = fn(raw_, a0, a1, a2, a3, a4);
  win32_gil_restore(tok);
  return hr;
}

int32_t win32_com_call_6(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5) {
  COM_TRAMPOLINE_PREAMBLE(obj, slot);
  com_fn6 fn = (com_fn6)vtbl_[slot];
  int32_t tok = win32_gil_release();
  int32_t hr = fn(raw_, a0, a1, a2, a3, a4, a5);
  win32_gil_restore(tok);
  return hr;
}

/* Integer COM trampolines with 7..12 args. MSVC x64 passes args 4+ (after
 * this, a0, a1, a2) in 8-byte stack slots; a 32-bit argument is read from the
 * slot's low bytes, so raw uint64_t bits are ABI-correct for every integer /
 * pointer argument. */

int32_t win32_com_call_7(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, uint64_t a6) {
  COM_TRAMPOLINE_PREAMBLE(obj, slot);
  typedef int32_t(WIN32_COM_CALL * fn_t)(void *, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t);
  fn_t fn = (fn_t)vtbl_[slot];
  int32_t tok = win32_gil_release();
  int32_t hr = fn(raw_, a0, a1, a2, a3, a4, a5, a6);
  win32_gil_restore(tok);
  return hr;
}

int32_t win32_com_call_8(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, uint64_t a6, uint64_t a7) {
  COM_TRAMPOLINE_PREAMBLE(obj, slot);
  typedef int32_t(WIN32_COM_CALL * fn_t)(void *, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t);
  fn_t fn = (fn_t)vtbl_[slot];
  int32_t tok = win32_gil_release();
  int32_t hr = fn(raw_, a0, a1, a2, a3, a4, a5, a6, a7);
  win32_gil_restore(tok);
  return hr;
}

int32_t win32_com_call_9(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, uint64_t a6, uint64_t a7, uint64_t a8) {
  COM_TRAMPOLINE_PREAMBLE(obj, slot);
  typedef int32_t(WIN32_COM_CALL * fn_t)(void *, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t);
  fn_t fn = (fn_t)vtbl_[slot];
  int32_t tok = win32_gil_release();
  int32_t hr = fn(raw_, a0, a1, a2, a3, a4, a5, a6, a7, a8);
  win32_gil_restore(tok);
  return hr;
}

int32_t win32_com_call_10(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, uint64_t a6, uint64_t a7, uint64_t a8, uint64_t a9) {
  COM_TRAMPOLINE_PREAMBLE(obj, slot);
  typedef int32_t(WIN32_COM_CALL * fn_t)(void *, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t);
  fn_t fn = (fn_t)vtbl_[slot];
  int32_t tok = win32_gil_release();
  int32_t hr = fn(raw_, a0, a1, a2, a3, a4, a5, a6, a7, a8, a9);
  win32_gil_restore(tok);
  return hr;
}

int32_t win32_com_call_11(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, uint64_t a6, uint64_t a7, uint64_t a8, uint64_t a9, uint64_t a10) {
  COM_TRAMPOLINE_PREAMBLE(obj, slot);
  typedef int32_t(WIN32_COM_CALL * fn_t)(void *, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t);
  fn_t fn = (fn_t)vtbl_[slot];
  int32_t tok = win32_gil_release();
  int32_t hr = fn(raw_, a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10);
  win32_gil_restore(tok);
  return hr;
}

int32_t win32_com_call_12(void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, uint64_t a6, uint64_t a7, uint64_t a8, uint64_t a9, uint64_t a10, uint64_t a11) {
  COM_TRAMPOLINE_PREAMBLE(obj, slot);
  typedef int32_t(WIN32_COM_CALL * fn_t)(void *, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t, uint64_t);
  fn_t fn = (fn_t)vtbl_[slot];
  int32_t tok = win32_gil_release();
  int32_t hr = fn(raw_, a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11);
  win32_gil_restore(tok);
  return hr;
}

/* ----------------------------------------------------------------------------
 * Float-capable COM trampolines (r4/r8 params and returns).
 *
 * a0..a5 carry raw argument bits (float: IEEE bits in the low 32 bits; double:
 * all 64 bits). Bit i of fp_mask marks a_i as floating point. Unused trailing
 * args are 0 and ignored by the callee (caller-cleaned stack on every ABI).
 *
 * MSVC x64: each of the first four argument *positions* (this, a0, a1, a2) is
 *   either an integer register or XMMn, decided by the callee's prototype; a3..a5
 *   go to 8-byte stack slots where float bits are read from the slot's low
 *   bytes. So only a0..a2 need a typed prototype: 8 combinations of
 *   uint64_t/double. A float travels as a double whose low 32 bits are the
 *   float's bits (the callee reads the low lane of XMMn).
 * SysV x86-64 / AAPCS64 (host mock tests): integer and FP args are assigned to
 *   separate register files in order, so pack ints and FP values separately.
 * ------------------------------------------------------------------------- */
typedef uint64_t win32_u64_t;
static double win32_bits_to_double(uint64_t v) {
  double d;
  memcpy(&d, &v, sizeof(d));
  return d;
}

#if defined(_WIN32) && (defined(_M_X64) || defined(__x86_64__))
#define WIN32_COMF_DISPATCH(RT, fnp, self, A, D, mask, out)                         \
  do {                                                                           \
    typedef win32_u64_t U_;                                                      \
    typedef double D_;                                                           \
    switch ((mask) & 7) {                                                        \
    case 0: out = ((RT(WIN32_COM_CALL *)(void *, U_, U_, U_, U_, U_, U_))(fnp))(  \
                self, A[0], A[1], A[2], A[3], A[4], A[5]); break;                \
    case 1: out = ((RT(WIN32_COM_CALL *)(void *, D_, U_, U_, U_, U_, U_))(fnp))(  \
                self, D[0], A[1], A[2], A[3], A[4], A[5]); break;                \
    case 2: out = ((RT(WIN32_COM_CALL *)(void *, U_, D_, U_, U_, U_, U_))(fnp))(  \
                self, A[0], D[1], A[2], A[3], A[4], A[5]); break;                \
    case 3: out = ((RT(WIN32_COM_CALL *)(void *, D_, D_, U_, U_, U_, U_))(fnp))(  \
                self, D[0], D[1], A[2], A[3], A[4], A[5]); break;                \
    case 4: out = ((RT(WIN32_COM_CALL *)(void *, U_, U_, D_, U_, U_, U_))(fnp))(  \
                self, A[0], A[1], D[2], A[3], A[4], A[5]); break;                \
    case 5: out = ((RT(WIN32_COM_CALL *)(void *, D_, U_, D_, U_, U_, U_))(fnp))(  \
                self, D[0], A[1], D[2], A[3], A[4], A[5]); break;                \
    case 6: out = ((RT(WIN32_COM_CALL *)(void *, U_, D_, D_, U_, U_, U_))(fnp))(  \
                self, A[0], D[1], D[2], A[3], A[4], A[5]); break;                \
    default: out = ((RT(WIN32_COM_CALL *)(void *, D_, D_, D_, U_, U_, U_))(fnp))( \
                self, D[0], D[1], D[2], A[3], A[4], A[5]); break;                \
    }                                                                            \
  } while (0)
#else
#define WIN32_COMF_DISPATCH(RT, fnp, self, A, D, mask, out)                         \
  do {                                                                           \
    win32_u64_t ia_[6] = {0, 0, 0, 0, 0, 0};                                     \
    double da_[6] = {0, 0, 0, 0, 0, 0};                                          \
    int ni_ = 0, nd_ = 0, k_;                                                    \
    for (k_ = 0; k_ < 6; k_++) {                                                 \
      if (((mask) >> k_) & 1) da_[nd_++] = D[k_]; else ia_[ni_++] = A[k_];       \
    }                                                                            \
    out = ((RT(*)(void *, win32_u64_t, win32_u64_t, win32_u64_t, win32_u64_t,    \
                  win32_u64_t, win32_u64_t, double, double, double, double,     \
                  double, double))(fnp))(self, ia_[0], ia_[1], ia_[2], ia_[3],    \
                                         ia_[4], ia_[5], da_[0], da_[1], da_[2], \
                                         da_[3], da_[4], da_[5]);                \
  } while (0)
#endif

#define WIN32_COMF_BODY(RT, err)                                                 \
  if (obj == NULL || slot < 0) return (err);                                     \
  win32_com_ptr_t *cp_ = (win32_com_ptr_t *)obj;                                 \
  void *raw_ = cp_->ptr;                                                         \
  if (raw_ == NULL) return (err);                                                \
  void **vtbl_ = com_vtable(raw_);                                               \
  void *fn_ = vtbl_[slot];                                                       \
  uint64_t a_[6] = {a0, a1, a2, a3, a4, a5};                                     \
  double d_[6];                                                                  \
  int k_;                                                                        \
  for (k_ = 0; k_ < 6; k_++) d_[k_] = win32_bits_to_double(a_[k_]);              \
  RT r_;                                                                         \
  int32_t tok_ = win32_gil_release();                                            \
  WIN32_COMF_DISPATCH(RT, fn_, raw_, a_, d_, fp_mask, r_);                       \
  win32_gil_restore(tok_);                                                       \
  return r_;

int64_t win32_com_callf_i64(void *obj, int32_t slot, uint64_t a0, uint64_t a1,
                            uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5,
                            int32_t fp_mask) {
  WIN32_COMF_BODY(int64_t, (int64_t)(int32_t)0x80004003u)
}

float win32_com_callf_f32(void *obj, int32_t slot, uint64_t a0, uint64_t a1,
                          uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5,
                          int32_t fp_mask) {
  WIN32_COMF_BODY(float, 0.0f)
}

double win32_com_callf_f64(void *obj, int32_t slot, uint64_t a0, uint64_t a1,
                           uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5,
                           int32_t fp_mask) {
  WIN32_COMF_BODY(double, 0.0)
}

/* ----------------------------------------------------------------------------
 * Float-capable COM trampolines with up to 12 args (callf12_*): same contract
 * as callf_* (raw argument bits, fp_mask bit i marks a_i as FP; unused
 * trailing args are 0). On MSVC x64 only positions a0..a2 can be XMM
 * registers; a3..a11 are 8-byte stack slots. SysV / AAPCS64 hosts pack up to
 * 12 integer and 8 FP args into their separate register files (host mock
 * tests only; more than 8 FP args are not supported there).
 * ------------------------------------------------------------------------- */
#if defined(_WIN32) && (defined(_M_X64) || defined(__x86_64__))
#define WIN32_COMF12_DISPATCH(RT, fnp, self, A, D, mask, out) \
  do { \
    typedef win32_u64_t U_; \
    typedef double D_; \
    switch ((mask) & 7) { \
    case 0: out = ((RT(WIN32_COM_CALL *)(void *, U_, U_, U_, U_, U_, U_, U_, U_, U_, U_, U_, U_))(fnp))( \
                self, A[0], A[1], A[2], A[3], A[4], A[5], A[6], A[7], A[8], A[9], A[10], A[11]); break; \
    case 1: out = ((RT(WIN32_COM_CALL *)(void *, D_, U_, U_, U_, U_, U_, U_, U_, U_, U_, U_, U_))(fnp))( \
                self, D[0], A[1], A[2], A[3], A[4], A[5], A[6], A[7], A[8], A[9], A[10], A[11]); break; \
    case 2: out = ((RT(WIN32_COM_CALL *)(void *, U_, D_, U_, U_, U_, U_, U_, U_, U_, U_, U_, U_))(fnp))( \
                self, A[0], D[1], A[2], A[3], A[4], A[5], A[6], A[7], A[8], A[9], A[10], A[11]); break; \
    case 3: out = ((RT(WIN32_COM_CALL *)(void *, D_, D_, U_, U_, U_, U_, U_, U_, U_, U_, U_, U_))(fnp))( \
                self, D[0], D[1], A[2], A[3], A[4], A[5], A[6], A[7], A[8], A[9], A[10], A[11]); break; \
    case 4: out = ((RT(WIN32_COM_CALL *)(void *, U_, U_, D_, U_, U_, U_, U_, U_, U_, U_, U_, U_))(fnp))( \
                self, A[0], A[1], D[2], A[3], A[4], A[5], A[6], A[7], A[8], A[9], A[10], A[11]); break; \
    case 5: out = ((RT(WIN32_COM_CALL *)(void *, D_, U_, D_, U_, U_, U_, U_, U_, U_, U_, U_, U_))(fnp))( \
                self, D[0], A[1], D[2], A[3], A[4], A[5], A[6], A[7], A[8], A[9], A[10], A[11]); break; \
    case 6: out = ((RT(WIN32_COM_CALL *)(void *, U_, D_, D_, U_, U_, U_, U_, U_, U_, U_, U_, U_))(fnp))( \
                self, A[0], D[1], D[2], A[3], A[4], A[5], A[6], A[7], A[8], A[9], A[10], A[11]); break; \
    default: out = ((RT(WIN32_COM_CALL *)(void *, D_, D_, D_, U_, U_, U_, U_, U_, U_, U_, U_, U_))(fnp))( \
                self, D[0], D[1], D[2], A[3], A[4], A[5], A[6], A[7], A[8], A[9], A[10], A[11]); break; \
    } \
  } while (0)
#else
#define WIN32_COMF12_DISPATCH(RT, fnp, self, A, D, mask, out) \
  do { \
    win32_u64_t ia_[12] = {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0}; \
    double da_[8] = {0, 0, 0, 0, 0, 0, 0, 0}; \
    int ni_ = 0, nd_ = 0, k_; \
    for (k_ = 0; k_ < 12; k_++) { \
      if (((mask) >> k_) & 1) { if (nd_ < 8) da_[nd_++] = D[k_]; } \
      else ia_[ni_++] = A[k_]; \
    } \
    out = ((RT(*)(void *, win32_u64_t, win32_u64_t, win32_u64_t, win32_u64_t, \
                  win32_u64_t, win32_u64_t, win32_u64_t, win32_u64_t, \
                  win32_u64_t, win32_u64_t, win32_u64_t, win32_u64_t, double, \
                  double, double, double, double, double, double, double))(fnp))( \
        self, ia_[0], ia_[1], ia_[2], ia_[3], ia_[4], ia_[5], ia_[6], ia_[7], \
        ia_[8], ia_[9], ia_[10], ia_[11], da_[0], da_[1], da_[2], da_[3], \
        da_[4], da_[5], da_[6], da_[7]); \
  } while (0)
#endif

#define WIN32_COMF12_BODY(RT, err) \
  if (obj == NULL || slot < 0) return (err); \
  win32_com_ptr_t *cp_ = (win32_com_ptr_t *)obj; \
  void *raw_ = cp_->ptr; \
  if (raw_ == NULL) return (err); \
  void **vtbl_ = com_vtable(raw_); \
  void *fn_ = vtbl_[slot]; \
  uint64_t a_[12] = {a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11}; \
  double d_[12]; \
  int k_; \
  for (k_ = 0; k_ < 12; k_++) d_[k_] = win32_bits_to_double(a_[k_]); \
  RT r_; \
  int32_t tok_ = win32_gil_release(); \
  WIN32_COMF12_DISPATCH(RT, fn_, raw_, a_, d_, fp_mask, r_); \
  win32_gil_restore(tok_); \
  return r_;

#define WIN32_COMF12_PARAMS \
  void *obj, int32_t slot, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, \
      uint64_t a4, uint64_t a5, uint64_t a6, uint64_t a7, uint64_t a8, \
      uint64_t a9, uint64_t a10, uint64_t a11, int32_t fp_mask

int64_t win32_com_callf12_i64(WIN32_COMF12_PARAMS) {
  WIN32_COMF12_BODY(int64_t, (int64_t)(int32_t)0x80004003u)
}

float win32_com_callf12_f32(WIN32_COMF12_PARAMS) {
  WIN32_COMF12_BODY(float, 0.0f)
}

double win32_com_callf12_f64(WIN32_COMF12_PARAMS) {
  WIN32_COMF12_BODY(double, 0.0)
}

/* ============================================================================
 * Mock COM object for cross-platform unit tests (IUnknown + 2 test methods)
 * ============================================================================ */

/* IID_IUnknown = {00000000-0000-0000-C000-000000000046} */
static const uint8_t k_iid_iunknown[16] = {
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0xC0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x46,
};

typedef struct {
  void **vtbl;
  int32_t refcount;
  int32_t tag;
} mock_com_t;

static int32_t WIN32_COM_CALL mock_qi(void *self, const void *iid, void **out) {
  mock_com_t *m = (mock_com_t *)self;
  if (out == NULL) return (int32_t)0x80004003u; /* E_POINTER */
  if (iid != NULL && memcmp(iid, k_iid_iunknown, 16) == 0) {
    m->refcount += 1;
    *out = self;
    return 0; /* S_OK */
  }
  *out = NULL;
  return (int32_t)0x80004002u; /* E_NOINTERFACE */
}

static uint32_t WIN32_COM_CALL mock_addref(void *self) {
  mock_com_t *m = (mock_com_t *)self;
  m->refcount += 1;
  return (uint32_t)m->refcount;
}

static uint32_t WIN32_COM_CALL mock_release(void *self) {
  mock_com_t *m = (mock_com_t *)self;
  m->refcount -= 1;
  uint32_t rc = (uint32_t)m->refcount;
  if (m->refcount <= 0) {
    atomic_dec_i64(&g_mock_com_live);
    free(m);
  }
  return rc;
}

/* Slot 3: writes (tag + a0 + a1) into *(uint64_t*)out_addr, returns S_OK */
static int32_t WIN32_COM_CALL mock_add(void *self, uint64_t a0, uint64_t a1, uint64_t out_addr) {
  mock_com_t *m = (mock_com_t *)self;
  if (out_addr == 0) return (int32_t)0x80004003u;
  uint64_t sum = (uint64_t)(uint32_t)m->tag + a0 + a1;
  memcpy((void *)(uintptr_t)out_addr, &sum, sizeof(sum));
  return 0;
}

/* Slot 4: returns E_FAIL (0x80004005) */
static int32_t WIN32_COM_CALL mock_fail(void *self) {
  (void)self;
  return (int32_t)0x80004005u;
}

/* Slot 5: mixed int/float args (exercises win32_com_callf_*): writes
 * a*1000 + b + c*10 + d*100 + e + f to *(double*)out and returns (int64)e. */
static int64_t WIN32_COM_CALL mock_mix(void *self, float a, uint64_t b, double c,
                                       float d, uint64_t out_addr, float f) {
  (void)self;
  double v = (double)a * 1000.0 + (double)b + c * 10.0 + (double)d * 100.0 + (double)f;
  if (out_addr != 0) memcpy((void *)(uintptr_t)out_addr, &v, sizeof(v));
  return (int64_t)b * 2;
}

/* Slot 6: float return: x * (float)y + tag. */
static float WIN32_COM_CALL mock_scale(void *self, float x, double y) {
  mock_com_t *m = (mock_com_t *)self;
  return x * (float)y + (float)m->tag;
}

/* Slot 7: double return from integer + double stack args. */
static double WIN32_COM_CALL mock_sum_d(void *self, uint64_t a, uint64_t b,
                                        uint64_t c, double d, uint64_t e,
                                        double f) {
  (void)self;
  return (double)(a + b + c + e) + d + f;
}

/* Slot 8: 9 mixed args (exercises callf12_* stack slots, incl. FP on the
 * stack): writes a + b*10 + c + d*100 + e + f + g*1000 + h + tag to
 * *(double*)out and returns (int64)(c + e). */
static int64_t WIN32_COM_CALL mock_wide(void *self, uint64_t a, double b,
                                        uint64_t c, float d, uint64_t e,
                                        uint64_t f, double g, uint64_t h,
                                        uint64_t out_addr) {
  mock_com_t *m = (mock_com_t *)self;
  double v = (double)a + b * 10.0 + (double)c + (double)d * 100.0 + (double)e +
             (double)f + g * 1000.0 + (double)h + (double)m->tag;
  if (out_addr != 0) memcpy((void *)(uintptr_t)out_addr, &v, sizeof(v));
  return (int64_t)(c + e);
}

/* Slot 9: 12 integer args (exercises call_12): returns a weighted sum so that
 * a misplaced argument changes the result. */
static int32_t WIN32_COM_CALL mock_sum12(void *self, uint64_t a0, uint64_t a1,
                                         uint64_t a2, uint64_t a3, uint64_t a4,
                                         uint64_t a5, uint64_t a6, uint64_t a7,
                                         uint64_t a8, uint64_t a9, uint64_t a10,
                                         uint32_t a11) {
  (void)self;
  return (int32_t)(a0 + 2 * a1 + 3 * a2 + 4 * a3 + 5 * a4 + 6 * a5 + 7 * a6 +
                   8 * a7 + 9 * a8 + 10 * a9 + 11 * a10 + 12 * (uint64_t)a11);
}

/* Slot 10: hidden struct return pointer (COM by-value struct return ABI):
 * writes {float w = tag, float h = tag * 2} into *ret and returns ret. */
typedef struct { float w; float h; } mock_size_f;
static mock_size_f *WIN32_COM_CALL mock_get_size(void *self, mock_size_f *ret) {
  mock_com_t *m = (mock_com_t *)self;
  ret->w = (float)m->tag;
  ret->h = (float)m->tag * 2.0f;
  return ret;
}

/* Slot 11: 8-byte struct by value (integer register) + 16-byte struct by
 * pointer to a caller copy: returns size.w*1000 + rect.l + rect.t + rect.r +
 * rect.b (rect = 4 x int32). The callee scribbles over its copy. */
typedef struct { int32_t l, t, r, b; } mock_rect;
static int32_t WIN32_COM_CALL mock_struct_args(void *self, uint64_t size_bits,
                                               mock_rect *rect) {
  mock_size_f s;
  int32_t sum;
  (void)self;
  memcpy(&s, &size_bits, sizeof(s));
  sum = (int32_t)(s.w * 1000.0f) + rect->l + rect->t + rect->r + rect->b;
  rect->l = -1;
  return sum;
}

typedef struct { float x; float y; } mock_hfa2_t;
static double WIN32_COM_CALL mock_hfa(void *self, mock_hfa2_t pt) {
  (void)self;
  return (double)pt.x * 100.0 + (double)pt.y;
}

static void *g_mock_vtbl[13] = {
    (void *)mock_qi,
    (void *)mock_addref,
    (void *)mock_release,
    (void *)mock_add,
    (void *)mock_fail,
    (void *)mock_mix,
    (void *)mock_scale,
    (void *)mock_sum_d,
    (void *)mock_wide,
    (void *)mock_sum12,
    (void *)mock_get_size,
    (void *)mock_struct_args,
    (void *)mock_hfa,
};

uint64_t win32_test_create_dummy_handle(void) {
#ifdef _WIN32
  HANDLE h = CreateEventW(NULL, TRUE, FALSE, NULL);
  return (uint64_t)(uintptr_t)h;
#else
  return 0x1234ULL;
#endif
}

/* A real handle of family `kind` (`HandleKind` index) for close-dispatch tests.
 * On Windows: a WinHTTP session (WinHttpOpen) or an in-memory certificate
 * store (CertOpenStore(CERT_STORE_PROV_MEMORY)); both closers dereference the
 * handle, so tests must never hand them a made-up value. Elsewhere: a fixed
 * sentinel per family (closing is a no-op there). */
uint64_t win32_test_create_kind_handle(int32_t kind) {
#ifdef _WIN32
  typedef void *(WINAPI *winhttp_open_fn)(const wchar_t *, DWORD, const wchar_t *,
                                          const wchar_t *, DWORD);
  typedef void *(WINAPI *cert_open_store_fn)(LPCSTR, DWORD, ULONG_PTR, DWORD,
                                             const void *);
  HMODULE mod = NULL;
  switch (kind) {
  case WIN32_HANDLE_WINHTTP: {
    mod = LoadLibraryExW(L"winhttp.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
    winhttp_open_fn open =
        mod ? (winhttp_open_fn)(void *)GetProcAddress(mod, "WinHttpOpen") : NULL;
    /* WINHTTP_ACCESS_TYPE_NO_PROXY = 1 */
    return open ? (uint64_t)(uintptr_t)open(L"mbt-win32-test", 1, NULL, NULL, 0) : 0;
  }
  case WIN32_HANDLE_CERT_STORE: {
    mod = LoadLibraryExW(L"crypt32.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
    cert_open_store_fn open =
        mod ? (cert_open_store_fn)(void *)GetProcAddress(mod, "CertOpenStore") : NULL;
    /* CERT_STORE_PROV_MEMORY = 2 */
    return open ? (uint64_t)(uintptr_t)open((LPCSTR)(uintptr_t)2, 0, 0, 0, NULL) : 0;
  }
  default:
    return win32_test_create_dummy_handle();
  }
#else
  switch (kind) {
  case 1: return 0x2222ULL;
  case 2: return 0x3333ULL;
  default: return 0x1234ULL;
  }
#endif
}

uint64_t win32_test_mock_com_new(int32_t tag) {
  mock_com_t *m = (mock_com_t *)malloc(sizeof(mock_com_t));
  if (m == NULL) return 0;
  m->vtbl = g_mock_vtbl;
  m->refcount = 1;
  m->tag = tag;
  atomic_inc_i64(&g_mock_com_live);
  return (uint64_t)(uintptr_t)m;
}

int32_t win32_test_mock_com_refcount(uint64_t raw_ptr) {
  if (raw_ptr == 0) return 0;
  mock_com_t *m = (mock_com_t *)(uintptr_t)raw_ptr;
  return m->refcount;
}

int64_t win32_test_mock_com_live(void) {
  win32_drain_deferred_releases();
  return atomic_load_i64(&g_mock_com_live);
}

/* ============================================================================
 * Thread-safe lazy user32.dll & comctl32.dll lookup (InitOnceExecuteOnce)
 * ============================================================================ */

#ifdef _WIN32
typedef LRESULT(CALLBACK *win32_def_wndproc_w_fn)(HWND, UINT, WPARAM, LPARAM);
typedef LRESULT(CALLBACK *win32_def_subclass_proc_fn)(HWND, UINT, WPARAM, LPARAM);
typedef BOOL(WINAPI *win32_get_message_w_fn)(LPMSG, HWND, UINT, UINT);
typedef UINT_PTR(WINAPI *win32_set_timer_fn)(HWND, UINT_PTR, UINT, TIMERPROC);
typedef BOOL(WINAPI *win32_kill_timer_fn)(HWND, UINT_PTR);
typedef BOOL(WINAPI *win32_system_parameters_info_w_fn)(UINT, UINT, PVOID, UINT);
typedef ATOM(WINAPI *win32_register_class_ex_w_fn)(const WNDCLASSEXW *);
typedef HWND(WINAPI *win32_create_window_ex_w_fn)(
    DWORD, LPCWSTR, LPCWSTR, DWORD, int, int, int, int, HWND, HMENU, HINSTANCE, LPVOID);
typedef BOOL(WINAPI *win32_post_message_w_fn)(HWND, UINT, WPARAM, LPARAM);

static INIT_ONCE g_user32_once = INIT_ONCE_STATIC_INIT;
static win32_def_wndproc_w_fn g_def_wndproc_w = NULL;
static win32_get_message_w_fn g_get_message_w = NULL;
static win32_set_timer_fn g_set_timer = NULL;
static win32_kill_timer_fn g_kill_timer = NULL;
static win32_system_parameters_info_w_fn g_system_parameters_info_w = NULL;
static win32_register_class_ex_w_fn g_register_class_ex_w = NULL;
static win32_create_window_ex_w_fn g_create_window_ex_w = NULL;
static void *volatile g_waker_post_message_w = NULL;

static BOOL CALLBACK user32_api_init_cb(PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  HMODULE h_user32 = GetModuleHandleW(L"user32.dll");
  if (h_user32 == NULL) {
    h_user32 = LoadLibraryExW(L"user32.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  }
  if (h_user32 != NULL) {
    g_def_wndproc_w = (win32_def_wndproc_w_fn)(void *)GetProcAddress(h_user32, "DefWindowProcW");
    g_get_message_w = (win32_get_message_w_fn)(void *)GetProcAddress(h_user32, "GetMessageW");
    g_set_timer = (win32_set_timer_fn)(void *)GetProcAddress(h_user32, "SetTimer");
    g_kill_timer = (win32_kill_timer_fn)(void *)GetProcAddress(h_user32, "KillTimer");
    g_system_parameters_info_w =
        (win32_system_parameters_info_w_fn)(void *)GetProcAddress(h_user32, "SystemParametersInfoW");
    g_register_class_ex_w =
        (win32_register_class_ex_w_fn)(void *)GetProcAddress(h_user32, "RegisterClassExW");
    g_create_window_ex_w =
        (win32_create_window_ex_w_fn)(void *)GetProcAddress(h_user32, "CreateWindowExW");
    (void)atomic_exchange_ptr(
        &g_waker_post_message_w,
        (void *)GetProcAddress(h_user32, "PostMessageW"));
  }
  return TRUE;
}

static void user32_ensure_api(void) {
  InitOnceExecuteOnce(&g_user32_once, user32_api_init_cb, NULL, NULL);
}

static INIT_ONCE g_comctl32_once = INIT_ONCE_STATIC_INIT;
static win32_def_subclass_proc_fn g_def_subclass_proc = NULL;

static BOOL CALLBACK comctl32_api_init_cb(PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  HMODULE h_comctl = GetModuleHandleW(L"comctl32.dll");
  if (h_comctl == NULL) {
    h_comctl = LoadLibraryExW(L"comctl32.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  }
  if (h_comctl != NULL) {
    g_def_subclass_proc =
        (win32_def_subclass_proc_fn)(void *)GetProcAddress(h_comctl, "DefSubclassProc");
  }
  return TRUE;
}

static void comctl32_ensure_api(void) {
  InitOnceExecuteOnce(&g_comctl32_once, comctl32_api_init_cb, NULL, NULL);
}
#endif

/* ============================================================================
 * WNDPROC callback trampoline
 * ============================================================================ */

static win32_wndproc_dispatch_fn g_wndproc_dispatch = NULL;

void win32_wndproc_bind_dispatch(win32_wndproc_dispatch_fn fn) {
  g_wndproc_dispatch = fn;
}

#ifdef _WIN32
static LRESULT call_def_window_proc_w(
    HWND hwnd, UINT msg, WPARAM wparam, LPARAM lparam) {
  user32_ensure_api();
  if (g_def_wndproc_w != NULL) {
    return g_def_wndproc_w(hwnd, msg, wparam, lparam);
  }
  return 0;
}

LRESULT CALLBACK win32_wndproc_trampoline(
    HWND hwnd, UINT msg, WPARAM wparam, LPARAM lparam) {
  win32_wndproc_dispatch_fn dispatch = g_wndproc_dispatch;
  if (dispatch != NULL) {
    int32_t acquired = win32_gil_enter();
    int64_t res = dispatch(
        (uint64_t)(uintptr_t)hwnd,
        (uint32_t)msg,
        (uint64_t)wparam,
        (uint64_t)lparam);
    win32_gil_exit(acquired);
    if (res != WIN32_WNDPROC_DEFAULT) {
      return (LRESULT)res;
    }
  }
  return call_def_window_proc_w(hwnd, msg, wparam, lparam);
}
#else
int64_t win32_wndproc_trampoline(
    uint64_t hwnd, uint32_t msg, uint64_t wparam, uint64_t lparam) {
  win32_wndproc_dispatch_fn dispatch = g_wndproc_dispatch;
  if (dispatch != NULL) {
    int32_t acquired = win32_gil_enter();
    int64_t res = dispatch(hwnd, msg, wparam, lparam);
    win32_gil_exit(acquired);
    if (res != WIN32_WNDPROC_DEFAULT) {
      return res;
    }
  }
  return 0;
}
#endif

uint64_t win32_wndproc_trampoline_addr(void) {
  return (uint64_t)(uintptr_t)&win32_wndproc_trampoline;
}

int64_t win32_test_invoke_wndproc(
    uint64_t hwnd, uint32_t msg, uint64_t wparam, uint64_t lparam) {
#ifdef _WIN32
  return (int64_t)win32_wndproc_trampoline(
      (HWND)(uintptr_t)hwnd,
      (UINT)msg,
      (WPARAM)wparam,
      (LPARAM)lparam);
#else
  return win32_wndproc_trampoline(hwnd, msg, wparam, lparam);
#endif
}

int32_t win32_is_arm64(void) {
#if defined(_M_ARM64) || defined(__aarch64__)
  return 1;
#else
  return 0;
#endif
}

/* ============================================================================
 * SUBCLASSPROC callback trampoline (6 args)
 * ============================================================================ */

static win32_subclassproc_dispatch_fn g_subclassproc_dispatch = NULL;

void win32_subclassproc_bind_dispatch(win32_subclassproc_dispatch_fn fn) {
  g_subclassproc_dispatch = fn;
}

#ifdef _WIN32
static LRESULT call_def_subclass_proc(
    HWND hwnd, UINT msg, WPARAM wparam, LPARAM lparam) {
  comctl32_ensure_api();
  if (g_def_subclass_proc != NULL) {
    return g_def_subclass_proc(hwnd, msg, wparam, lparam);
  }
  return call_def_window_proc_w(hwnd, msg, wparam, lparam);
}

LRESULT CALLBACK win32_subclassproc_trampoline(
    HWND hwnd, UINT msg, WPARAM wparam, LPARAM lparam,
    UINT_PTR uIdSubclass, DWORD_PTR dwRefData) {
  win32_subclassproc_dispatch_fn dispatch = g_subclassproc_dispatch;
  if (dispatch != NULL) {
    int32_t acquired = win32_gil_enter();
    int64_t res = dispatch(
        (uint64_t)(uintptr_t)hwnd,
        (uint32_t)msg,
        (uint64_t)wparam,
        (uint64_t)lparam,
        (uint64_t)uIdSubclass,
        (uint64_t)dwRefData);
    win32_gil_exit(acquired);
    if (res != WIN32_WNDPROC_DEFAULT) {
      return (LRESULT)res;
    }
  }
  return call_def_subclass_proc(hwnd, msg, wparam, lparam);
}
#else
int64_t win32_subclassproc_trampoline(
    uint64_t hwnd, uint32_t msg, uint64_t wparam, uint64_t lparam,
    uint64_t u_id_subclass, uint64_t dw_ref_data) {
  win32_subclassproc_dispatch_fn dispatch = g_subclassproc_dispatch;
  if (dispatch != NULL) {
    int32_t acquired = win32_gil_enter();
    int64_t res = dispatch(hwnd, msg, wparam, lparam, u_id_subclass, dw_ref_data);
    win32_gil_exit(acquired);
    if (res != WIN32_WNDPROC_DEFAULT) {
      return res;
    }
  }
  return 0;
}
#endif

uint64_t win32_subclassproc_trampoline_addr(void) {
  return (uint64_t)(uintptr_t)&win32_subclassproc_trampoline;
}

int64_t win32_test_invoke_subclassproc(
    uint64_t hwnd, uint32_t msg, uint64_t wparam, uint64_t lparam,
    uint64_t u_id_subclass, uint64_t dw_ref_data) {
#ifdef _WIN32
  return (int64_t)win32_subclassproc_trampoline(
      (HWND)(uintptr_t)hwnd,
      (UINT)msg,
      (WPARAM)wparam,
      (LPARAM)lparam,
      (UINT_PTR)u_id_subclass,
      (DWORD_PTR)dw_ref_data);
#else
  return win32_subclassproc_trampoline(
      hwnd, msg, wparam, lparam, u_id_subclass, dw_ref_data);
#endif
}

/* ============================================================================
 * WNDENUMPROC callback trampoline (EnumWindows / EnumChildWindows)
 *
 * LPARAM carries a MoonBit registry slot id (never a raw MoonBit pointer), so
 * nested/reentrant enumerations each get their own slot and a stale id simply
 * stops enumeration. The callback runs synchronously on the enumerating
 * thread; the GIL is (re-)entered for the duration of the MoonBit dispatch.
 * ============================================================================ */

static win32_enum_proc_dispatch_fn g_enum_proc_dispatch = NULL;

void win32_enum_proc_bind_dispatch(win32_enum_proc_dispatch_fn fn) {
  g_enum_proc_dispatch = fn;
}

#ifdef _WIN32
BOOL CALLBACK win32_enum_proc_trampoline(HWND hwnd, LPARAM lparam) {
  win32_enum_proc_dispatch_fn dispatch = g_enum_proc_dispatch;
  if (dispatch == NULL) {
    return FALSE;
  }
  int32_t acquired = win32_gil_enter();
  int32_t res = dispatch((uint64_t)(uintptr_t)hwnd, (uint64_t)lparam);
  win32_gil_exit(acquired);
  return res != 0 ? TRUE : FALSE;
}
#else
int32_t win32_enum_proc_trampoline(uint64_t hwnd, uint64_t lparam) {
  win32_enum_proc_dispatch_fn dispatch = g_enum_proc_dispatch;
  if (dispatch == NULL) {
    return 0;
  }
  int32_t acquired = win32_gil_enter();
  int32_t res = dispatch(hwnd, lparam);
  win32_gil_exit(acquired);
  return res != 0 ? 1 : 0;
}
#endif

uint64_t win32_enum_proc_trampoline_addr(void) {
  return (uint64_t)(uintptr_t)&win32_enum_proc_trampoline;
}

/* Host/unit-test stand-in for EnumWindows: calls the WNDENUMPROC at
 * proc_addr for hwnd = base+1 .. base+count until it returns FALSE.
 * Returns 1 when enumeration completed, 0 when stopped by the callback. */
int32_t win32_test_enum_mock(
    uint64_t proc_addr, uint64_t lparam, uint64_t base, int32_t count) {
#ifdef _WIN32
  typedef BOOL(CALLBACK * proc_fn)(HWND, LPARAM);
  proc_fn fn = (proc_fn)(uintptr_t)proc_addr;
  for (int32_t i = 1; i <= count; i++) {
    if (!fn((HWND)(uintptr_t)(base + (uint64_t)i), (LPARAM)lparam)) {
      return 0;
    }
  }
#else
  typedef int32_t (*proc_fn)(uint64_t, uint64_t);
  proc_fn fn = (proc_fn)(uintptr_t)proc_addr;
  for (int32_t i = 1; i <= count; i++) {
    if (!fn(base + (uint64_t)i, lparam)) {
      return 0;
    }
  }
#endif
  return 1;
}

/* ============================================================================
 * THREAD_START_ROUTINE trampoline (spawn_thread)
 *
 * MoonBit native code has no thread-local runtime state of its own but its
 * reference counting is non-atomic, so MoonBit code may run on several OS
 * threads only if they are serialized by the GIL. While no foreign-callback
 * source is live the main thread runs MoonBit *without* holding the GIL.
 * win32_thread_spawn registers the worker as a source
 * (win32_gil_source_acquire), which makes the calling thread adopt the GIL;
 * worker threads then only run MoonBit while the owning thread is parked in a
 * GIL-releasing stub (win32_wait_handle, CloseHandle, COM calls, ...). The
 * worker trampoline acquires the GIL (win32_gil_callback_enter), runs the
 * closure, releases its source and then the GIL. Once the last source is gone
 * the owning thread drops its adoption at its next GIL boundary (typically
 * the restore at the end of join_thread / wait_handle).
 * ============================================================================ */

static win32_thread_dispatch_fn g_thread_dispatch = NULL;

void win32_thread_bind_dispatch(win32_thread_dispatch_fn fn) {
  g_thread_dispatch = fn;
}

static uint32_t thread_run_dispatch(uint64_t slot) {
  int32_t acquired = win32_gil_callback_enter();
  uint32_t res = 0;
  win32_thread_dispatch_fn dispatch = g_thread_dispatch;
  if (dispatch != NULL) {
    res = dispatch(slot);
  }
  /* The worker is a source until its MoonBit closure has returned. */
  win32_gil_source_release();
  win32_gil_callback_exit(acquired);
  return res;
}

#ifdef _WIN32
static DWORD WINAPI win32_thread_trampoline(LPVOID param) {
  return (DWORD)thread_run_dispatch((uint64_t)(uintptr_t)param);
}

uint64_t win32_thread_spawn(uint64_t slot) {
  win32_gil_source_acquire();
  HANDLE h = CreateThread(
      NULL, 0, win32_thread_trampoline, (LPVOID)(uintptr_t)slot, 0, NULL);
  if (h == NULL) {
    DWORD err = GetLastError();
    win32_gil_source_release();
    SetLastError(err);
  }
  return (uint64_t)(uintptr_t)h;
}

uint32_t win32_wait_handle(uint64_t h, uint32_t timeout_ms) {
  int32_t tok = win32_gil_release();
  DWORD r = WaitForSingleObject((HANDLE)(uintptr_t)h, (DWORD)timeout_ms);
  DWORD err = GetLastError();
  win32_gil_restore(tok);
  SetLastError(err);
  return (uint32_t)r;
}

int32_t win32_thread_exit_code(uint64_t h, uint32_t *out_code) {
  if (out_code == NULL || Moonbit_array_length(out_code) < 1) {
    SetLastError(ERROR_INVALID_PARAMETER);
    return 0;
  }
  DWORD code = 0;
  BOOL ok = GetExitCodeThread((HANDLE)(uintptr_t)h, &code);
  *out_code = (uint32_t)code;
  return ok ? 1 : 0;
}
#else
/* POSIX host mock: the "HANDLE" is a heap record around a pthread (never
 * freed; host OwnedHandle close is counter-only). Exit code 259 mirrors
 * STILL_ACTIVE until the thread has been joined. */
typedef struct {
  pthread_t thread;
  uint64_t slot;
  uint32_t exit_code;
  int32_t joined;
} win32_host_thread_t;

static void *win32_thread_trampoline(void *param) {
  win32_host_thread_t *t = (win32_host_thread_t *)param;
  t->exit_code = thread_run_dispatch(t->slot);
  return NULL;
}

uint64_t win32_thread_spawn(uint64_t slot) {
  win32_host_thread_t *t =
      (win32_host_thread_t *)calloc(1, sizeof(win32_host_thread_t));
  if (t == NULL) return 0;
  t->slot = slot;
  t->exit_code = 259;
  win32_gil_source_acquire();
  if (pthread_create(&t->thread, NULL, win32_thread_trampoline, t) != 0) {
    win32_gil_source_release();
    free(t);
    return 0;
  }
  return (uint64_t)(uintptr_t)t;
}

uint32_t win32_wait_handle(uint64_t h, uint32_t timeout_ms) {
  (void)timeout_ms; /* host mock: always waits until the thread ends */
  win32_host_thread_t *t = (win32_host_thread_t *)(uintptr_t)h;
  if (t == NULL) return 0xFFFFFFFFu; /* WAIT_FAILED */
  if (!t->joined) {
    int32_t tok = win32_gil_release();
    pthread_join(t->thread, NULL);
    win32_gil_restore(tok);
    t->joined = 1;
  }
  return 0; /* WAIT_OBJECT_0 */
}

int32_t win32_thread_exit_code(uint64_t h, uint32_t *out_code) {
  win32_host_thread_t *t = (win32_host_thread_t *)(uintptr_t)h;
  if (t == NULL || out_code == NULL || Moonbit_array_length(out_code) < 1) return 0;
  *out_code = t->joined ? t->exit_code : 259;
  return 1;
}
#endif

/* ============================================================================
 * WinRT HString (RAII external object with WindowsDeleteString finalizer)
 * ============================================================================ */

typedef struct {
  void *raw;
} win32_hstring_t;

#ifdef _WIN32
typedef int32_t(WIN32_COM_CALL *win32_windows_create_string_fn)(
    const uint16_t *sourceString, uint32_t length, void **string);
typedef int32_t(WIN32_COM_CALL *win32_windows_delete_string_fn)(void *string);
typedef const uint16_t *(WIN32_COM_CALL *win32_windows_get_string_raw_buffer_fn)(
    void *string, uint32_t *length);

static INIT_ONCE g_hstring_api_once = INIT_ONCE_STATIC_INIT;
static win32_windows_create_string_fn g_windows_create_string = NULL;
static win32_windows_delete_string_fn g_windows_delete_string = NULL;
static win32_windows_get_string_raw_buffer_fn g_windows_get_string_raw_buffer = NULL;

static BOOL CALLBACK hstring_api_init_cb(PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  HMODULE mod = LoadLibraryExW(
      L"api-ms-win-core-winrt-string-l1-1-0.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  if (mod == NULL) {
    mod = LoadLibraryExW(L"combase.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  }
  if (mod != NULL) {
    g_windows_create_string = (win32_windows_create_string_fn)GetProcAddress(
        mod, "WindowsCreateString");
    g_windows_delete_string = (win32_windows_delete_string_fn)GetProcAddress(
        mod, "WindowsDeleteString");
    g_windows_get_string_raw_buffer =
        (win32_windows_get_string_raw_buffer_fn)GetProcAddress(
            mod, "WindowsGetStringRawBuffer");
  }
  return TRUE;
}

static void hstring_ensure_api(void) {
  InitOnceExecuteOnce(&g_hstring_api_once, hstring_api_init_cb, NULL, NULL);
}

static int32_t hstring_create_raw(const uint16_t *src, uint32_t len, void **out) {
  if (out == NULL) return (int32_t)0x80004003u; /* E_POINTER */
  *out = NULL;
  if (len == 0) return 0; /* S_OK: empty HSTRING is NULL */
  hstring_ensure_api();
  if (g_windows_create_string == NULL) {
    return (int32_t)0x80004001u; /* E_NOTIMPL */
  }
  /* WindowsCreateString is a pure non-blocking allocation+copy: never release
   * the GIL here (avoids GC hazard on borrowed moonbit_string_t / bytes). */
  return g_windows_create_string(src, len, out);
}

static void hstring_delete_raw(void *raw) {
  if (raw == NULL) return;
  hstring_ensure_api();
  if (g_windows_delete_string == NULL) return;
  /* WindowsDeleteString is a fast atomic refcount decrement + HeapFree:
   * never release the GIL inside a Perceus finalizer. */
  (void)g_windows_delete_string(raw);
}

static const uint16_t *hstring_raw_buffer(void *raw, uint32_t *out_len) {
  static const uint16_t k_empty[1] = {0};
  if (raw == NULL) {
    if (out_len != NULL) *out_len = 0;
    return k_empty;
  }
  hstring_ensure_api();
  if (g_windows_get_string_raw_buffer == NULL) {
    if (out_len != NULL) *out_len = 0;
    return k_empty;
  }
  uint32_t len = 0;
  const uint16_t *buf = g_windows_get_string_raw_buffer(raw, &len);
  if (out_len != NULL) *out_len = len;
  return buf != NULL ? buf : k_empty;
}
#else
typedef struct {
  uint32_t len;
  uint16_t data[];
} win32_mock_hstring_t;

static int32_t hstring_create_raw(const uint16_t *src, uint32_t len, void **out) {
  if (out == NULL) return (int32_t)0x80004003u; /* E_POINTER */
  *out = NULL;
  if (len == 0) return 0; /* S_OK: empty HSTRING is NULL */
  if (src == NULL) return (int32_t)0x80004003u; /* E_POINTER */
  win32_mock_hstring_t *m = (win32_mock_hstring_t *)malloc(
      sizeof(win32_mock_hstring_t) + ((size_t)len + 1) * sizeof(uint16_t));
  if (m == NULL) return (int32_t)0x8007000Eu; /* E_OUTOFMEMORY */
  m->len = len;
  memcpy(m->data, src, (size_t)len * sizeof(uint16_t));
  m->data[len] = 0;
  *out = m;
  return 0; /* S_OK */
}

static void hstring_delete_raw(void *raw) {
  if (raw != NULL) {
    free(raw);
  }
}

static const uint16_t *hstring_raw_buffer(void *raw, uint32_t *out_len) {
  static const uint16_t k_empty[1] = {0};
  if (raw == NULL) {
    if (out_len != NULL) *out_len = 0;
    return k_empty;
  }
  win32_mock_hstring_t *m = (win32_mock_hstring_t *)raw;
  if (out_len != NULL) *out_len = m->len;
  return m->data;
}
#endif

static void win32_hstring_finalize(void *p) {
  if (p == NULL) return;
  win32_hstring_t *hs = (win32_hstring_t *)p;
  if (hs->raw != NULL) {
    void *raw = hs->raw;
    hs->raw = NULL;
    atomic_dec_i64(&g_live_hstrings);
    hstring_delete_raw(raw);
  }
}

int32_t win32_hstring_create_from_utf16(
    moonbit_bytes_t utf16_bytes, int32_t code_units, moonbit_bytes_t out8) {
  if (out8 == NULL) {
    return (int32_t)0x80004003u; /* E_POINTER */
  }
  if (Moonbit_array_length(out8) < 8) {
    return (int32_t)0x80070057u; /* E_INVALIDARG */
  }
  uint64_t zero = 0;
  memcpy(out8, &zero, sizeof(zero));
  if (code_units <= 0) {
    return 0; /* S_OK: empty HSTRING is NULL */
  }
  if (utf16_bytes == NULL) {
    return (int32_t)0x80004003u; /* E_POINTER */
  }
  if ((size_t)code_units > (size_t)Moonbit_array_length(utf16_bytes) / 2u) {
    return (int32_t)0x80070057u; /* E_INVALIDARG */
  }
  void *raw = NULL;
  int32_t hr = hstring_create_raw(
      (const uint16_t *)utf16_bytes, (uint32_t)code_units, &raw);
  if (hr >= 0) {
    uint64_t raw_u64 = (uint64_t)(uintptr_t)raw;
    memcpy(out8, &raw_u64, sizeof(raw_u64));
  }
  return hr;
}

void *win32_hstring_from_raw(uint64_t raw_hstr) {
  win32_hstring_t *hs = (win32_hstring_t *)moonbit_make_external_object(
      win32_hstring_finalize, sizeof(win32_hstring_t));
  hs->raw = (void *)(uintptr_t)raw_hstr;
  if (hs->raw != NULL) {
    atomic_inc_i64(&g_live_hstrings);
  }
  return hs;
}

void win32_hstring_delete(void *obj) {
  if (obj == NULL) return;
  win32_hstring_t *hs = (win32_hstring_t *)obj;
  if (hs->raw != NULL) {
    void *raw = hs->raw;
    hs->raw = NULL;
    atomic_dec_i64(&g_live_hstrings);
    hstring_delete_raw(raw);
  }
}

uint64_t win32_hstring_raw_ptr(void *obj) {
  if (obj == NULL) return 0;
  win32_hstring_t *hs = (win32_hstring_t *)obj;
  return (uint64_t)(uintptr_t)hs->raw;
}

int32_t win32_hstring_get_utf16_len(void *obj) {
  if (obj == NULL) return 0;
  win32_hstring_t *hs = (win32_hstring_t *)obj;
  if (hs->raw == NULL) return 0;
  uint32_t len = 0;
  (void)hstring_raw_buffer(hs->raw, &len);
  return (int32_t)len;
}

int32_t win32_hstring_copy_utf16(
    void *obj, moonbit_bytes_t dst, int32_t max_units) {
  if (obj == NULL || dst == NULL || max_units <= 0) return 0;
  int32_t dst_units = (int32_t)(Moonbit_array_length(dst) / 2u);
  if (dst_units <= 0) return 0;
  if (max_units > dst_units) max_units = dst_units;
  win32_hstring_t *hs = (win32_hstring_t *)obj;
  if (hs->raw == NULL) return 0;
  uint32_t len = 0;
  const uint16_t *buf = hstring_raw_buffer(hs->raw, &len);
  if (buf == NULL || len == 0) return 0;
  uint32_t n = ((uint32_t)max_units < len) ? (uint32_t)max_units : len;
  memcpy(dst, buf, (size_t)n * sizeof(uint16_t));
  return (int32_t)n;
}

static GIL_TLS int32_t g_hstring_last_hr = 0;

void *win32_hstring_from_string(moonbit_string_t s) {
  int32_t len = s ? (int32_t)Moonbit_array_length(s) : 0;
  if (len <= 0) {
    g_hstring_last_hr = 0;
    return win32_hstring_from_raw(0);
  }
  void *raw = NULL;
  int32_t hr = hstring_create_raw((const uint16_t *)s, (uint32_t)len, &raw);
  g_hstring_last_hr = hr;
  if (hr < 0) {
    return win32_hstring_from_raw(0);
  }
  return win32_hstring_from_raw((uint64_t)(uintptr_t)raw);
}

void *win32_hstring_from_string_slice(
    moonbit_string_t s, int32_t offset, int32_t len) {
  if (s == NULL || offset < 0 || len <= 0) {
    g_hstring_last_hr = 0;
    return win32_hstring_from_raw(0);
  }
  int32_t total = (int32_t)Moonbit_array_length(s);
  if (offset >= total) {
    g_hstring_last_hr = 0;
    return win32_hstring_from_raw(0);
  }
  int32_t avail = total - offset;
  int32_t n = len < avail ? len : avail;
  if (n <= 0) {
    g_hstring_last_hr = 0;
    return win32_hstring_from_raw(0);
  }
  void *raw = NULL;
  int32_t hr = hstring_create_raw(
      (const uint16_t *)s + offset, (uint32_t)n, &raw);
  g_hstring_last_hr = hr;
  if (hr < 0) {
    return win32_hstring_from_raw(0);
  }
  return win32_hstring_from_raw((uint64_t)(uintptr_t)raw);
}

int32_t win32_hstring_last_hr(void) {
  return g_hstring_last_hr;
}

moonbit_string_t win32_hstring_to_string(void *obj) {
  if (obj == NULL) return moonbit_make_string_raw(0);
  win32_hstring_t *hs = (win32_hstring_t *)obj;
  if (hs->raw == NULL) return moonbit_make_string_raw(0);
  uint32_t len = 0;
  const uint16_t *buf = hstring_raw_buffer(hs->raw, &len);
  if (buf == NULL || len == 0) return moonbit_make_string_raw(0);
  moonbit_string_t out = moonbit_make_string_raw((int32_t)len);
  memcpy(out, buf, (size_t)len * sizeof(uint16_t));
  return out;
}

/* Decode a borrowed raw HSTRING (e.g. an argument of a MoonBit-implemented
 * COM method) without taking ownership. */
moonbit_string_t win32_hstring_raw_to_string(uint64_t raw) {
  uint32_t len = 0;
  const uint16_t *buf = raw == 0 ? NULL : hstring_raw_buffer((void *)(uintptr_t)raw, &len);
  if (buf == NULL || len == 0) {
    return moonbit_make_string_raw(0);
  }
  moonbit_string_t s = moonbit_make_string_raw((int32_t)len);
  memcpy(s, buf, (size_t)len * sizeof(uint16_t));
  return s;
}

/* New raw HSTRING owned by the caller (not counted by live_hstrings): the
 * result of a MoonBit-implemented COM method, freed by its COM caller. 0 for
 * "" (the empty HSTRING) or on failure (win32_hstring_last_hr). */
uint64_t win32_hstring_raw_from_string(moonbit_string_t s) {
  int32_t len = Moonbit_array_length(s);
  void *raw = NULL;
  g_hstring_last_hr = 0;
  if (len == 0) {
    return 0;
  }
  g_hstring_last_hr = hstring_create_raw((const uint16_t *)s, (uint32_t)len, &raw);
  return g_hstring_last_hr < 0 ? 0 : (uint64_t)(uintptr_t)raw;
}

/* Internal C helper (used by co_get_class_name on arbitrary COM threads):
 * creates a raw HSTRING directly from UTF-16 code units without touching the
 * MoonBit heap or GIL. */
int32_t win32_hstring_create_utf16_raw(
    const uint16_t *buf, uint32_t len, uint64_t *out) {
  void *raw = NULL;
  if (out == NULL) {
    return (int32_t)0x80004003u; /* E_POINTER */
  }
  *out = 0;
  g_hstring_last_hr = 0;
  if (len == 0 || buf == NULL) {
    return 0;
  }
  g_hstring_last_hr = hstring_create_raw(buf, len, &raw);
  if (g_hstring_last_hr < 0) {
    return g_hstring_last_hr;
  }
  *out = (uint64_t)(uintptr_t)raw;
  return 0;
}

int32_t win32_live_hstrings(void) {
  return (int32_t)atomic_load_i64(&g_live_hstrings);
}

/* ============================================================================
 * Zero-copy UTF-16LE String <-> NUL-terminated wide Bytes fast paths
 * (MoonBit String is natively UTF-16LE, so BMP + surrogate pairs copy 1:1)
 * ============================================================================ */

moonbit_bytes_t win32_string_to_wide_cstr(moonbit_string_t s) {
  int32_t n = s ? (int32_t)Moonbit_array_length(s) : 0;
  int32_t byte_len = (n + 1) * 2;
  moonbit_bytes_t out = moonbit_make_bytes_raw(byte_len);
  if (n > 0) {
    memcpy(out, s, (size_t)n * 2);
  }
  out[n * 2] = 0;
  out[n * 2 + 1] = 0;
  return out;
}

moonbit_string_t win32_wide_slice_to_string(
    moonbit_bytes_t b, int32_t code_units) {
  if (b == NULL || code_units <= 0) {
    return moonbit_make_string_raw(0);
  }
  int32_t avail = (int32_t)Moonbit_array_length(b) / 2;
  int32_t n = code_units < avail ? code_units : avail;
  if (n <= 0) {
    return moonbit_make_string_raw(0);
  }
  moonbit_string_t out = moonbit_make_string_raw(n);
  memcpy(out, b, (size_t)n * 2);
  return out;
}

moonbit_string_t win32_wide_bytes_slice_to_string(
    moonbit_bytes_t b, int32_t offset, int32_t byte_len) {
  if (b == NULL || offset < 0 || byte_len < 2) {
    return moonbit_make_string_raw(0);
  }
  int32_t total = (int32_t)Moonbit_array_length(b);
  if (offset >= total) {
    return moonbit_make_string_raw(0);
  }
  int32_t avail = total - offset;
  int32_t n_bytes = byte_len < avail ? byte_len : avail;
  int32_t units = n_bytes / 2;
  if (units <= 0) {
    return moonbit_make_string_raw(0);
  }
  moonbit_string_t out = moonbit_make_string_raw(units);
  memcpy(out, b + offset, (size_t)units * 2);
  return out;
}

/* System message text for a Win32 error / HRESULT (FormatMessageW, trailing
 * whitespace trimmed); empty when unknown or on non-Windows hosts. */
moonbit_string_t win32_format_message(uint32_t code) {
#ifdef _WIN32
  WCHAR buf[512];
  DWORD saved = GetLastError();
  DWORD n = FormatMessageW(
      FORMAT_MESSAGE_FROM_SYSTEM | FORMAT_MESSAGE_IGNORE_INSERTS |
          FORMAT_MESSAGE_MAX_WIDTH_MASK,
      NULL, (DWORD)code, 0, buf, (DWORD)(sizeof(buf) / sizeof(buf[0])), NULL);
  SetLastError(saved);
  while (n > 0 && (buf[n - 1] == L' ' || buf[n - 1] == L'\r' ||
                   buf[n - 1] == L'\n' || buf[n - 1] == L'\t')) {
    n -= 1;
  }
  moonbit_string_t out = moonbit_make_string_raw((int32_t)n);
  if (n > 0) {
    memcpy(out, buf, (size_t)n * 2);
  }
  return out;
#else
  (void)code;
  return moonbit_make_string_raw(0);
#endif
}

/* NUL-terminated UTF-16LE Bytes -> String (scan + single memcpy). */
moonbit_string_t win32_wide_cstr_to_string(moonbit_bytes_t b) {
  if (b == NULL) {
    return moonbit_make_string_raw(0);
  }
  int32_t avail = (int32_t)Moonbit_array_length(b) / 2;
  int32_t n = 0;
  while (n < avail && (b[n * 2] | b[n * 2 + 1]) != 0) {
    n += 1;
  }
  moonbit_string_t out = moonbit_make_string_raw(n);
  if (n > 0) {
    memcpy(out, b, (size_t)n * 2);
  }
  return out;
}

/* Raw LPCWSTR -> String without an intermediate Bytes copy. */
moonbit_string_t win32_ptr_read_wide_string(uint64_t addr, int32_t units) {
  if (addr == 0 || units <= 0) {
    return moonbit_make_string_raw(0);
  }
  moonbit_string_t out = moonbit_make_string_raw(units);
  memcpy(out, (const void *)(uintptr_t)addr, (size_t)units * 2);
  return out;
}

/* ============================================================================
 * GIL-releasing GetMessageW (message loops)
 * ============================================================================ */

#ifdef _WIN32
static void win32_ensure_waker_hwnd(void);

int32_t win32_get_message_w_nogil(
    moonbit_bytes_t msg, uint64_t hwnd, uint32_t filter_min, uint32_t filter_max) {
  if (msg == NULL || (size_t)Moonbit_array_length(msg) < sizeof(MSG)) {
    SetLastError(ERROR_INSUFFICIENT_BUFFER);
    return -1;
  }
  win32_drain_deferred_releases();
  win32_ensure_waker_hwnd();
  user32_ensure_api();
  if (g_get_message_w == NULL) {
    SetLastError(ERROR_PROC_NOT_FOUND);
    return -1;
  }
  MSG tmp;
  memset(&tmp, 0, sizeof(tmp));
  int32_t tok = win32_gil_release();
  BOOL res = g_get_message_w(&tmp, (HWND)(uintptr_t)hwnd, (UINT)filter_min,
                             (UINT)filter_max);
  DWORD err = GetLastError();
  win32_gil_restore(tok);
  if (res >= 0) {
    memcpy(msg, &tmp, sizeof(tmp));
  }
  SetLastError(err);
  return (int32_t)res;
}
#else
int32_t win32_get_message_w_nogil(
    moonbit_bytes_t msg, uint64_t hwnd, uint32_t filter_min, uint32_t filter_max) {
  (void)hwnd;
  (void)filter_min;
  (void)filter_max;
  if (msg == NULL || (size_t)Moonbit_array_length(msg) < 48u) {
    return -1;
  }
  win32_drain_deferred_releases();
  return 0; /* host: behave as if WM_QUIT was received */
}
#endif

/* ============================================================================
 * Main/UI thread identity (W6)
 * ============================================================================ */

#ifdef _WIN32
static volatile LONG64 g_main_tid = 0;
static volatile int64_t g_waker_next_id = 0;

void win32_init_main_thread(void) {
  InterlockedCompareExchange64(&g_main_tid, (LONG64)GetCurrentThreadId(), 0);
}

void win32_mark_main_thread(void) {
  InterlockedExchange64(&g_main_tid, (LONG64)GetCurrentThreadId());
  if (atomic_load_i64(&g_waker_next_id) > 0) {
    win32_ensure_waker_hwnd();
  }
}

int32_t win32_is_main_thread(void) {
  LONG64 main_tid = InterlockedCompareExchange64(&g_main_tid, 0, 0);
  if (main_tid == 0) {
    return 0;
  }
  return main_tid == (LONG64)GetCurrentThreadId() ? 1 : 0;
}
#else
static volatile int64_t g_waker_next_id = 0;
static pthread_mutex_t g_main_tid_mu = PTHREAD_MUTEX_INITIALIZER;
static int g_has_main_tid = 0;
static pthread_t g_main_tid;

void win32_init_main_thread(void) {
  pthread_mutex_lock(&g_main_tid_mu);
  if (!g_has_main_tid) {
    g_main_tid = pthread_self();
    g_has_main_tid = 1;
  }
  pthread_mutex_unlock(&g_main_tid_mu);
}

void win32_mark_main_thread(void) {
  pthread_mutex_lock(&g_main_tid_mu);
  g_main_tid = pthread_self();
  g_has_main_tid = 1;
  pthread_mutex_unlock(&g_main_tid_mu);
}

int32_t win32_is_main_thread(void) {
  pthread_mutex_lock(&g_main_tid_mu);
  int32_t ok = (g_has_main_tid && pthread_equal(g_main_tid, pthread_self())) ? 1 : 0;
  pthread_mutex_unlock(&g_main_tid_mu);
  return ok;
}
#endif

/* ============================================================================
 * Lightweight timer trampoline (on_timeout)
 * ============================================================================ */

static win32_timer_dispatch_fn g_timer_dispatch = NULL;

void win32_timer_bind_dispatch(win32_timer_dispatch_fn fn) {
  g_timer_dispatch = fn;
}

#ifdef _WIN32
static VOID CALLBACK win32_timer_proc_trampoline(
    HWND hwnd, UINT msg, UINT_PTR id_event, DWORD dw_time) {
  (void)hwnd;
  (void)msg;
  (void)dw_time;
  win32_timer_dispatch_fn dispatch = g_timer_dispatch;
  if (dispatch != NULL) {
    int32_t acquired = win32_gil_enter();
    dispatch((uint64_t)id_event);
    win32_gil_exit(acquired);
  }
}

uint64_t win32_timer_set(uint32_t elapse_ms) {
  user32_ensure_api();
  if (g_set_timer == NULL) {
    SetLastError(ERROR_PROC_NOT_FOUND);
    return 0;
  }
  return (uint64_t)g_set_timer(
      NULL, 0, (UINT)elapse_ms, win32_timer_proc_trampoline);
}

int32_t win32_timer_kill(uint64_t timer_id) {
  if (timer_id == 0) {
    return 1;
  }
  user32_ensure_api();
  if (g_kill_timer == NULL) {
    SetLastError(ERROR_PROC_NOT_FOUND);
    return 0;
  }
  return g_kill_timer(NULL, (UINT_PTR)timer_id) ? 1 : 0;
}
#else
static volatile int64_t g_host_timer_seq = 0x10000;

uint64_t win32_timer_set(uint32_t elapse_ms) {
  (void)elapse_ms;
  return (uint64_t)atomic_inc_i64(&g_host_timer_seq);
}

int32_t win32_timer_kill(uint64_t timer_id) {
  (void)timer_id;
  return 1;
}
#endif

void win32_test_invoke_timer(uint64_t timer_id) {
  win32_timer_dispatch_fn dispatch = g_timer_dispatch;
  if (dispatch != NULL) {
    int32_t acquired = win32_gil_enter();
    dispatch(timer_id);
    win32_gil_exit(acquired);
  }
}

/* ============================================================================
 * Locale & system dark mode helpers (NSH system.rs)
 * ============================================================================ */

int32_t win32_user_default_locale_name(uint16_t *buf, int32_t buf_units) {
#ifdef _WIN32
  if (buf == NULL || buf_units <= 0) {
    SetLastError(ERROR_INVALID_PARAMETER);
    return 0;
  }
  int32_t max_units = (int32_t)(Moonbit_array_length((moonbit_bytes_t)buf) / 2u);
  if (max_units <= 0) {
    SetLastError(ERROR_INVALID_PARAMETER);
    return 0;
  }
  if (buf_units > max_units) {
    buf_units = max_units;
  }
  return (int32_t)GetUserDefaultLocaleName((LPWSTR)buf, (int)buf_units);
#else
  (void)buf;
  (void)buf_units;
  return -1;
#endif
}

int32_t win32_system_is_dark_mode(void) {
#ifdef _WIN32
  DWORD val = 1;
  DWORD sz = sizeof(val);
  LSTATUS st = RegGetValueW(
      HKEY_CURRENT_USER,
      L"Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize",
      L"AppsUseLightTheme",
      RRF_RT_REG_DWORD,
      NULL,
      &val,
      &sz);
  if (st == ERROR_SUCCESS && val == 0) {
    return 1;
  }
  return 0;
#else
  return 0;
#endif
}

int32_t win32_is_reduce_motion_enabled(void) {
#ifdef _WIN32
  user32_ensure_api();
  if (g_system_parameters_info_w != NULL) {
    BOOL anim = TRUE;
    if (g_system_parameters_info_w(0x1042u /* SPI_GETCLIENTAREAANIMATION */, 0u, &anim, 0u)) {
      return anim == FALSE ? 1 : 0;
    }
  }
  return 0;
#else
  return 0;
#endif
}

/* ============================================================================
 * Lock-free coalescing MainLoopWaker + multi-runtime dispatcher isolation
 * ============================================================================ */

#define WIN32_WM_APP_WAKER (0x8000u + 0x151u)

typedef struct win32_waker_state {
  volatile int64_t refcount;
  volatile int32_t active;
  volatile int32_t pending;
  uint64_t waker_id;
  void *volatile box;
  win32_waker_invoke_fn invoke;
  struct win32_waker_state *next;
} win32_waker_state_t;

typedef struct {
  win32_waker_state_t *state;
} win32_waker_obj_t;

static win32_waker_state_t *g_waker_list = NULL;

#ifdef _WIN32
static INIT_ONCE g_waker_mu_once = INIT_ONCE_STATIC_INIT;
static CRITICAL_SECTION g_waker_cs;
static void *volatile g_waker_hwnd = NULL;
static volatile LONG64 g_waker_hwnd_tid = 0;

static BOOL CALLBACK win32_waker_mu_init_cb(
    PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  InitializeCriticalSection(&g_waker_cs);
  return TRUE;
}

static void win32_waker_lock(void) {
  InitOnceExecuteOnce(&g_waker_mu_once, win32_waker_mu_init_cb, NULL, NULL);
  EnterCriticalSection(&g_waker_cs);
}

static void win32_waker_unlock(void) {
  LeaveCriticalSection(&g_waker_cs);
}
#else
static pthread_mutex_t g_waker_mu = PTHREAD_MUTEX_INITIALIZER;

static void win32_waker_lock(void) {
  pthread_mutex_lock(&g_waker_mu);
}

static void win32_waker_unlock(void) {
  pthread_mutex_unlock(&g_waker_mu);
}
#endif

static int win32_waker_state_try_retain(win32_waker_state_t *st) {
  if (st == NULL) return 0;
  int64_t r = atomic_load_i64(&st->refcount);
  while (r > 0) {
    int64_t prev = atomic_cas_i64(&st->refcount, r, r + 1);
    if (prev == r) return 1;
    r = prev;
  }
  return 0;
}

static void win32_waker_state_release(win32_waker_state_t *st) {
  if (st != NULL && atomic_dec_i64(&st->refcount) == 0) {
    free(st);
  }
}

static void win32_waker_dispatch_state(win32_waker_state_t *st) {
  if (st == NULL || atomic_load_i32(&st->active) == 0) {
    return;
  }
  if (atomic_cas_i32(&st->pending, 1, 0) != 1) {
    return;
  }
  int32_t acquired = win32_gil_enter();
  if (atomic_load_i32(&st->active) != 0) {
    void *b = atomic_load_ptr(&st->box);
    win32_waker_invoke_fn inv = st->invoke;
    if (b != NULL && inv != NULL) {
      moonbit_incref(b);
      inv(b);
      moonbit_decref(b);
    }
  }
  win32_gil_exit(acquired);
}

static void win32_waker_dispatch_id(uint64_t waker_id) {
  win32_waker_state_t *found = NULL;
  win32_waker_lock();
  win32_waker_state_t *cur = g_waker_list;
  while (cur != NULL) {
    if (cur->waker_id == waker_id) {
      if (win32_waker_state_try_retain(cur)) {
        found = cur;
      }
      break;
    }
    cur = cur->next;
  }
  win32_waker_unlock();
  if (found != NULL) {
    win32_waker_dispatch_state(found);
    win32_waker_state_release(found);
  }
}

#ifdef _WIN32
static void win32_format_waker_class_name(WCHAR *dst, size_t cap) {
  static const char prefix[] = "MbtWin32Waker_";
  static const char hex[] = "0123456789abcdef";
  size_t i = 0;
  for (; prefix[i] != '\0' && i + 1 < cap; i++) {
    dst[i] = (WCHAR)prefix[i];
  }
  uintptr_t v = (uintptr_t)(const void *)&win32_gil_enter;
  int started = 0;
  for (int shift = (int)(sizeof(uintptr_t) * 8 - 4); shift >= 0; shift -= 4) {
    unsigned nib = (unsigned)((v >> shift) & 0xFu);
    if (nib != 0 || started || shift == 0) {
      started = 1;
      if (i + 1 < cap) {
        dst[i++] = (WCHAR)hex[nib];
      }
    }
  }
  dst[i] = 0;
}

static LRESULT CALLBACK win32_waker_wndproc(
    HWND hwnd, UINT msg, WPARAM wparam, LPARAM lparam) {
  if (msg == WIN32_WM_APP_WAKER) {
    win32_waker_dispatch_id((uint64_t)wparam);
    return 0;
  }
  return call_def_window_proc_w(hwnd, msg, wparam, lparam);
}

static void win32_ensure_waker_hwnd(void) {
  user32_ensure_api();
  if (atomic_load_ptr(&g_waker_hwnd) != NULL) {
    return;
  }
  /* Bind the hidden message-only HWND exclusively to the UI/main thread
   * so transient worker threads never own the waker window queue. */
  if (!win32_is_main_thread()) {
    return;
  }
  if (g_register_class_ex_w == NULL || g_create_window_ex_w == NULL) {
    return;
  }
  win32_waker_lock();
  if (atomic_load_ptr(&g_waker_hwnd) == NULL) {
    WCHAR cls_name[64];
    win32_format_waker_class_name(cls_name, 64);
    HINSTANCE h_inst = GetModuleHandleW(NULL);
    WNDCLASSEXW wc;
    memset(&wc, 0, sizeof(wc));
    wc.cbSize = (UINT)sizeof(wc);
    wc.lpfnWndProc = win32_waker_wndproc;
    wc.hInstance = h_inst;
    wc.lpszClassName = cls_name;
    (void)g_register_class_ex_w(&wc);
    HWND hwnd = g_create_window_ex_w(
        0, cls_name, L"", 0, 0, 0, 0, 0, HWND_MESSAGE, NULL, h_inst, NULL);
    if (hwnd != NULL) {
      InterlockedExchange64(&g_waker_hwnd_tid, (LONG64)GetCurrentThreadId());
      (void)atomic_exchange_ptr(&g_waker_hwnd, (void *)hwnd);
    }
  }
  win32_waker_unlock();
}
#endif

static void win32_waker_wake_state(win32_waker_state_t *st) {
  if (st == NULL || atomic_load_i32(&st->active) == 0) {
    return;
  }
  if (atomic_cas_i32(&st->pending, 0, 1) == 0) {
#ifdef _WIN32
    HWND hwnd = (HWND)atomic_load_ptr(&g_waker_hwnd);
    win32_post_message_w_fn pm =
        (win32_post_message_w_fn)atomic_load_ptr(&g_waker_post_message_w);
    if (hwnd != NULL && pm != NULL) {
      if (!pm(hwnd, WIN32_WM_APP_WAKER, (WPARAM)st->waker_id, 0)) {
        /* PostMessageW failed (queue full / destroyed HWND): clear pending so
         * subsequent wakes are not permanently coalesced out. */
        atomic_store_i32(&st->pending, 0);
      }
    }
#endif
  }
}

/* Returns 1 if this call deactivated the waker. MainLoopWaker is zero-GIL:
 * it never registers a GIL source (the wake path only posts WM_APP and the
 * MoonBit `on_wake` runs on the main/UI loop), so there is nothing to release
 * here besides the boxed handler and the g_waker_list reference. */
static int win32_waker_deactivate_state(win32_waker_state_t *st) {
  if (st == NULL) {
    return 0;
  }
  if (atomic_exchange_i32(&st->active, 0) == 0) {
    return 0;
  }
  atomic_store_i32(&st->pending, 0);
  int removed = 0;
  win32_waker_lock();
  win32_waker_state_t **pp = &g_waker_list;
  while (*pp != NULL) {
    if (*pp == st) {
      *pp = st->next;
      st->next = NULL;
      removed = 1;
      break;
    }
    pp = &(*pp)->next;
  }
  win32_waker_unlock();
  void *b = atomic_exchange_ptr(&st->box, NULL);
  if (b != NULL) {
    moonbit_decref(b);
  }
  if (removed) {
    win32_waker_state_release(st);
  }
  return 1;
}

static void win32_waker_finalize(void *p) {
  if (p == NULL) {
    return;
  }
  win32_waker_obj_t *obj = (win32_waker_obj_t *)p;
  win32_waker_lock();
  win32_waker_state_t *st = obj->state;
  obj->state = NULL;
  win32_waker_unlock();
  if (st != NULL) {
    /* Runs on the MoonBit thread that dropped the last reference: decrefs the
     * handler box; no GIL source to (defer-)release. */
    (void)win32_waker_deactivate_state(st);
    win32_waker_state_release(st);
  }
}

/*
 * MainLoopWaker is zero-GIL (aligned with mbt-objc2 0.9.1 / mbt-hermes H1):
 *   - wake / wake_raw / wake_raw_ptr only flip an atomic `pending` flag and
 *     PostMessageW(WM_APP) to the main-thread message-only HWND; they never
 *     touch the MoonBit heap or RC, so foreign threads need no GIL.
 *   - `on_wake` runs on the main/UI loop (waker WNDPROC or
 *     drain_main_dispatches) under win32_gil_enter, i.e. lock-free while
 *     g_gil_sources == 0.
 *   - the handler box is only incref'd/decref'd on MoonBit threads
 *     (create / close / finalize / dispatch); raw handles from foreign threads
 *     only drop the C-side atomic refcount (free() of the C state).
 * So creating a waker does NOT call win32_gil_source_acquire().
 */
void *win32_waker_create(void *box, win32_waker_invoke_fn invoke) {
  win32_waker_obj_t *obj = (win32_waker_obj_t *)moonbit_make_external_object(
      win32_waker_finalize, sizeof(win32_waker_obj_t));
  obj->state = NULL;
  if (box == NULL || invoke == NULL) {
    return obj;
  }
  win32_waker_state_t *st =
      (win32_waker_state_t *)calloc(1, sizeof(win32_waker_state_t));
  if (st == NULL) {
    return obj;
  }
  moonbit_incref(box);
  st->refcount = 2; /* 1 for MoonBit external obj, 1 for g_waker_list */
  st->active = 1;
  st->pending = 0;
  st->waker_id = (uint64_t)atomic_inc_i64(&g_waker_next_id);
  st->box = box;
  st->invoke = invoke;
#ifdef _WIN32
  win32_ensure_waker_hwnd();
#endif
  win32_waker_lock();
  st->next = g_waker_list;
  g_waker_list = st;
  obj->state = st;
  win32_waker_unlock();
  return obj;
}

uint64_t win32_waker_retain_raw(void *obj_p) {
  if (obj_p == NULL) {
    return 0;
  }
  win32_waker_state_t *st = NULL;
  win32_waker_lock();
  win32_waker_state_t *cur = ((win32_waker_obj_t *)obj_p)->state;
  if (cur != NULL && atomic_load_i32(&cur->active) != 0 &&
      win32_waker_state_try_retain(cur)) {
    st = cur;
  }
  win32_waker_unlock();
  return (uint64_t)(uintptr_t)st;
}

void win32_waker_wake_raw(uint64_t raw_state) {
  win32_waker_state_t *st = (win32_waker_state_t *)(uintptr_t)raw_state;
  win32_waker_wake_state(st);
}

void win32_waker_release_raw(uint64_t raw_state) {
  win32_waker_state_t *st = (win32_waker_state_t *)(uintptr_t)raw_state;
  win32_waker_state_release(st);
}

/* `void (*)(void *)` trampoline matching hermes `mbt_hermes_set_wakeup_raw`
 * (and similar pure-C wakeup hooks): `raw_state` is a handle retained with
 * win32_waker_retain_raw. Safe from any OS thread without the MoonBit GIL. */
void win32_waker_wake_raw_ptr(void *raw_state) {
  win32_waker_wake_state((win32_waker_state_t *)raw_state);
}

uint64_t win32_waker_wake_raw_fn_addr(void) {
  return (uint64_t)(uintptr_t)&win32_waker_wake_raw_ptr;
}

/* Tests: invoke a raw `void (*)(void *)` wakeup hook `times` times from a
 * fresh OS thread that never enters MoonBit / the GIL. */
typedef struct {
  void (*fn)(void *);
  void *ud;
  int32_t times;
} win32_test_raw_hook_t;

#ifdef _WIN32
static DWORD WINAPI win32_test_raw_hook_thread(LPVOID p) {
#else
static void *win32_test_raw_hook_thread(void *p) {
#endif
  win32_test_raw_hook_t *h = (win32_test_raw_hook_t *)p;
  for (int32_t i = 0; i < h->times; i++) {
    h->fn(h->ud);
  }
#ifdef _WIN32
  return 0;
#else
  return NULL;
#endif
}

int32_t win32_test_call_raw_hook_on_thread(
    uint64_t fn_addr, uint64_t user_data, int32_t times) {
  if (fn_addr == 0) return -1;
  win32_test_raw_hook_t h;
  h.fn = (void (*)(void *))(uintptr_t)fn_addr;
  h.ud = (void *)(uintptr_t)user_data;
  h.times = times;
#ifdef _WIN32
  HANDLE th = CreateThread(NULL, 0, win32_test_raw_hook_thread, &h, 0, NULL);
  if (th == NULL) return -1;
  WaitForSingleObject(th, INFINITE);
  CloseHandle(th);
#else
  pthread_t th;
  if (pthread_create(&th, NULL, win32_test_raw_hook_thread, &h) != 0) return -1;
  pthread_join(th, NULL);
#endif
  return 0;
}

void win32_waker_wake(void *obj_p) {
  if (obj_p == NULL) {
    return;
  }
  win32_waker_state_t *st = NULL;
  win32_waker_lock();
  win32_waker_state_t *cur = ((win32_waker_obj_t *)obj_p)->state;
  if (cur != NULL && win32_waker_state_try_retain(cur)) {
    st = cur;
  }
  win32_waker_unlock();
  if (st != NULL) {
    win32_waker_wake_state(st);
    win32_waker_state_release(st);
  }
}

int32_t win32_waker_is_active(void *obj_p) {
  if (obj_p == NULL) {
    return 0;
  }
  win32_waker_lock();
  win32_waker_state_t *st = ((win32_waker_obj_t *)obj_p)->state;
  int32_t active = (st != NULL && atomic_load_i32(&st->active) != 0) ? 1 : 0;
  win32_waker_unlock();
  return active;
}

void win32_waker_close(void *obj_p) {
  if (obj_p == NULL) {
    return;
  }
  win32_waker_obj_t *obj = (win32_waker_obj_t *)obj_p;
  win32_waker_lock();
  win32_waker_state_t *st = obj->state;
  obj->state = NULL;
  win32_waker_unlock();
  if (st != NULL) {
    (void)win32_waker_deactivate_state(st);
    win32_waker_state_release(st);
  }
}

int32_t win32_waker_drain_pending(void) {
  win32_drain_deferred_releases();
#ifdef _WIN32
  win32_ensure_waker_hwnd();
#endif
  int32_t dispatched = 0;
  while (1) {
    win32_waker_state_t *batch[64];
    int32_t n = 0;
    win32_waker_lock();
    win32_waker_state_t *cur = g_waker_list;
    while (cur != NULL && n < 64) {
      if (atomic_load_i32(&cur->active) != 0 &&
          atomic_load_i32(&cur->pending) != 0 &&
          win32_waker_state_try_retain(cur)) {
        batch[n++] = cur;
      }
      cur = cur->next;
    }
    win32_waker_unlock();
    if (n == 0) {
      break;
    }
    int32_t any = 0;
    for (int32_t i = 0; i < n; i++) {
      if (atomic_load_i32(&batch[i]->active) != 0 &&
          atomic_load_i32(&batch[i]->pending) != 0) {
        win32_waker_dispatch_state(batch[i]);
        dispatched += 1;
        any = 1;
      }
      win32_waker_state_release(batch[i]);
    }
    if (!any) {
      break;
    }
  }
  return dispatched;
}

uint64_t win32_runtime_instance_id(void) {
  return (uint64_t)(uintptr_t)(const void *)&win32_gil_enter;
}

void win32_exit_process(int32_t code) {
#ifdef _WIN32
  ExitProcess((UINT)code);
#else
  exit((int)code);
#endif
}