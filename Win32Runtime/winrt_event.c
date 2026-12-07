// Generic native WinRT delegate (Win32Runtime WinRtDelegate: WinRT events such
// as MapChanged, and AsyncOperation::on_completed callbacks).
//
// One C object implements every delegate whose Invoke takes two
// pointer-sized arguments:
//   MapChangedEventHandler<K,V>    : Invoke(IObservableMap<K,V>*, IMapChangedEventArgs<K>*)
//   VectorChangedEventHandler<T>   : Invoke(IObservableVector<T>*, IVectorChangedEventArgs*)
//   TypedEventHandler<S,A>         : Invoke(S, A) for interface-typed S/A
//   EventHandler<T>                : Invoke(IInspectable*, T) for interface-typed T
// The delegate IID is supplied at creation time (computed by MoonBit via
// Win32Runtime.winrt_parameterized_iid), so QueryInterface answers for it plus
// IUnknown and IAgileObject (the delegate is free-threaded).
//
// Unlike winrt_async.c, Invoke DOES enter MoonBit. GIL discipline follows the
// WNDPROC / thread-pool trampolines (Win32Runtime/runtime.c, tpool_gil.c):
// a delegate is a GIL source (win32_gil_source_acquire; the creating thread
// adopts the GIL while any source is live) until MoonBit detaches it
// (win32_winrt_ev_detach from WinRtDelegate::close) or its last reference
// is released, and Invoke brackets the MoonBit dispatch with
// win32_gil_callback_enter/exit. A detached delegate never enters MoonBit:
// Invoke re-checks the flag with the GIL held, so a late Invoke from an event
// source after ownership was given back only takes the lock briefly. Event sources raising synchronously on the calling
// thread (PropertySet.Insert from MoonBit) re-enter the GIL that the COM call
// trampoline released; sources raising on another thread wait until MoonBit
// parks in a GIL-releasing call. The MoonBit closure is looked up by a
// registration slot id (never a raw MoonBit pointer); a slot that MoonBit has
// already dropped makes Invoke a no-op returning S_OK.

#include "win32_target.generated.h" /* windows-target.toml floor; before <windows.h> */
#include <moonbit.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#define WINRT_EV_CALL __stdcall
#else
#define WINRT_EV_CALL
#endif

// Defined in runtime.c (same package).
int32_t win32_gil_callback_enter(void);
void win32_gil_callback_exit(int32_t acquired);
void win32_gil_source_acquire(void);
void win32_gil_source_release(void);
void win32_drain_deferred_releases(void);

#define WINRT_EV_S_OK ((int32_t)0)
#define WINRT_EV_E_NOINTERFACE ((int32_t)0x80004002u)
#define WINRT_EV_E_POINTER ((int32_t)0x80004003u)

typedef int32_t (*winrt_ev_dispatch_fn)(uint64_t slot, uint64_t a, uint64_t b);
typedef void (*winrt_ev_cleanup_fn)(uint64_t slot);

static winrt_ev_dispatch_fn g_ev_dispatch = NULL;
static winrt_ev_cleanup_fn g_ev_cleanup = NULL;

typedef struct winrt_ev_delegate {
  const void *const *vtbl;
  volatile long refs;
  uint64_t slot;
  volatile long detached; /* 1 once the GIL source was released */
  uint8_t iid[16];
} winrt_ev_delegate;

static volatile long g_live_delegates = 0;

static long ev_atomic_inc(volatile long *p) {
#ifdef _WIN32
  return InterlockedIncrement(p);
#else
  return __atomic_add_fetch(p, 1, __ATOMIC_SEQ_CST);
#endif
}

static long ev_atomic_dec(volatile long *p) {
#ifdef _WIN32
  return InterlockedDecrement(p);
#else
  return __atomic_sub_fetch(p, 1, __ATOMIC_SEQ_CST);
#endif
}

static long ev_atomic_xchg(volatile long *p, long v) {
#ifdef _WIN32
  return InterlockedExchange(p, v);
#else
  return __atomic_exchange_n(p, v, __ATOMIC_SEQ_CST);
#endif
}

static long ev_atomic_load(volatile long *p) {
#ifdef _WIN32
  return InterlockedCompareExchange(p, 0, 0);
#else
  return __atomic_load_n(p, __ATOMIC_SEQ_CST);
#endif
}

/* {00000000-0000-0000-C000-000000000046} */
static const uint8_t k_ev_iid_iunknown[16] = {0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
                                              0xC0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x46};
/* IAgileObject {94ea2b94-e9cc-49e0-c0ff-ee64ca8f5b90} */
static const uint8_t k_ev_iid_iagile[16] = {0x94, 0x2b, 0xea, 0x94, 0xcc, 0xe9, 0xe0, 0x49,
                                            0xc0, 0xff, 0xee, 0x64, 0xca, 0x8f, 0x5b, 0x90};

static uint32_t WINRT_EV_CALL ev_addref(void *self) {
  return (uint32_t)ev_atomic_inc(&((winrt_ev_delegate *)self)->refs);
}

