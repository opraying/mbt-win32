// Native WinRT completion handler (Win32Runtime AsyncOperation::wait and the
// WinRT package's await_async).
//
// One C object implements every completion delegate shape we need:
//   AsyncOperationCompletedHandler<T>  : Invoke(IAsyncOperation<T>*, AsyncStatus)
//   AsyncActionCompletedHandler        : Invoke(IAsyncAction*, AsyncStatus)
//   (and the *WithProgress variants, which share the same Invoke ABI)
// The delegate IID is supplied at creation time (computed by MoonBit via
// Win32Runtime.winrt_parameterized_iid), so QueryInterface answers for it plus
// IUnknown and IAgileObject (the handler is free-threaded).
//
// GIL discipline: Invoke runs on a WinRT/thread-pool thread and never enters
// MoonBit -- it only records the status and signals a kernel event -- so it
// takes no GIL. The MoonBit side waits in win32_winrt_handler_wait, which
// releases the GIL around WaitForSingleObject so other MoonBit threads (and
// any GIL-entering callbacks) keep running.
//
// On non-Windows hosts the event is replaced by the status flag alone (no
// blocking wait), which is enough for host unit tests of the COM lifecycle.

#include "win32_target.generated.h" /* windows-target.toml floor; before <windows.h> */
#include <moonbit.h>
#include <stdint.h>
#include <stdlib.h>
#include <stddef.h>
#include <string.h>
#ifndef _WIN32
#include <pthread.h>
#include <time.h>
#include <fcntl.h>
#include <unistd.h>
#endif

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#define WINRT_CALL __stdcall
#else
#define WINRT_CALL
#endif

// Defined in runtime.c (same package).
int32_t win32_gil_release(void);
void win32_gil_restore(int32_t token);
void win32_drain_deferred_releases(void);

#define WINRT_S_OK ((int32_t)0)
#define WINRT_E_NOINTERFACE ((int32_t)0x80004002u)
#define WINRT_E_POINTER ((int32_t)0x80004003u)

typedef struct winrt_handler {
  const void *const *vtbl;
  volatile long refs;
  volatile long status; /* -1 until Invoke runs */
  uint8_t iid[16];
#ifdef _WIN32
  HANDLE event;
#endif
  /* 0: completion handler (Invoke(op, AsyncStatus)); 1: progress handler
   * (Invoke(op, P) with an integer P <= 8 bytes, stored in progress). */
  int32_t mode;
  volatile long long progress;
  volatile long progress_seq;
  /* Optional waker (Win32Async): Invoke signals it after recording. */
  struct winrt_waker *volatile waker;
} winrt_handler;

static volatile long g_live_handlers = 0;

static long atomic_inc(volatile long *p) {
#ifdef _WIN32
  return InterlockedIncrement(p);
#else
  return __atomic_add_fetch(p, 1, __ATOMIC_SEQ_CST);
#endif
}

static long atomic_dec(volatile long *p) {
#ifdef _WIN32
  return InterlockedDecrement(p);
#else
  return __atomic_sub_fetch(p, 1, __ATOMIC_SEQ_CST);
#endif
}

static void atomic_store(volatile long *p, long v) {
#ifdef _WIN32
  InterlockedExchange(p, v);
#else
  __atomic_store_n(p, v, __ATOMIC_SEQ_CST);
#endif
}

static long atomic_load(volatile long *p) {
#ifdef _WIN32
  return InterlockedCompareExchange(p, 0, 0);
#else
  return __atomic_load_n(p, __ATOMIC_SEQ_CST);
#endif
}

/* {00000000-0000-0000-C000-000000000046} */
static const uint8_t k_iid_iunknown[16] = {0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
                                           0xC0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x46};
/* IAgileObject {94ea2b94-e9cc-49e0-c0ff-ee64ca8f5b90} */
static const uint8_t k_iid_iagile[16] = {0x94, 0x2b, 0xea, 0x94, 0xcc, 0xe9, 0xe0, 0x49,
                                         0xc0, 0xff, 0xee, 0x64, 0xca, 0x8f, 0x5b, 0x90};

static uint32_t WINRT_CALL handler_addref(void *self) {
  return (uint32_t)atomic_inc(&((winrt_handler *)self)->refs);
}

static long atomic_cas(volatile long *p, long expected, long desired) {
#ifdef _WIN32
  return InterlockedCompareExchange(p, desired, expected);
#else
  long e = expected;
  __atomic_compare_exchange_n(p, &e, desired, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST);
  return e;
#endif
}

