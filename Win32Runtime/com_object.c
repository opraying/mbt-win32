// COM objects implemented in MoonBit (Win32Runtime ComObject).
//
// One C object type serves every "simple" interface: a shared vtable of 64
// generic thunks after QueryInterface / AddRef / Release, each forwarding
// (method index, up to six integer / pointer arguments) to one MoonBit
// dispatcher, which looks up the object's closures by a registration slot
// (never a raw MoonBit pointer). With `inspectable` set, slots 3..5 are a
// built-in IInspectable (GetIids / GetRuntimeClassName / GetTrustLevel) and
// methods start at slot 6; otherwise they start at slot 3.
//
// ABI limits: arguments are read as 64-bit integer registers / stack slots, so
// float / double parameters and structs passed by value are not supported
// (the generator only implements interfaces whose methods fit). Reading more
// argument slots than the caller passed is harmless on x64 / arm64 (unused
// registers or the caller's own stack frame).
//
// QueryInterface answers IUnknown, IAgileObject (free-threaded), IInspectable
// when inspectable, and every IID given at creation (they must share this
// vtable layout, i.e. form one inheritance chain).
//
// GIL discipline is that of winrt_event.c: an object is a GIL source until
// MoonBit closes it (or its last reference goes away), and every thunk enters
// the GIL before dispatching. A closed object answers RO_E_CLOSED
// (0x80000013) from its methods and never enters MoonBit.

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
#define COMOBJ_CALL __stdcall
#else
#define COMOBJ_CALL
#endif

int32_t win32_gil_callback_enter(void);
void win32_gil_callback_exit(int32_t acquired);
void win32_gil_source_acquire(void);
void win32_gil_source_release(void);
uint64_t win32_hstring_raw_from_string(moonbit_string_t s);

#define COMOBJ_S_OK ((int32_t)0)
#define COMOBJ_E_NOINTERFACE ((int32_t)0x80004002u)
#define COMOBJ_E_POINTER ((int32_t)0x80004003u)
#define COMOBJ_E_NOTIMPL ((int32_t)0x80004001u)
#define COMOBJ_E_OUTOFMEMORY ((int32_t)0x8007000Eu)
#define COMOBJ_RO_E_CLOSED ((int32_t)0x80000013u)
#define COMOBJ_MAX_IIDS 8
#define COMOBJ_MAX_SLOTS 64

typedef int32_t (*comobj_dispatch_fn)(uint64_t slot, int32_t method, uint64_t a1, uint64_t a2,
                                      uint64_t a3, uint64_t a4, uint64_t a5, uint64_t a6);

static comobj_dispatch_fn g_comobj_dispatch = NULL;
static volatile long g_live_comobjs = 0;

typedef struct comobj {
  const void *const *vtbl;
  volatile long refs;
  volatile long detached;
  volatile long handed_over; /* closures unregistered on the final Release */
  uint64_t slot;
  int32_t inspectable;
  int32_t n_methods;
  int32_t n_iids;
  uint8_t iids[COMOBJ_MAX_IIDS][16];
  uint16_t *name;              /* runtime class name (UTF-16, may be NULL) */
  int32_t name_len;
} comobj;

static long co_inc(volatile long *p) {
#ifdef _WIN32
  return InterlockedIncrement(p);
#else
  return __atomic_add_fetch(p, 1, __ATOMIC_SEQ_CST);
#endif
}

static long co_dec(volatile long *p) {
#ifdef _WIN32
  return InterlockedDecrement(p);
#else
  return __atomic_sub_fetch(p, 1, __ATOMIC_SEQ_CST);
#endif
}

static long co_xchg(volatile long *p, long v) {
#ifdef _WIN32
  return InterlockedExchange(p, v);
#else
  return __atomic_exchange_n(p, v, __ATOMIC_SEQ_CST);
#endif
}

static long co_load(volatile long *p) {
#ifdef _WIN32
  return InterlockedCompareExchange(p, 0, 0);
#else
  return __atomic_load_n(p, __ATOMIC_SEQ_CST);
#endif
}