static uint32_t WINRT_EV_CALL ev_release(void *self) {
  winrt_ev_delegate *d = (winrt_ev_delegate *)self;
  long n = ev_atomic_dec(&d->refs);
  if (n == 0) {
    if (ev_atomic_xchg(&d->detached, 1) == 0) {
      winrt_ev_cleanup_fn cleanup = g_ev_cleanup;
      if (cleanup != NULL) {
        int32_t acquired = win32_gil_callback_enter();
        cleanup(d->slot);
        win32_gil_callback_exit(acquired);
      }
      win32_gil_source_release();
    }
    free(d);
    ev_atomic_dec(&g_live_delegates);
  }
  return (uint32_t)n;
}

static int32_t WINRT_EV_CALL ev_qi(void *self, const uint8_t *iid, void **out) {
  winrt_ev_delegate *d = (winrt_ev_delegate *)self;
  if (out == NULL) {
    return WINRT_EV_E_POINTER;
  }
  if (iid != NULL && (memcmp(iid, d->iid, 16) == 0 || memcmp(iid, k_ev_iid_iunknown, 16) == 0 ||
                      memcmp(iid, k_ev_iid_iagile, 16) == 0)) {
    ev_addref(self);
    *out = self;
    return WINRT_EV_S_OK;
  }
  *out = NULL;
  return WINRT_EV_E_NOINTERFACE;
}

/* Invoke(this, a, b): both arguments are borrowed for the duration of the
 * call; MoonBit AddRefs (win32_winrt_ev_addref) anything it keeps. */
static int32_t WINRT_EV_CALL ev_invoke(void *self, void *a, void *b) {
  winrt_ev_delegate *d = (winrt_ev_delegate *)self;
  winrt_ev_dispatch_fn dispatch = g_ev_dispatch;
  if (dispatch == NULL || ev_atomic_load(&d->detached)) {
    return WINRT_EV_S_OK;
  }
  /* Keep the delegate alive even if the handler removes itself. */
  ev_addref(self);
  int32_t acquired = win32_gil_callback_enter();
  int32_t hr = WINRT_EV_S_OK;
  /* Re-check under the GIL: detach happens on a MoonBit thread holding it. */
  if (!ev_atomic_load(&d->detached)) {
    hr = dispatch(d->slot, (uint64_t)(uintptr_t)a, (uint64_t)(uintptr_t)b);
  }
  win32_gil_callback_exit(acquired);
  ev_release(self);
  return hr;
}

static const void *const k_ev_vtbl[4] = {
    (const void *)ev_qi,
    (const void *)ev_addref,
    (const void *)ev_release,
    (const void *)ev_invoke,
};

void win32_winrt_ev_bind_dispatch(winrt_ev_dispatch_fn fn) {
  g_ev_dispatch = fn;
}

void win32_winrt_ev_bind_cleanup(winrt_ev_cleanup_fn fn) {
  g_ev_cleanup = fn;
}

/* New delegate (+1 reference) answering QueryInterface for iid16 and
 * dispatching Invoke to MoonBit slot `slot`; 0 on allocation failure
 * (GetLastError = ERROR_NOT_ENOUGH_MEMORY on Windows). Registers a GIL source
 * (released by win32_winrt_ev_detach or the final Release). */
uint64_t win32_winrt_ev_new(moonbit_bytes_t iid16, uint64_t slot) {
  if (iid16 == NULL || Moonbit_array_length(iid16) < 16) {
#ifdef _WIN32
    SetLastError(ERROR_INVALID_PARAMETER);
#endif
    return 0;
  }
  winrt_ev_delegate *d = (winrt_ev_delegate *)calloc(1, sizeof(winrt_ev_delegate));
  if (d == NULL) {
#ifdef _WIN32
    SetLastError(ERROR_NOT_ENOUGH_MEMORY);
#endif
    return 0;
  }
  win32_gil_source_acquire();
  d->vtbl = k_ev_vtbl;
  d->refs = 1;
  d->slot = slot;
  memcpy(d->iid, iid16, 16);
  ev_atomic_inc(&g_live_delegates);
  return (uint64_t)(uintptr_t)d;
}

/* Detach the delegate from MoonBit (EventDelegate::close, GIL held): later
 * Invokes are no-ops and its GIL source is released. Idempotent. */
void win32_winrt_ev_detach(uint64_t raw) {
  winrt_ev_delegate *d = (winrt_ev_delegate *)(uintptr_t)raw;
  if (d == NULL) {
    return;
  }
  if (ev_atomic_xchg(&d->detached, 1) == 0) {
    win32_gil_source_release();
  }
}

/* IUnknown::AddRef on any COM pointer (used to adopt borrowed Invoke args). */
uint32_t win32_winrt_ev_addref(uint64_t raw) {
  void *p = (void *)(uintptr_t)raw;
  if (p == NULL) {
    return 0;
  }
  typedef uint32_t(WINRT_EV_CALL * addref_fn)(void *);
  addref_fn fn = (addref_fn)(*(void ***)p)[1];
  return fn(p);
}

/* Current reference count of a delegate created by win32_winrt_ev_new
 * (tests). */
int32_t win32_winrt_ev_refs(uint64_t raw) {
  winrt_ev_delegate *d = (winrt_ev_delegate *)(uintptr_t)raw;
  if (d == NULL) {
    return 0;
  }
  return (int32_t)ev_atomic_load(&d->refs);
}

int64_t win32_winrt_live_delegates(void) {
  win32_drain_deferred_releases();
  return (int64_t)ev_atomic_load(&g_live_delegates);
}