/* ------------------------------------------------------------------------
 * Waker: wakes a moonbitlang/core/async task (Win32Async) from any thread
 * without the GIL. It owns the write end of a private OS pipe whose read end
 * the task wraps in @raw_fd.RawFdStream (POSIX: nonblocking, polled by the
 * event loop; Windows: a synchronous anonymous pipe read on the loop's worker
 * threads). Signals write one byte; `pending` coalesces them until the reader
 * re-arms, so the pipe never fills. `close` (under `lock`) closes the write
 * end at once: a reader blocked on it sees EOF, and late signals from handlers
 * that still hold a reference write nothing (POSIX would raise SIGPIPE).
 * ---------------------------------------------------------------------- */
typedef struct winrt_waker {
  volatile long refs;
  volatile long pending;
  volatile long closed;
  volatile long lock;
  uint64_t wfd;
} winrt_waker;

static volatile long g_live_wakers = 0;

static void waker_lock(winrt_waker *w) {
  while (atomic_cas(&w->lock, 0, 1) != 0) {
#ifdef _WIN32
    YieldProcessor();
#endif
  }
}

static void waker_unlock(winrt_waker *w) { atomic_store(&w->lock, 0); }

static void close_fd_bits(uint64_t fd) {
#ifdef _WIN32
  CloseHandle((HANDLE)(uintptr_t)fd);
#else
  close((int)fd);
#endif
}

static void waker_signal(winrt_waker *w) {
  if (w == NULL || atomic_cas(&w->pending, 0, 1) != 0) {
    return;
  }
  waker_lock(w);
  if (!atomic_load(&w->closed)) {
    uint8_t b = 1;
#ifdef _WIN32
    DWORD n = 0;
    WriteFile((HANDLE)(uintptr_t)w->wfd, &b, 1, &n, NULL);
#else
    ssize_t r = write((int)w->wfd, &b, 1);
    (void)r;
#endif
  }
  waker_unlock(w);
}

static void waker_release(winrt_waker *w) {
  if (w == NULL || atomic_dec(&w->refs) != 0) {
    return;
  }
  free(w);
  atomic_dec(&g_live_wakers);
}

/* New waker (+1) with a fresh pipe; *read_fd receives the read end (owned by
 * the caller). 0 on failure. */
uint64_t win32_winrt_waker_new(moonbit_bytes_t read_fd_out8) {
  if (read_fd_out8 == NULL || Moonbit_array_length(read_fd_out8) < 8) {
    return 0;
  }
  winrt_waker *w = (winrt_waker *)calloc(1, sizeof(winrt_waker));
  if (w == NULL) {
    return 0;
  }
  uint64_t rfd = 0;
#ifdef _WIN32
  HANDLE r = NULL, wr = NULL;
  if (!CreatePipe(&r, &wr, NULL, 64)) {
    free(w);
    return 0;
  }
  rfd = (uint64_t)(uintptr_t)r;
  w->wfd = (uint64_t)(uintptr_t)wr;
#else
  int fds[2];
  if (pipe(fds) != 0) {
    free(w);
    return 0;
  }
  fcntl(fds[0], F_SETFL, fcntl(fds[0], F_GETFL) | O_NONBLOCK);
  fcntl(fds[1], F_SETFL, fcntl(fds[1], F_GETFL) | O_NONBLOCK);
  fcntl(fds[0], F_SETFD, FD_CLOEXEC);
  fcntl(fds[1], F_SETFD, FD_CLOEXEC);
  rfd = (uint64_t)fds[0];
  w->wfd = (uint64_t)fds[1];
#endif
  memcpy(read_fd_out8, &rfd, 8);
  w->refs = 1;
  atomic_inc(&g_live_wakers);
  return (uint64_t)(uintptr_t)w;
}

/* External-object wrapper for AsyncWaker so dropping an unclosed AsyncWaker
 * closes its pipe write end and releases its reference via Perceus GC. */
typedef struct {
  winrt_waker *waker;
} win32_winrt_waker_obj_t;

static void waker_close_inner(winrt_waker *w) {
  if (w == NULL) {
    return;
  }
  waker_lock(w);
  if (!atomic_load(&w->closed)) {
    atomic_store(&w->closed, 1);
    close_fd_bits(w->wfd);
  }
  waker_unlock(w);
  waker_release(w);
}