static const uint8_t k_co_iunknown[16] = {0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
                                          0xC0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x46};
static const uint8_t k_co_iagile[16] = {0x94, 0x2b, 0xea, 0x94, 0xcc, 0xe9, 0xe0, 0x49,
                                        0xc0, 0xff, 0xee, 0x64, 0xca, 0x8f, 0x5b, 0x90};
/* IInspectable {AF86E2E0-B12D-4c6a-9C5A-D7AA65101E90} */
static const uint8_t k_co_iinspectable[16] = {0xE0, 0xE2, 0x86, 0xAF, 0x2D, 0xB1, 0x6A, 0x4C,
                                              0x9C, 0x5A, 0xD7, 0xAA, 0x65, 0x10, 0x1E, 0x90};

static uint32_t COMOBJ_CALL co_addref(void *self) {
  return (uint32_t)co_inc(&((comobj *)self)->refs);
}

static uint32_t COMOBJ_CALL co_release(void *self) {
  comobj *o = (comobj *)self;
  long n = co_dec(&o->refs);
  if (n == 0) {
    if (co_xchg(&o->detached, 1) == 0) {
      comobj_dispatch_fn dispatch = g_comobj_dispatch;
      if (co_load(&o->handed_over) && dispatch != NULL) {
        /* method -1: drop the closure table (ComObject::into_com). */
        int32_t acquired = win32_gil_callback_enter();
        (void)dispatch(o->slot, -1, 0, 0, 0, 0, 0, 0);
        win32_gil_callback_exit(acquired);
      }
      win32_gil_source_release();
    }
    free(o->name);
    free(o);
    co_dec(&g_live_comobjs);
  }
  return (uint32_t)n;
}

static int32_t COMOBJ_CALL co_qi(void *self, const uint8_t *iid, void **out) {
  comobj *o = (comobj *)self;
  if (out == NULL) {
    return COMOBJ_E_POINTER;
  }
  int ok = iid != NULL && (memcmp(iid, k_co_iunknown, 16) == 0 || memcmp(iid, k_co_iagile, 16) == 0 ||
                           (o->inspectable && memcmp(iid, k_co_iinspectable, 16) == 0));
  for (int32_t i = 0; !ok && iid != NULL && i < o->n_iids; i++) {
    ok = memcmp(iid, o->iids[i], 16) == 0;
  }
  if (!ok) {
    *out = NULL;
    return COMOBJ_E_NOINTERFACE;
  }
  co_addref(self);
  *out = self;
  return COMOBJ_S_OK;
}

static void *co_task_alloc(size_t n) {
#ifdef _WIN32
  typedef void *(WINAPI * alloc_fn)(SIZE_T);
  static alloc_fn fn = NULL;
  if (fn == NULL) {
    HMODULE ole = LoadLibraryW(L"ole32.dll");
    fn = ole == NULL ? NULL : (alloc_fn)(void *)GetProcAddress(ole, "CoTaskMemAlloc");
  }
  return fn == NULL ? NULL : fn(n);
#else
  return malloc(n);
#endif
}

/* IInspectable::GetIids: the creation IIDs (CoTaskMemAlloc'd copy). */
static int32_t co_get_iids(comobj *o, uint64_t count_ptr, uint64_t iids_ptr) {
  uint32_t *count = (uint32_t *)(uintptr_t)count_ptr;
  void **iids = (void **)(uintptr_t)iids_ptr;
  if (count == NULL || iids == NULL) {
    return COMOBJ_E_POINTER;
  }
  *count = 0;
  *iids = NULL;
  if (o->n_iids > 0) {
    uint8_t *buf = (uint8_t *)co_task_alloc((size_t)o->n_iids * 16);
    if (buf == NULL) {
      return COMOBJ_E_OUTOFMEMORY;
    }
    memcpy(buf, o->iids, (size_t)o->n_iids * 16);
    *iids = buf;
    *count = (uint32_t)o->n_iids;
  }
  return COMOBJ_S_OK;
}

