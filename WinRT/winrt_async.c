// Native WinRT completion handler for Typed WinRT (await_async).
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
#include <string.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#define WINRT_CALL __stdcall
#else
#define WINRT_CALL
#endif

// Defined in Win32Runtime/runtime.c.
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