static void win32_winrt_waker_obj_finalize(void *p) {
  if (p == NULL) return;
  win32_winrt_waker_obj_t *obj = (win32_winrt_waker_obj_t *)p;
  winrt_waker *w = obj->waker;
  obj->waker = NULL;
  if (w != NULL) {
    waker_close_inner(w);
  }
}

void *win32_winrt_waker_obj_new(moonbit_bytes_t read_fd_out8) {
  win32_winrt_waker_obj_t *obj =
      (win32_winrt_waker_obj_t *)moonbit_make_external_object(
          win32_winrt_waker_obj_finalize, sizeof(win32_winrt_waker_obj_t));
  obj->waker = (winrt_waker *)(uintptr_t)win32_winrt_waker_new(read_fd_out8);
  return obj;
}

int32_t win32_winrt_waker_obj_is_valid(void *obj_p) {
  if (obj_p == NULL) return 0;
  return ((win32_winrt_waker_obj_t *)obj_p)->waker != NULL ? 1 : 0;
}

void win32_winrt_waker_obj_rearm(void *obj_p) {
  if (obj_p == NULL) return;
  winrt_waker *w = ((win32_winrt_waker_obj_t *)obj_p)->waker;
  if (w != NULL) {
    atomic_store(&w->pending, 0);
  }
}

void win32_winrt_waker_obj_signal(void *obj_p) {
  if (obj_p == NULL) return;
  winrt_waker *w = ((win32_winrt_waker_obj_t *)obj_p)->waker;
  if (w != NULL) {
    waker_signal(w);
  }
}

void win32_winrt_waker_obj_close(void *obj_p) {
  if (obj_p == NULL) return;
  win32_winrt_waker_obj_t *obj = (win32_winrt_waker_obj_t *)obj_p;
  winrt_waker *w = obj->waker;
  obj->waker = NULL;
  if (w != NULL) {
    waker_close_inner(w);
  }
}

int32_t win32_winrt_handler_set_waker(uint64_t raw, uint64_t waker);

int32_t win32_winrt_handler_set_waker_obj(uint64_t raw, void *obj_p) {
  if (obj_p == NULL) return 0;
  winrt_waker *w = ((win32_winrt_waker_obj_t *)obj_p)->waker;
  if (w == NULL) return 0;
  return win32_winrt_handler_set_waker(raw, (uint64_t)(uintptr_t)w);
}

/* Descriptor bits as moonbitlang/core/async's `@types.Fd` (`HANDLE` pointer on
 * Windows; `int32_t` fd on POSIX `v0.10.22+`). Win32Async only. */
#ifdef _WIN32
void *win32_async_fd_from_bits(uint64_t bits) { return (void *)(uintptr_t)bits; }
#else
int32_t win32_async_fd_from_bits(uint64_t bits) { return (int32_t)bits; }
#endif

/* Close a raw descriptor (a read end never handed to @raw_fd). */
void win32_winrt_close_fd_bits(uint64_t fd) { close_fd_bits(fd); }

/* Reader consumed the byte: allow the next signal to write. */
void win32_winrt_waker_rearm(uint64_t raw) {
  winrt_waker *w = (winrt_waker *)(uintptr_t)raw;
  if (w != NULL) {
    atomic_store(&w->pending, 0);
  }
}

/* Signal the waker directly (used by W6 dispatch_main wakeup). */
void win32_winrt_waker_signal(uint64_t raw) {
  waker_signal((winrt_waker *)(uintptr_t)raw);
}

/* Close the write end (the reader sees EOF; later signals are dropped) and
 * drop the caller's reference. */
void win32_winrt_waker_close(uint64_t raw) {
  winrt_waker *w = (winrt_waker *)(uintptr_t)raw;
  if (w == NULL) {
    return;
  }
  waker_lock(w);
  if (!atomic_load(&w->closed)) {
    atomic_store(&w->closed, 1);
    close_fd_bits(w->wfd);
  }
  waker_unlock(w);
  waker_release(w);
}

int64_t win32_winrt_live_wakers(void) {
  return (int64_t)atomic_load(&g_live_wakers);
}

static winrt_waker *handler_waker(winrt_handler *h) {
#ifdef _WIN32
  return (winrt_waker *)InterlockedCompareExchangePointer((void *volatile *)&h->waker, NULL, NULL);
#else
  return __atomic_load_n(&h->waker, __ATOMIC_SEQ_CST);
#endif
}