/* IInspectable::GetRuntimeClassName: a new HSTRING (NULL when unnamed). */
static int32_t co_get_class_name(comobj *o, uint64_t out_ptr) {
  uint64_t *out = (uint64_t *)(uintptr_t)out_ptr;
  if (out == NULL) {
    return COMOBJ_E_POINTER;
  }
  *out = 0;
  if (o->name_len > 0) {
    moonbit_string_t s = moonbit_make_string(o->name_len, 0);
    memcpy(s, o->name, (size_t)o->name_len * sizeof(uint16_t));
    *out = win32_hstring_raw_from_string(s);
    moonbit_decref(s);
    if (*out == 0) {
      return COMOBJ_E_OUTOFMEMORY;
    }
  }
  return COMOBJ_S_OK;
}

static int32_t co_dispatch(void *self, int32_t vslot, uint64_t a1, uint64_t a2, uint64_t a3,
                           uint64_t a4, uint64_t a5, uint64_t a6) {
  comobj *o = (comobj *)self;
  if (o->inspectable && vslot < 6) {
    switch (vslot) {
    case 3:
      return co_get_iids(o, a1, a2);
    case 4:
      return co_get_class_name(o, a1);
    default: {
      int32_t *level = (int32_t *)(uintptr_t)a1;
      if (level == NULL) {
        return COMOBJ_E_POINTER;
      }
      *level = 0; /* BaseTrust */
      return COMOBJ_S_OK;
    }
    }
  }
  int32_t method = vslot - (o->inspectable ? 6 : 3);
  comobj_dispatch_fn dispatch = g_comobj_dispatch;
  if (method >= o->n_methods) {
    return COMOBJ_E_NOTIMPL;
  }
  if (dispatch == NULL || co_load(&o->detached)) {
    return COMOBJ_RO_E_CLOSED;
  }
  co_addref(self);
  int32_t acquired = win32_gil_callback_enter();
  int32_t hr = COMOBJ_RO_E_CLOSED;
  if (!co_load(&o->detached)) {
    hr = dispatch(o->slot, method, a1, a2, a3, a4, a5, a6);
  }
  win32_gil_callback_exit(acquired);
  co_release(self);
  return hr;
}

#define CO_THUNK(k)                                                                            \
  static int32_t COMOBJ_CALL co_thunk_##k(void *self, uint64_t a1, uint64_t a2, uint64_t a3,    \
                                          uint64_t a4, uint64_t a5, uint64_t a6) {             \
    return co_dispatch(self, k, a1, a2, a3, a4, a5, a6);                                        \
  }
