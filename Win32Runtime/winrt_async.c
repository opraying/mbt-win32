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

#include <moonbit.h>
#include <stdint.h>
#include <stdlib.h>
#include <stddef.h>
#include <string.h>
#ifndef _WIN32
#include <pthread.h>
#include <time.h>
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

static uint32_t WINRT_CALL handler_release(void *self) {
  winrt_handler *h = (winrt_handler *)self;
  long n = atomic_dec(&h->refs);
  if (n == 0) {
#ifdef _WIN32
    if (h->event != NULL) {
      CloseHandle(h->event);
    }
#endif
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

static int32_t WINRT_CALL handler_invoke(void *self, void *async_info, int32_t status) {
  winrt_handler *h = (winrt_handler *)self;
  (void)async_info;
  atomic_store(&h->status, (long)status);
#ifdef _WIN32
  SetEvent(h->event);
#endif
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
MOONBIT_FFI_EXPORT
uint64_t win32_winrt_handler_new(moonbit_bytes_t iid16) {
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
MOONBIT_FFI_EXPORT
int32_t win32_winrt_handler_status(uint64_t raw) {
  winrt_handler *h = (winrt_handler *)(uintptr_t)raw;
  if (h == NULL) {
    return -1;
  }
  return (int32_t)atomic_load(&h->status);
}

/* Wait (GIL released) for Invoke. Returns the AsyncStatus passed to Invoke,
 * -1 on timeout, -2 if the wait itself failed. */
MOONBIT_FFI_EXPORT
int32_t win32_winrt_handler_wait(uint64_t raw, uint32_t timeout_ms) {
  winrt_handler *h = (winrt_handler *)(uintptr_t)raw;
  if (h == NULL) {
    return -2;
  }
#ifdef _WIN32
  int32_t tok = win32_gil_release();
  DWORD r = WaitForSingleObject(h->event, (DWORD)timeout_ms);
  DWORD err = GetLastError();
  win32_gil_restore(tok);
  SetLastError(err);
  if (r == WAIT_TIMEOUT) {
    return -1;
  }
  if (r != WAIT_OBJECT_0) {
    return -2;
  }
#else
  (void)timeout_ms;
#endif
  return (int32_t)atomic_load(&h->status);
}

MOONBIT_FFI_EXPORT
int64_t win32_winrt_live_handlers(void) {
  return (int64_t)atomic_load(&g_live_handlers);
}
/* Sleep with the GIL released (AsyncOperation::wait_poll). */
MOONBIT_FFI_EXPORT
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

typedef struct fake_async {
  const void *const *vtbl_op;
  const void *const *vtbl_info;
  volatile long refs;
  volatile long status;
  volatile long error;
  uint64_t result;
  void *handler;
  volatile long fired;
  int32_t is_action; /* IAsyncAction shape: GetResults(this) only */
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

static void fake_release_handler(fake_async *f) {
  void *h = f->handler;
  f->handler = NULL;
  if (h != NULL) {
    typedef uint32_t(WINRT_CALL * rel_fn)(void *);
    ((rel_fn)(*(void ***)h)[2])(h);
  }
}

static uint32_t WINRT_CALL fake_release(void *self) {
  fake_async *f = (fake_async *)self;
  long n = atomic_dec(&f->refs);
  if (n == 0) {
    fake_release_handler(f);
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
  if (f->handler == NULL || atomic_load(&f->status) == 0) {
    return;
  }
#ifdef _WIN32
  if (InterlockedExchange(&f->fired, 1) != 0) {
    return;
  }
#else
  if (__atomic_exchange_n(&f->fired, 1, __ATOMIC_SEQ_CST) != 0) {
    return;
  }
#endif
  void *h = f->handler;
  typedef int32_t(WINRT_CALL * invoke_fn)(void *, void *, int32_t);
  ((invoke_fn)(*(void ***)h)[3])(h, f, (int32_t)atomic_load(&f->status));
  fake_release_handler(f);
}

static int32_t WINRT_CALL fake_put_completed(void *self, void *handler) {
  fake_async *f = (fake_async *)self;
  if (f->handler != NULL || atomic_load(&f->fired)) {
    return (int32_t)0x80000018u; /* E_ILLEGAL_DELEGATE_ASSIGNMENT */
  }
  if (handler != NULL) {
    typedef uint32_t(WINRT_CALL * addref_fn)(void *);
    ((addref_fn)(*(void ***)handler)[1])(handler);
  }
  f->handler = handler;
  fake_fire(f);
  return WINRT_S_OK;
}

static int32_t WINRT_CALL fake_get_results(void *self, uint64_t *out) {
  fake_async *f = (fake_async *)self;
  long st = atomic_load(&f->status);
  if (st == 1) {
    if (!f->is_action && out != NULL) {
      *out = f->result;
    }
    return WINRT_S_OK;
  }
  if (st == 3) {
    return (int32_t)atomic_load(&f->error);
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
  *out = (int32_t)atomic_load(&fake_from_info(self)->status);
  return WINRT_S_OK;
}
static int32_t WINRT_CALL finfo_error(void *self, int32_t *out) {
  *out = (int32_t)atomic_load(&fake_from_info(self)->error);
  return WINRT_S_OK;
}
static int32_t WINRT_CALL finfo_cancel(void *self) {
  fake_async *f = fake_from_info(self);
#ifdef _WIN32
  if (InterlockedCompareExchange(&f->status, 2, 0) == 0) {
#else
  long expected = 0;
  if (__atomic_compare_exchange_n(&f->status, &expected, 2, 0, __ATOMIC_SEQ_CST,
                                  __ATOMIC_SEQ_CST)) {
#endif
    fake_fire(f);
  }
  return WINRT_S_OK;
}

static const void *const k_fake_op_vtbl[9] = {
    (const void *)fake_qi,  (const void *)fake_addref,        (const void *)fake_release,
    (const void *)fake_stub, (const void *)fake_stub,         (const void *)fake_stub,
    (const void *)fake_put_completed, (const void *)fake_stub, (const void *)fake_get_results,
};

static const void *const k_fake_info_vtbl[11] = {
    (const void *)finfo_qi,     (const void *)finfo_addref, (const void *)finfo_release,
    (const void *)fake_stub,    (const void *)fake_stub,    (const void *)fake_stub,
    (const void *)finfo_id,     (const void *)finfo_status, (const void *)finfo_error,
    (const void *)finfo_cancel, (const void *)fake_stub,
};

/* New fake operation (+1) in `status` (0 Started, 1 Completed, 3 Error;
 * | 0x100 for the IAsyncAction shape). */
MOONBIT_FFI_EXPORT
uint64_t win32_test_fake_async_new(int32_t status, int32_t error, uint64_t result) {
  int32_t is_action = (status & 0x100) != 0;
  status &= 0xff;
  fake_async *f = (fake_async *)calloc(1, sizeof(fake_async));
  if (f == NULL) {
    return 0;
  }
  f->vtbl_op = k_fake_op_vtbl;
  f->vtbl_info = k_fake_info_vtbl;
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
} fake_done;

static void fake_complete_now(fake_done *d) {
  fake_async *f = d->f;
  f->result = d->result;
  atomic_store(&f->error, d->error);
#ifdef _WIN32
  long prev = InterlockedCompareExchange(&f->status, d->status, 0);
#else
  long prev = 0;
  __atomic_compare_exchange_n(&f->status, &prev, d->status, 0, __ATOMIC_SEQ_CST,
                              __ATOMIC_SEQ_CST);
#endif
  if (prev == 0) {
    fake_fire(f);
  }
  fake_release(f);
  free(d);
}

#ifdef _WIN32
static DWORD WINAPI fake_done_thread(LPVOID p) {
  fake_done *d = (fake_done *)p;
  Sleep(d->delay_ms);
  fake_complete_now(d);
  return 0;
}
#else
static void *fake_done_thread(void *p) {
  fake_done *d = (fake_done *)p;
  struct timespec ts;
  ts.tv_sec = (time_t)(d->delay_ms / 1000u);
  ts.tv_nsec = (long)(d->delay_ms % 1000u) * 1000000L;
  nanosleep(&ts, NULL);
  fake_complete_now(d);
  return NULL;
}
#endif

/* Finish a Started fake with `status` (1 Completed, 3 Error): on the calling
 * thread when delay_ms == 0 (never blocks), else on a new OS thread after
 * delay_ms (exercising cross-thread completion). Returns 1 on success. */
MOONBIT_FFI_EXPORT
int32_t win32_test_fake_async_complete(uint64_t raw, int32_t status, int32_t error,
                                       uint64_t result, uint32_t delay_ms) {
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

MOONBIT_FFI_EXPORT
int64_t win32_test_fake_async_live(void) {
  return (int64_t)atomic_load(&g_live_fake_async);
}