static uint32_t WINRT_CALL handler_release(void *self) {
  winrt_handler *h = (winrt_handler *)self;
  long n = atomic_dec(&h->refs);
  if (n == 0) {
#ifdef _WIN32
    if (h->event != NULL) {
      CloseHandle(h->event);
    }
#endif
    waker_release(handler_waker(h));
    free(h);
    atomic_dec(&g_live_handlers);
  }
  return (uint32_t)n;
}

static int32_t WINRT_CALL handler_qi(void *self, const uint8_t *iid, void **out) {
  winrt_handler *h = (winrt_handler *)self;
  if (out == NULL) {
    return WINRT_E_POINTER;
  }
  if (iid != NULL && (memcmp(iid, h->iid, 16) == 0 || memcmp(iid, k_iid_iunknown, 16) == 0 ||
                      memcmp(iid, k_iid_iagile, 16) == 0)) {
    handler_addref(self);
    *out = self;
    return WINRT_S_OK;
  }
  *out = NULL;
  return WINRT_E_NOINTERFACE;
}

/* Completion: Invoke(op, AsyncStatus) -- status arrives in the second
 * integer register. Progress (mode 1): Invoke(op, P) with P an integer of
 * at most 8 bytes, read from the same register as a 64-bit value. */
static int32_t WINRT_CALL handler_invoke(void *self, void *async_info, uint64_t arg) {
  winrt_handler *h = (winrt_handler *)self;
  (void)async_info;
  if (h->mode == 1) {
#ifdef _WIN32
    InterlockedExchange64(&h->progress, (LONG64)arg);
#else
    __atomic_store_n(&h->progress, (long long)arg, __ATOMIC_SEQ_CST);
#endif
    atomic_inc(&h->progress_seq);
  } else {
    atomic_store(&h->status, (long)(int32_t)(uint32_t)arg);
#ifdef _WIN32
    SetEvent(h->event);
#endif
  }
  waker_signal(handler_waker(h));
  return WINRT_S_OK;
}

static const void *const k_handler_vtbl[4] = {
    (const void *)handler_qi,
    (const void *)handler_addref,
    (const void *)handler_release,
    (const void *)handler_invoke,
};

/* New handler (+1 reference) answering QueryInterface for iid16; 0 on
 * failure (GetLastError holds the reason on Windows). */
uint64_t win32_winrt_handler_new(moonbit_bytes_t iid16) {
  if (iid16 == NULL || Moonbit_array_length(iid16) < 16) {
#ifdef _WIN32
    SetLastError(ERROR_INVALID_PARAMETER);
#endif
    return 0;
  }
  winrt_handler *h = (winrt_handler *)calloc(1, sizeof(winrt_handler));
  if (h == NULL) {
#ifdef _WIN32
    SetLastError(ERROR_NOT_ENOUGH_MEMORY);
#endif
    return 0;
  }
  h->vtbl = k_handler_vtbl;
  h->refs = 1;
  h->status = -1;
  memcpy(h->iid, iid16, 16);
#ifdef _WIN32
  h->event = CreateEventW(NULL, TRUE, FALSE, NULL);
  if (h->event == NULL) {
    free(h);
    return 0;
  }
#endif
  atomic_inc(&g_live_handlers);
  return (uint64_t)(uintptr_t)h;
}

/* Status recorded by Invoke, or -1 if not yet invoked. */
int32_t win32_winrt_handler_status(uint64_t raw) {
  winrt_handler *h = (winrt_handler *)(uintptr_t)raw;
  if (h == NULL) {
    return -1;
  }
  return (int32_t)atomic_load(&h->status);
}

/* Wait (GIL released) for Invoke. Returns the AsyncStatus passed to Invoke,
 * -1 on timeout, -2 if the wait itself failed. */
int32_t win32_winrt_handler_wait(uint64_t raw, uint32_t timeout_ms) {
  winrt_handler *h = (winrt_handler *)(uintptr_t)raw;
  if (h == NULL) {
    return -2;
  }
  handler_addref(h);
#ifdef _WIN32
  HANDLE ev = h->event;
  int32_t tok = win32_gil_release();
  DWORD r = WaitForSingleObject(ev, (DWORD)timeout_ms);
  DWORD err = GetLastError();
  win32_gil_restore(tok);
  if (r == WAIT_TIMEOUT) {
    handler_release(h);
    SetLastError(err);
    return -1;
  }
  if (r != WAIT_OBJECT_0) {
    handler_release(h);
    SetLastError(err);
    return -2;
  }
  int32_t st = (int32_t)atomic_load(&h->status);
  handler_release(h);
  SetLastError(err);
  return st;
#else
  (void)timeout_ms;
  int32_t st = (int32_t)atomic_load(&h->status);
  handler_release(h);
  return st;
#endif
}