#define CO_THUNK8(b)                                                                           \
  CO_THUNK(b##0) CO_THUNK(b##1) CO_THUNK(b##2) CO_THUNK(b##3) CO_THUNK(b##4) CO_THUNK(b##5)     \
  CO_THUNK(b##6) CO_THUNK(b##7)

CO_THUNK(3) CO_THUNK(4) CO_THUNK(5) CO_THUNK(6) CO_THUNK(7) CO_THUNK(8) CO_THUNK(9)
CO_THUNK8(1) CO_THUNK(18) CO_THUNK(19) CO_THUNK8(2) CO_THUNK(28) CO_THUNK(29)
CO_THUNK8(3) CO_THUNK(38) CO_THUNK(39) CO_THUNK8(4) CO_THUNK(48) CO_THUNK(49)
CO_THUNK8(5) CO_THUNK(58) CO_THUNK(59) CO_THUNK(60) CO_THUNK(61) CO_THUNK(62) CO_THUNK(63)
CO_THUNK(64) CO_THUNK(65) CO_THUNK(66)

#define CO_T(k) (const void *)co_thunk_##k
static const void *const k_co_vtbl[3 + COMOBJ_MAX_SLOTS] = {
    (const void *)co_qi, (const void *)co_addref, (const void *)co_release,
    CO_T(3),  CO_T(4),  CO_T(5),  CO_T(6),  CO_T(7),  CO_T(8),  CO_T(9),  CO_T(10), CO_T(11),
    CO_T(12), CO_T(13), CO_T(14), CO_T(15), CO_T(16), CO_T(17), CO_T(18), CO_T(19), CO_T(20),
    CO_T(21), CO_T(22), CO_T(23), CO_T(24), CO_T(25), CO_T(26), CO_T(27), CO_T(28), CO_T(29),
    CO_T(30), CO_T(31), CO_T(32), CO_T(33), CO_T(34), CO_T(35), CO_T(36), CO_T(37), CO_T(38),
    CO_T(39), CO_T(40), CO_T(41), CO_T(42), CO_T(43), CO_T(44), CO_T(45), CO_T(46), CO_T(47),
    CO_T(48), CO_T(49), CO_T(50), CO_T(51), CO_T(52), CO_T(53), CO_T(54), CO_T(55), CO_T(56),
    CO_T(57), CO_T(58), CO_T(59), CO_T(60), CO_T(61), CO_T(62), CO_T(63), CO_T(64), CO_T(65),
    CO_T(66),
};

MOONBIT_FFI_EXPORT
void win32_comobj_bind_dispatch(comobj_dispatch_fn fn) { g_comobj_dispatch = fn; }

/* New object (+1): iids16 holds n_iids * 16 bytes; name16 the UTF-16 runtime
 * class name (name_len units, may be 0). 0 on failure. Registers a GIL source. */
MOONBIT_FFI_EXPORT
uint64_t win32_comobj_new(moonbit_bytes_t iids16, int32_t n_iids, int32_t n_methods,
                          int32_t inspectable, moonbit_string_t name, uint64_t slot) {
  int32_t base = inspectable ? 6 : 3;
  if (n_iids < 0 || n_iids > COMOBJ_MAX_IIDS || n_methods < 0 ||
      base + n_methods > 3 + COMOBJ_MAX_SLOTS) {
    return 0;
  }
  comobj *o = (comobj *)calloc(1, sizeof(comobj));
  if (o == NULL) {
    return 0;
  }
  int32_t name_len = Moonbit_array_length(name);
  if (name_len > 0) {
    o->name = (uint16_t *)malloc((size_t)name_len * sizeof(uint16_t));
    if (o->name == NULL) {
      free(o);
      return 0;
    }
    memcpy(o->name, name, (size_t)name_len * sizeof(uint16_t));
    o->name_len = name_len;
  }
  win32_gil_source_acquire();
  o->vtbl = k_co_vtbl;
  o->refs = 1;
  o->slot = slot;
  o->inspectable = inspectable;
  o->n_methods = n_methods;
  o->n_iids = n_iids;
  memcpy(o->iids, iids16, (size_t)n_iids * 16);
  co_inc(&g_live_comobjs);
  return (uint64_t)(uintptr_t)o;
}

/* Detach from MoonBit (ComObject::close): methods then fail with RO_E_CLOSED
 * and the GIL source is released. Idempotent. */
MOONBIT_FFI_EXPORT
void win32_comobj_detach(uint64_t raw) {
  comobj *o = (comobj *)(uintptr_t)raw;
  if (o != NULL && co_xchg(&o->detached, 1) == 0) {
    win32_gil_source_release();
  }
}

/* ComObject::into_com: MoonBit gives up its handle; the closures stay
 * registered until the final Release, which unregisters them. */
MOONBIT_FFI_EXPORT
void win32_comobj_hand_over(uint64_t raw) {
  comobj *o = (comobj *)(uintptr_t)raw;
  if (o != NULL) {
    co_xchg(&o->handed_over, 1);
  }
}

MOONBIT_FFI_EXPORT
int32_t win32_comobj_refs(uint64_t raw) {
  comobj *o = (comobj *)(uintptr_t)raw;
  return o == NULL ? 0 : (int32_t)co_load(&o->refs);
}

MOONBIT_FFI_EXPORT
int64_t win32_live_comobjs(void) { return (int64_t)co_load(&g_live_comobjs); }