/* Attach a waker (the handler takes a reference). Signals at once when the
 * completion already ran. Returns 0 if the handler already has one. */
int32_t win32_winrt_handler_set_waker(uint64_t raw, uint64_t waker) {
  winrt_handler *h = (winrt_handler *)(uintptr_t)raw;
  winrt_waker *w = (winrt_waker *)(uintptr_t)waker;
  if (h == NULL || w == NULL) {
    return 0;
  }
  atomic_inc(&w->refs);
#ifdef _WIN32
  void *prev = InterlockedCompareExchangePointer((void *volatile *)&h->waker, w, NULL);
#else
  winrt_waker *prev = NULL;
  __atomic_compare_exchange_n(&h->waker, &prev, w, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST);
#endif
  if (prev != NULL) {
    waker_release(w);
    return 0;
  }
  if (h->mode == 0 && atomic_load(&h->status) != -1) {
    waker_signal(w);
  }
  return 1;
}

/* New progress handler (+1): Invoke(op, P) records P (integer, <= 8 bytes). */
uint64_t win32_winrt_progress_handler_new(moonbit_bytes_t iid16) {
  uint64_t raw = win32_winrt_handler_new(iid16);
  if (raw != 0) {
    ((winrt_handler *)(uintptr_t)raw)->mode = 1;
  }
  return raw;
}

/* Progress reports seen so far (a counter; 0 = none yet). */
int32_t win32_winrt_progress_seq(uint64_t raw) {
  winrt_handler *h = (winrt_handler *)(uintptr_t)raw;
  return h == NULL ? 0 : (int32_t)atomic_load(&h->progress_seq);
}

/* Latest progress value (raw 64-bit register contents). */
uint64_t win32_winrt_progress_value(uint64_t raw) {
  winrt_handler *h = (winrt_handler *)(uintptr_t)raw;
  if (h == NULL) {
    return 0;
  }
#ifdef _WIN32
  return (uint64_t)InterlockedCompareExchange64(&h->progress, 0, 0);
#else
  return (uint64_t)__atomic_load_n(&h->progress, __ATOMIC_SEQ_CST);
#endif
}

int64_t win32_winrt_live_handlers(void) {
  win32_drain_deferred_releases();
  return (int64_t)atomic_load(&g_live_handlers);
}
/* Sleep with the GIL released (AsyncOperation::wait_poll). */
void win32_winrt_sleep_gil_released(uint32_t ms) {
  int32_t tok = win32_gil_release();
#ifdef _WIN32
  Sleep((DWORD)ms);
#else
  struct timespec ts;
  ts.tv_sec = (time_t)(ms / 1000u);
  ts.tv_nsec = (long)(ms % 1000u) * 1000000L;
  nanosleep(&ts, NULL);
#endif
  win32_gil_restore(tok);
}
/* ------------------------------------------------------------------------
 * Test double: a fake IAsyncOperation<UInt64> (+ IAsyncInfo) for unit tests
 * of AsyncOperation (wait / on_completed / cancel / errors / leaks) without
 * real WinRT. Slots: op 6 put_Completed, 7 get_Completed, 8 GetResults;
 * IAsyncInfo 6 get_Id, 7 get_Status, 8 get_ErrorCode, 9 Cancel, 10 Close.
 * The completion handler is invoked once (on the completing thread) and then
 * released, like real WinRT operations.
 * ---------------------------------------------------------------------- */

#ifdef _WIN32
typedef CRITICAL_SECTION fake_mutex_t;
static inline void fake_mu_init(fake_mutex_t *m) { InitializeCriticalSection(m); }
static inline void fake_mu_destroy(fake_mutex_t *m) { DeleteCriticalSection(m); }
static inline void fake_mu_lock(fake_mutex_t *m) { EnterCriticalSection(m); }
static inline void fake_mu_unlock(fake_mutex_t *m) { LeaveCriticalSection(m); }
#else
typedef pthread_mutex_t fake_mutex_t;
static inline void fake_mu_init(fake_mutex_t *m) { pthread_mutex_init(m, NULL); }
static inline void fake_mu_destroy(fake_mutex_t *m) { pthread_mutex_destroy(m); }
static inline void fake_mu_lock(fake_mutex_t *m) { pthread_mutex_lock(m); }
static inline void fake_mu_unlock(fake_mutex_t *m) { pthread_mutex_unlock(m); }
#endif

typedef struct fake_async {
  const void *const *vtbl_op;
  const void *const *vtbl_info;
  fake_mutex_t mu;
  volatile long refs;
  volatile long status;
  volatile long error;
  uint64_t result;
  void *handler;
  volatile long fired;
  int32_t is_action; /* IAsyncAction shape: GetResults(this) only */
  void *progress_handler; /* WithProgress shape only */
} fake_async;

static volatile long g_live_fake_async = 0;

/* {00000036-0000-0000-C000-000000000046} */
static const uint8_t k_iid_iasyncinfo[16] = {0x36, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
                                             0xC0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x46};

static fake_async *fake_from_info(void *self) {
  return (fake_async *)((uint8_t *)self - offsetof(fake_async, vtbl_info));
}

static uint32_t WINRT_CALL fake_addref(void *self) {
  return (uint32_t)atomic_inc(&((fake_async *)self)->refs);
}

static uint32_t WINRT_CALL fake_release(void *self) {
  fake_async *f = (fake_async *)self;
  long n = atomic_dec(&f->refs);
  if (n == 0) {
    void *h = f->handler;
    void *ph = f->progress_handler;
    f->handler = NULL;
    f->progress_handler = NULL;
    typedef uint32_t(WINRT_CALL * rel_fn)(void *);
    if (h != NULL) {
      ((rel_fn)(*(void ***)h)[2])(h);
    }
    if (ph != NULL) {
      ((rel_fn)(*(void ***)ph)[2])(ph);
    }
    fake_mu_destroy(&f->mu);
    free(f);
    atomic_dec(&g_live_fake_async);
  }
  return (uint32_t)n;
}

static int32_t WINRT_CALL fake_qi(void *self, const uint8_t *iid, void **out) {
  fake_async *f = (fake_async *)self;
  if (out == NULL) {
    return WINRT_E_POINTER;
  }
  if (iid != NULL && memcmp(iid, k_iid_iasyncinfo, 16) == 0) {
    fake_addref(f);
    *out = &f->vtbl_info;
    return WINRT_S_OK;
  }
  fake_addref(f);
  *out = f;
  return WINRT_S_OK;
}

static int32_t WINRT_CALL fake_stub(void *self) {
  (void)self;
  return (int32_t)0x80004001u; /* E_NOTIMPL */
}

/* Fire the stored handler once if the operation is terminal. */
static void fake_fire(fake_async *f) {
  void *h = NULL;
  int32_t st = 0;
  fake_mu_lock(&f->mu);
  if (f->handler != NULL && f->status != 0 && f->fired == 0) {
    f->fired = 1;
    h = f->handler;
    f->handler = NULL;
    st = (int32_t)f->status;
  }
  fake_mu_unlock(&f->mu);
  if (h != NULL) {
    typedef int32_t(WINRT_CALL * invoke_fn)(void *, void *, int32_t);
    typedef uint32_t(WINRT_CALL * rel_fn)(void *);
    ((invoke_fn)(*(void ***)h)[3])(h, f, st);
    ((rel_fn)(*(void ***)h)[2])(h);
  }
}

static int32_t WINRT_CALL fake_put_completed(void *self, void *handler) {
  fake_async *f = (fake_async *)self;
  fake_mu_lock(&f->mu);
  if (f->handler != NULL || f->fired != 0) {
    fake_mu_unlock(&f->mu);
    return (int32_t)0x80000018u; /* E_ILLEGAL_DELEGATE_ASSIGNMENT */
  }
  if (handler != NULL) {
    typedef uint32_t(WINRT_CALL * addref_fn)(void *);
    ((addref_fn)(*(void ***)handler)[1])(handler);
  }
  f->handler = handler;
  fake_mu_unlock(&f->mu);
  fake_fire(f);
  return WINRT_S_OK;
}

static int32_t WINRT_CALL fake_get_results(void *self, uint64_t *out) {
  fake_async *f = (fake_async *)self;
  fake_mu_lock(&f->mu);
  long st = f->status;
  uint64_t res = f->result;
  int32_t err = (int32_t)f->error;
  fake_mu_unlock(&f->mu);
  if (st == 1) {
    if (!f->is_action && out != NULL) {
      *out = res;
    }
    return WINRT_S_OK;
  }
  if (st == 3) {
    return err;
  }
  return (int32_t)0x8000000Eu; /* E_ILLEGAL_METHOD_CALL */
}

static int32_t WINRT_CALL finfo_qi(void *self, const uint8_t *iid, void **out) {
  return fake_qi(fake_from_info(self), iid, out);
}
static uint32_t WINRT_CALL finfo_addref(void *self) { return fake_addref(fake_from_info(self)); }
static uint32_t WINRT_CALL finfo_release(void *self) { return fake_release(fake_from_info(self)); }
static int32_t WINRT_CALL finfo_id(void *self, uint32_t *out) {
  (void)self;
  *out = 7u;
  return WINRT_S_OK;
}
static int32_t WINRT_CALL finfo_status(void *self, int32_t *out) {
  fake_async *f = fake_from_info(self);
  fake_mu_lock(&f->mu);
  *out = (int32_t)f->status;
  fake_mu_unlock(&f->mu);
  return WINRT_S_OK;
}
static int32_t WINRT_CALL finfo_error(void *self, int32_t *out) {
  fake_async *f = fake_from_info(self);
  fake_mu_lock(&f->mu);
  *out = (int32_t)f->error;
  fake_mu_unlock(&f->mu);
  return WINRT_S_OK;
}
static int32_t WINRT_CALL finfo_cancel(void *self) {
  fake_async *f = fake_from_info(self);
  int changed = 0;
  fake_mu_lock(&f->mu);
  if (f->status == 0) {
    f->status = 2;
    changed = 1;
  }
  fake_mu_unlock(&f->mu);
  if (changed) {
    fake_fire(f);
  }
  return WINRT_S_OK;
}

static const void *const k_fake_op_vtbl[9] = {
    (const void *)fake_qi,  (const void *)fake_addref,        (const void *)fake_release,
    (const void *)fake_stub, (const void *)fake_stub,         (const void *)fake_stub,
    (const void *)fake_put_completed, (const void *)fake_stub, (const void *)fake_get_results,
};

static int32_t WINRT_CALL fake_put_progress(void *self, void *handler) {
  fake_async *f = (fake_async *)self;
  typedef uint32_t(WINRT_CALL * ref_fn)(void *);
  if (handler != NULL) {
    ((ref_fn)(*(void ***)handler)[1])(handler);
  }
  fake_mu_lock(&f->mu);
  void *old = f->progress_handler;
  f->progress_handler = handler;
  fake_mu_unlock(&f->mu);
  if (old != NULL) {
    ((ref_fn)(*(void ***)old)[2])(old);
  }
  return WINRT_S_OK;
}

/* IAsyncOperationWithProgress<UInt64, UInt64> shape: 6 put_Progress,
 * 7 get_Progress, 8 put_Completed, 9 get_Completed, 10 GetResults. */
static const void *const k_fake_op_progress_vtbl[11] = {
    (const void *)fake_qi,           (const void *)fake_addref,       (const void *)fake_release,
    (const void *)fake_stub,         (const void *)fake_stub,         (const void *)fake_stub,
    (const void *)fake_put_progress, (const void *)fake_stub,         (const void *)fake_put_completed,
    (const void *)fake_stub,         (const void *)fake_get_results,
};

static const void *const k_fake_info_vtbl[11] = {
    (const void *)finfo_qi,     (const void *)finfo_addref, (const void *)finfo_release,
    (const void *)fake_stub,    (const void *)fake_stub,    (const void *)fake_stub,
    (const void *)finfo_id,     (const void *)finfo_status, (const void *)finfo_error,
    (const void *)finfo_cancel, (const void *)fake_stub,
};

/* New fake operation (+1) in `status` (0 Started, 1 Completed, 3 Error;
 * | 0x100 for the IAsyncAction shape, | 0x200 for the WithProgress shape). */
uint64_t win32_test_fake_async_new(int32_t status, int32_t error, uint64_t result) {
  int32_t is_action = (status & 0x100) != 0;
  int32_t with_progress = (status & 0x200) != 0;
  status &= 0xff;
  fake_async *f = (fake_async *)calloc(1, sizeof(fake_async));
  if (f == NULL) {
    return 0;
  }
  f->vtbl_op = with_progress ? k_fake_op_progress_vtbl : k_fake_op_vtbl;
  f->vtbl_info = k_fake_info_vtbl;
  fake_mu_init(&f->mu);
  f->refs = 1;
  f->status = status;
  f->error = error;
  f->result = result;
  f->is_action = is_action;
  atomic_inc(&g_live_fake_async);
  return (uint64_t)(uintptr_t)f;
}

typedef struct fake_done {
  fake_async *f;
  int32_t status;
  int32_t error;
  uint64_t result;
  uint32_t delay_ms;
  uint32_t progress_count;
} fake_done;

static void fake_sleep_ms(uint32_t ms) {
#ifdef _WIN32
  Sleep(ms);
#else
  struct timespec ts;
  ts.tv_sec = (time_t)(ms / 1000u);
  ts.tv_nsec = (long)(ms % 1000u) * 1000000L;
  nanosleep(&ts, NULL);
#endif
}

static void fake_complete_now(fake_done *d) {
  fake_async *f = d->f;
  typedef uint32_t(WINRT_CALL * ref_fn)(void *);
  for (uint32_t i = 1; i <= d->progress_count; i++) {
    fake_mu_lock(&f->mu);
    void *ph = f->progress_handler;
    if (ph != NULL) {
      ((ref_fn)(*(void ***)ph)[1])(ph);
    }
    fake_mu_unlock(&f->mu);
    if (ph != NULL) {
      typedef int32_t(WINRT_CALL * pinvoke_fn)(void *, void *, uint64_t);
      ((pinvoke_fn)(*(void ***)ph)[3])(ph, f, (uint64_t)i * 10u);
      ((ref_fn)(*(void ***)ph)[2])(ph);
    }
    if (d->delay_ms != 0) {
      fake_sleep_ms(d->delay_ms);
    }
  }
  int should_fire = 0;
  fake_mu_lock(&f->mu);
  if (f->status == 0) {
    f->result = d->result;
    f->error = d->error;
    f->status = d->status;
    should_fire = 1;
  }
  fake_mu_unlock(&f->mu);
  if (should_fire) {
    fake_fire(f);
  }
  fake_release(f);
  free(d);
}

#ifdef _WIN32
static DWORD WINAPI fake_done_thread(LPVOID p) {
  fake_done *d = (fake_done *)p;
  fake_sleep_ms(d->delay_ms);
  fake_complete_now(d);
  return 0;
}
#else
static void *fake_done_thread(void *p) {
  fake_done *d = (fake_done *)p;
  fake_sleep_ms(d->delay_ms);
  fake_complete_now(d);
  return NULL;
}
#endif

/* Finish a Started fake with `status` (1 Completed, 3 Error): on the calling
 * thread when delay_ms == 0 (never blocks), else on a new OS thread after
 * delay_ms (exercising cross-thread completion). Returns 1 on success. */
static int32_t fake_complete_impl(uint64_t raw, int32_t status, int32_t error, uint64_t result,
                                  uint32_t delay_ms, uint32_t progress_count);

int32_t win32_test_fake_async_complete(uint64_t raw, int32_t status, int32_t error,
                                       uint64_t result, uint32_t delay_ms) {
  return fake_complete_impl(raw, status, error, result, delay_ms, 0);
}

/* Like win32_test_fake_async_complete, first reporting progress 10, 20, ...
 * (`count` reports, `delay_ms` apart) on the completing thread. */
int32_t win32_test_fake_async_progress_complete(uint64_t raw, uint32_t count, int32_t status,
                                                int32_t error, uint64_t result,
                                                uint32_t delay_ms) {
  return fake_complete_impl(raw, status, error, result, delay_ms, count);
}

static int32_t fake_complete_impl(uint64_t raw, int32_t status, int32_t error, uint64_t result,
                                  uint32_t delay_ms, uint32_t progress_count) {
  fake_async *f = (fake_async *)(uintptr_t)raw;
  fake_done *d = (fake_done *)calloc(1, sizeof(fake_done));
  if (f == NULL || d == NULL) {
    free(d);
    return 0;
  }
  fake_addref(f);
  d->f = f;
  d->status = status;
  d->error = error;
  d->result = result;
  d->delay_ms = delay_ms;
  d->progress_count = progress_count;
  if (delay_ms == 0) {
    fake_complete_now(d);
    return 1;
  }
#ifdef _WIN32
  HANDLE t = CreateThread(NULL, 0, fake_done_thread, d, 0, NULL);
  if (t == NULL) {
    fake_release(f);
    free(d);
    return 0;
  }
  CloseHandle(t);
#else
  pthread_t t;
  if (pthread_create(&t, NULL, fake_done_thread, d) != 0) {
    fake_release(f);
    free(d);
    return 0;
  }
  pthread_detach(t);
#endif
  return 1;
}

int64_t win32_test_fake_async_live(void) {
  return (int64_t)atomic_load(&g_live_fake_async);
}