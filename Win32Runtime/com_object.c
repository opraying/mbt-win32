// COM objects implemented in MoonBit (Win32Runtime ComObject).
//
// Supports both single-interface objects (`win32_comobj_new`) and multi-interface
// tear-off vtables (`win32_comobj_new_multi`):
// - A shared `comobj_root` holds the atomic refcount, detached/handed_over
//   flags, MoonBit closure registry slot, optional runtime class name, and
//   `n_ifaces` tear-off sub-objects (`co_iface_t`), each starting with its own
//   `vtbl` pointer so `&root->ifaces[k]` is a valid COM interface pointer.
// - `QueryInterface` enforces COM identity: `IID_IUnknown` and `IAgileObject`
//   always return `&root->ifaces[0]`; `IInspectable` returns the first
//   inspectable interface; each registered IID returns `&root->ifaces[k]`
//   for the owning interface tear-off and increments the shared refcount.
// - Each vtable slot supports up to 12 parameters plus per-slot `fp_mask`
//   (`f32`/`f64` XMM/FP register dispatch):
//   * On MSVC x64: 8 thunk variants per slot for positions 0..2 (`fp_mask & 7`)
//     and stack slots for positions 3..11.
//   * On ARM64 (Windows ARM64 / macOS ARM64) & SysV x86_64: integer args
//     and FP args (`d0..d7`) arrive in separate register files and are
//     demuxed into logical `uint64_t a[12]` according to `iface->fp_masks[m]`.
// - Every thunk passes `(slot, flat_method_index, (uint64_t)(uintptr_t)a)` to
//   the MoonBit dispatcher under the GIL.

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
void win32_drain_deferred_releases(void);
int32_t win32_hstring_create_utf16_raw(const uint16_t *buf, uint32_t len, uint64_t *out);

#define COMOBJ_S_OK ((int32_t)0)
#define COMOBJ_E_NOINTERFACE ((int32_t)0x80004002u)
#define COMOBJ_E_POINTER ((int32_t)0x80004003u)
#define COMOBJ_E_NOTIMPL ((int32_t)0x80004001u)
#define COMOBJ_E_OUTOFMEMORY ((int32_t)0x8007000Eu)
#define COMOBJ_RO_E_CLOSED ((int32_t)0x80000013u)
#define COMOBJ_MAX_IIDS 16
#define COMOBJ_MAX_SLOTS 64
#define COMOBJ_MAX_IFACES 32

typedef int32_t (*comobj_dispatch_fn)(uint64_t slot, int32_t method, uint64_t args_ptr);

static comobj_dispatch_fn g_comobj_dispatch = NULL;
static volatile long g_live_comobjs = 0;

typedef struct comobj_root comobj_root;

typedef struct co_iface_t {
  const void *const *vtbl;
  comobj_root *root;
  int32_t iface_idx;
  int32_t method_offset;
  int32_t n_methods;
  int32_t inspectable;
  int32_t n_iids;
  uint8_t iids[COMOBJ_MAX_IIDS][16];
  uint16_t fp_masks[COMOBJ_MAX_SLOTS];
  const void *vtbl_storage[3 + COMOBJ_MAX_SLOTS];
} co_iface_t;

struct comobj_root {
  volatile long refs;
  volatile long detached;
  volatile long handed_over; /* closures unregistered on the final Release */
  uint64_t slot;
  int32_t n_ifaces;
  co_iface_t *ifaces;
  uint16_t *name; /* runtime class name (UTF-16, may be NULL) */
  int32_t name_len;
};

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

static uint64_t co_double_to_bits(double d) {
  uint64_t u = 0;
  memcpy(&u, &d, sizeof(u));
  return u;
}

static const uint8_t k_co_iunknown[16] = {0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
                                          0xC0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x46};
static const uint8_t k_co_iagile[16] = {0x94, 0x2b, 0xea, 0x94, 0xcc, 0xe9, 0xe0, 0x49,
                                        0xc0, 0xff, 0xee, 0x64, 0xca, 0x8f, 0x5b, 0x90};
/* IInspectable {AF86E2E0-B12D-4c6a-9C5A-D7AA65101E90} */
static const uint8_t k_co_iinspectable[16] = {0xE0, 0xE2, 0x86, 0xAF, 0x2D, 0xB1, 0x6A, 0x4C,
                                              0x9C, 0x5A, 0xD7, 0xAA, 0x65, 0x10, 0x1E, 0x90};

static uint32_t COMOBJ_CALL co_addref(void *self) {
  co_iface_t *iface = (co_iface_t *)self;
  return (uint32_t)co_inc(&iface->root->refs);
}

static uint32_t COMOBJ_CALL co_release(void *self) {
  co_iface_t *iface = (co_iface_t *)self;
  comobj_root *o = iface->root;
  long n = co_dec(&o->refs);
  if (n == 0) {
    if (co_xchg(&o->detached, 1) == 0) {
      comobj_dispatch_fn dispatch = g_comobj_dispatch;
      if (dispatch != NULL) {
        /* method -1: drop the closure table even if never handed over or closed. */
        int32_t acquired = win32_gil_callback_enter();
        (void)dispatch(o->slot, -1, 0);
        win32_gil_callback_exit(acquired);
      }
      win32_gil_source_release();
    }
    free(o->ifaces);
    free(o->name);
    free(o);
    co_dec(&g_live_comobjs);
  }
  return (uint32_t)n;
}

static int32_t COMOBJ_CALL co_qi(void *self, const uint8_t *iid, void **out) {
  co_iface_t *iface = (co_iface_t *)self;
  comobj_root *o = iface->root;
  if (out == NULL) {
    return COMOBJ_E_POINTER;
  }
  if (iid == NULL) {
    *out = NULL;
    return COMOBJ_E_NOINTERFACE;
  }
  /* COM identity: IUnknown and IAgileObject always resolve to canonical iface 0. */
  if (memcmp(iid, k_co_iunknown, 16) == 0 || memcmp(iid, k_co_iagile, 16) == 0) {
    co_inc(&o->refs);
    *out = (void *)&o->ifaces[0];
    return COMOBJ_S_OK;
  }
  if (memcmp(iid, k_co_iinspectable, 16) == 0) {
    for (int32_t k = 0; k < o->n_ifaces; k++) {
      if (o->ifaces[k].inspectable) {
        co_inc(&o->refs);
        *out = (void *)&o->ifaces[k];
        return COMOBJ_S_OK;
      }
    }
  }
  for (int32_t k = 0; k < o->n_ifaces; k++) {
    co_iface_t *ti = &o->ifaces[k];
    for (int32_t i = 0; i < ti->n_iids; i++) {
      if (memcmp(iid, ti->iids[i], 16) == 0) {
        co_inc(&o->refs);
        *out = (void *)ti;
        return COMOBJ_S_OK;
      }
    }
  }
  *out = NULL;
  return COMOBJ_E_NOINTERFACE;
}

#ifdef _WIN32
typedef void *(WINAPI * co_task_alloc_fn)(SIZE_T);
static INIT_ONCE g_co_task_alloc_once = INIT_ONCE_STATIC_INIT;
static co_task_alloc_fn g_co_task_alloc_fn = NULL;

static BOOL CALLBACK co_task_alloc_init_cb(
    PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  HMODULE ole = LoadLibraryExW(L"ole32.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  if (ole != NULL) {
    g_co_task_alloc_fn = (co_task_alloc_fn)(void *)GetProcAddress(ole, "CoTaskMemAlloc");
  }
  return TRUE;
}
#endif

static void *co_task_alloc(size_t n) {
#ifdef _WIN32
  InitOnceExecuteOnce(&g_co_task_alloc_once, co_task_alloc_init_cb, NULL, NULL);
  return g_co_task_alloc_fn == NULL ? NULL : g_co_task_alloc_fn(n);
#else
  return malloc(n);
#endif
}

/* IInspectable::GetIids: all registered IIDs across tear-offs (CoTaskMemAlloc'd). */
static int32_t co_get_iids(comobj_root *o, uint64_t count_ptr, uint64_t iids_ptr) {
  uint32_t *count = (uint32_t *)(uintptr_t)count_ptr;
  void **iids = (void **)(uintptr_t)iids_ptr;
  if (count == NULL || iids == NULL) {
    return COMOBJ_E_POINTER;
  }
  *count = 0;
  *iids = NULL;
  int32_t total = 0;
  for (int32_t k = 0; k < o->n_ifaces; k++) total += o->ifaces[k].n_iids;
  if (total > 0) {
    uint8_t *buf = (uint8_t *)co_task_alloc((size_t)total * 16);
    if (buf == NULL) {
      return COMOBJ_E_OUTOFMEMORY;
    }
    int32_t pos = 0;
    for (int32_t k = 0; k < o->n_ifaces; k++) {
      int32_t ni = o->ifaces[k].n_iids;
      if (ni > 0) {
        memcpy(buf + (size_t)pos * 16, o->ifaces[k].iids, (size_t)ni * 16);
        pos += ni;
      }
    }
    *iids = buf;
    *count = (uint32_t)total;
  }
  return COMOBJ_S_OK;
}

/* IInspectable::GetRuntimeClassName: a new HSTRING (NULL when unnamed). */
static int32_t co_get_class_name(comobj_root *o, uint64_t out_ptr) {
  uint64_t *out = (uint64_t *)(uintptr_t)out_ptr;
  if (out == NULL) {
    return COMOBJ_E_POINTER;
  }
  *out = 0;
  if (o->name_len > 0) {
    int32_t hr = win32_hstring_create_utf16_raw(o->name, (uint32_t)o->name_len, out);
    if (hr < 0) {
      return hr;
    }
    if (*out == 0) {
      return COMOBJ_E_OUTOFMEMORY;
    }
  }
  return COMOBJ_S_OK;
}

static int32_t co_dispatch_arr(void *self, int32_t vslot, uint64_t args[12]) {
  co_iface_t *iface = (co_iface_t *)self;
  comobj_root *o = iface->root;
  if (iface->inspectable && vslot < 6) {
    switch (vslot) {
    case 3:
      return co_get_iids(o, args[0], args[1]);
    case 4:
      return co_get_class_name(o, args[0]);
    default: {
      int32_t *level = (int32_t *)(uintptr_t)args[0];
      if (level == NULL) {
        return COMOBJ_E_POINTER;
      }
      *level = 0; /* BaseTrust */
      return COMOBJ_S_OK;
    }
    }
  }
  int32_t local_m = vslot - (iface->inspectable ? 6 : 3);
  comobj_dispatch_fn dispatch = g_comobj_dispatch;
  if (local_m < 0 || local_m >= iface->n_methods) {
    return COMOBJ_E_NOTIMPL;
  }
  if (dispatch == NULL || co_load(&o->detached)) {
    return COMOBJ_RO_E_CLOSED;
  }
  int32_t flat_m = iface->method_offset + local_m;
  co_inc(&o->refs);
  int32_t acquired = win32_gil_callback_enter();
  int32_t hr = COMOBJ_RO_E_CLOSED;
  if (!co_load(&o->detached)) {
    hr = dispatch(o->slot, flat_m, (uint64_t)(uintptr_t)args);
  }
  win32_gil_callback_exit(acquired);
  co_release(self);
  return hr;
}

static int32_t co_dispatch(void *self, int32_t vslot, uint64_t a0, uint64_t a1, uint64_t a2,
                           uint64_t a3, uint64_t a4, uint64_t a5, uint64_t a6, uint64_t a7,
                           uint64_t a8, uint64_t a9, uint64_t a10, uint64_t a11) {
  uint64_t args[12] = {a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11};
  return co_dispatch_arr(self, vslot, args);
}

#define CO_THUNK(k)                                                                               \
  static int32_t COMOBJ_CALL co_thunk_##k(                                                        \
      void *self, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5,   \
      uint64_t a6, uint64_t a7, uint64_t a8, uint64_t a9, uint64_t a10, uint64_t a11) {           \
    return co_dispatch(self, k, a0, a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11);                \
  }
#define CO_THUNK8(b)                                                                              \
  CO_THUNK(b##0) CO_THUNK(b##1) CO_THUNK(b##2) CO_THUNK(b##3) CO_THUNK(b##4) CO_THUNK(b##5)       \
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

#if defined(_WIN32) && (defined(_M_X64) || defined(__x86_64__))
#define CO_X64_THUNK_DEF(k, m, T0, E0, T1, E1, T2, E2)                                            \
  static int32_t COMOBJ_CALL co_x64_##m##_##k(                                                    \
      void *self, T0 p0, T1 p1, T2 p2, uint64_t p3, uint64_t p4, uint64_t p5, uint64_t p6,        \
      uint64_t p7, uint64_t p8, uint64_t p9, uint64_t p10, uint64_t p11) {                        \
    return co_dispatch(self, k, E0, E1, E2, p3, p4, p5, p6, p7, p8, p9, p10, p11);                \
  }
#define CO_X64_THUNKS_M(m, T0, E0, T1, E1, T2, E2)                                                \
  CO_X64_THUNK_DEF(3, m, T0, E0, T1, E1, T2, E2)                                                  \
  CO_X64_THUNK_DEF(4, m, T0, E0, T1, E1, T2, E2)                                                  \
  CO_X64_THUNK_DEF(5, m, T0, E0, T1, E1, T2, E2)                                                  \
  CO_X64_THUNK_DEF(6, m, T0, E0, T1, E1, T2, E2)                                                  \
  CO_X64_THUNK_DEF(7, m, T0, E0, T1, E1, T2, E2)                                                  \
  CO_X64_THUNK_DEF(8, m, T0, E0, T1, E1, T2, E2)                                                  \
  CO_X64_THUNK_DEF(9, m, T0, E0, T1, E1, T2, E2)                                                  \
  CO_X64_THUNK_DEF(10, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(11, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(12, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(13, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(14, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(15, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(16, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(17, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(18, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(19, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(20, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(21, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(22, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(23, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(24, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(25, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(26, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(27, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(28, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(29, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(30, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(31, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(32, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(33, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(34, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(35, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(36, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(37, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(38, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(39, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(40, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(41, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(42, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(43, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(44, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(45, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(46, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(47, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(48, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(49, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(50, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(51, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(52, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(53, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(54, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(55, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(56, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(57, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(58, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(59, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(60, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(61, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(62, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(63, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(64, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(65, m, T0, E0, T1, E1, T2, E2)                                                 \
  CO_X64_THUNK_DEF(66, m, T0, E0, T1, E1, T2, E2)

CO_X64_THUNKS_M(1, double, co_double_to_bits(p0), uint64_t, p1, uint64_t, p2)
CO_X64_THUNKS_M(2, uint64_t, p0, double, co_double_to_bits(p1), uint64_t, p2)
CO_X64_THUNKS_M(3, double, co_double_to_bits(p0), double, co_double_to_bits(p1), uint64_t, p2)
CO_X64_THUNKS_M(4, uint64_t, p0, uint64_t, p1, double, co_double_to_bits(p2))
CO_X64_THUNKS_M(5, double, co_double_to_bits(p0), uint64_t, p1, double, co_double_to_bits(p2))
CO_X64_THUNKS_M(6, uint64_t, p0, double, co_double_to_bits(p1), double, co_double_to_bits(p2))
CO_X64_THUNKS_M(7, double, co_double_to_bits(p0), double, co_double_to_bits(p1), double, co_double_to_bits(p2))

#define CO_X64_ROW(m)                                                                             \
  { NULL, NULL, NULL,                                                                             \
    (const void *)co_x64_##m##_3,  (const void *)co_x64_##m##_4,  (const void *)co_x64_##m##_5,   \
    (const void *)co_x64_##m##_6,  (const void *)co_x64_##m##_7,  (const void *)co_x64_##m##_8,   \
    (const void *)co_x64_##m##_9,  (const void *)co_x64_##m##_10, (const void *)co_x64_##m##_11,  \
    (const void *)co_x64_##m##_12, (const void *)co_x64_##m##_13, (const void *)co_x64_##m##_14,  \
    (const void *)co_x64_##m##_15, (const void *)co_x64_##m##_16, (const void *)co_x64_##m##_17,  \
    (const void *)co_x64_##m##_18, (const void *)co_x64_##m##_19, (const void *)co_x64_##m##_20,  \
    (const void *)co_x64_##m##_21, (const void *)co_x64_##m##_22, (const void *)co_x64_##m##_23,  \
    (const void *)co_x64_##m##_24, (const void *)co_x64_##m##_25, (const void *)co_x64_##m##_26,  \
    (const void *)co_x64_##m##_27, (const void *)co_x64_##m##_28, (const void *)co_x64_##m##_29,  \
    (const void *)co_x64_##m##_30, (const void *)co_x64_##m##_31, (const void *)co_x64_##m##_32,  \
    (const void *)co_x64_##m##_33, (const void *)co_x64_##m##_34, (const void *)co_x64_##m##_35,  \
    (const void *)co_x64_##m##_36, (const void *)co_x64_##m##_37, (const void *)co_x64_##m##_38,  \
    (const void *)co_x64_##m##_39, (const void *)co_x64_##m##_40, (const void *)co_x64_##m##_41,  \
    (const void *)co_x64_##m##_42, (const void *)co_x64_##m##_43, (const void *)co_x64_##m##_44,  \
    (const void *)co_x64_##m##_45, (const void *)co_x64_##m##_46, (const void *)co_x64_##m##_47,  \
    (const void *)co_x64_##m##_48, (const void *)co_x64_##m##_49, (const void *)co_x64_##m##_50,  \
    (const void *)co_x64_##m##_51, (const void *)co_x64_##m##_52, (const void *)co_x64_##m##_53,  \
    (const void *)co_x64_##m##_54, (const void *)co_x64_##m##_55, (const void *)co_x64_##m##_56,  \
    (const void *)co_x64_##m##_57, (const void *)co_x64_##m##_58, (const void *)co_x64_##m##_59,  \
    (const void *)co_x64_##m##_60, (const void *)co_x64_##m##_61, (const void *)co_x64_##m##_62,  \
    (const void *)co_x64_##m##_63, (const void *)co_x64_##m##_64, (const void *)co_x64_##m##_65,  \
    (const void *)co_x64_##m##_66 }

static const void *const k_co_x64_fp[8][3 + COMOBJ_MAX_SLOTS] = {
    {NULL},
    CO_X64_ROW(1), CO_X64_ROW(2), CO_X64_ROW(3), CO_X64_ROW(4),
    CO_X64_ROW(5), CO_X64_ROW(6), CO_X64_ROW(7),
};

static const void *co_pick_thunk(int32_t vslot, uint16_t fp_mask) {
  int32_t m = (int32_t)(fp_mask & 7u);
  if (m == 0) return k_co_vtbl[vslot];
  return k_co_x64_fp[m][vslot];
}
#else
static int32_t co_dispatch_fp(void *self, int32_t vslot, uint64_t ia[12], double da[8]) {
  co_iface_t *iface = (co_iface_t *)self;
  int32_t base = iface->inspectable ? 6 : 3;
  int32_t local_m = vslot - base;
  uint16_t mask = (local_m >= 0 && local_m < iface->n_methods) ? iface->fp_masks[local_m] : 0;
  uint64_t args[12];
  int ni = 0, nd = 0;
  for (int k = 0; k < 12; k++) {
    if (((mask >> k) & 1u) && nd < 8) {
      args[k] = co_double_to_bits(da[nd++]);
    } else {
      args[k] = ia[ni++];
    }
  }
  return co_dispatch_arr(self, vslot, args);
}

#define CO_FP_THUNK(k)                                                                            \
  static int32_t co_fp_thunk_##k(                                                                 \
      void *self, uint64_t i0, uint64_t i1, uint64_t i2, uint64_t i3, uint64_t i4, uint64_t i5,   \
      uint64_t i6, uint64_t i7, uint64_t i8, uint64_t i9, uint64_t i10, uint64_t i11, double d0,  \
      double d1, double d2, double d3, double d4, double d5, double d6, double d7) {              \
    uint64_t ia[12] = {i0, i1, i2, i3, i4, i5, i6, i7, i8, i9, i10, i11};                         \
    double da[8] = {d0, d1, d2, d3, d4, d5, d6, d7};                                              \
    return co_dispatch_fp(self, k, ia, da);                                                       \
  }
#define CO_FP_THUNK8(b)                                                                           \
  CO_FP_THUNK(b##0) CO_FP_THUNK(b##1) CO_FP_THUNK(b##2) CO_FP_THUNK(b##3)                         \
  CO_FP_THUNK(b##4) CO_FP_THUNK(b##5) CO_FP_THUNK(b##6) CO_FP_THUNK(b##7)

CO_FP_THUNK(3) CO_FP_THUNK(4) CO_FP_THUNK(5) CO_FP_THUNK(6) CO_FP_THUNK(7) CO_FP_THUNK(8) CO_FP_THUNK(9)
CO_FP_THUNK8(1) CO_FP_THUNK(18) CO_FP_THUNK(19) CO_FP_THUNK8(2) CO_FP_THUNK(28) CO_FP_THUNK(29)
CO_FP_THUNK8(3) CO_FP_THUNK(38) CO_FP_THUNK(39) CO_FP_THUNK8(4) CO_FP_THUNK(48) CO_FP_THUNK(49)
CO_FP_THUNK8(5) CO_FP_THUNK(58) CO_FP_THUNK(59) CO_FP_THUNK(60) CO_FP_THUNK(61) CO_FP_THUNK(62) CO_FP_THUNK(63)
CO_FP_THUNK(64) CO_FP_THUNK(65) CO_FP_THUNK(66)

#define CO_FPT(k) (const void *)co_fp_thunk_##k
static const void *const k_co_fp_vtbl[3 + COMOBJ_MAX_SLOTS] = {
    (const void *)co_qi, (const void *)co_addref, (const void *)co_release,
    CO_FPT(3),  CO_FPT(4),  CO_FPT(5),  CO_FPT(6),  CO_FPT(7),  CO_FPT(8),  CO_FPT(9),  CO_FPT(10),
    CO_FPT(11), CO_FPT(12), CO_FPT(13), CO_FPT(14), CO_FPT(15), CO_FPT(16), CO_FPT(17), CO_FPT(18),
    CO_FPT(19), CO_FPT(20), CO_FPT(21), CO_FPT(22), CO_FPT(23), CO_FPT(24), CO_FPT(25), CO_FPT(26),
    CO_FPT(27), CO_FPT(28), CO_FPT(29), CO_FPT(30), CO_FPT(31), CO_FPT(32), CO_FPT(33), CO_FPT(34),
    CO_FPT(35), CO_FPT(36), CO_FPT(37), CO_FPT(38), CO_FPT(39), CO_FPT(40), CO_FPT(41), CO_FPT(42),
    CO_FPT(43), CO_FPT(44), CO_FPT(45), CO_FPT(46), CO_FPT(47), CO_FPT(48), CO_FPT(49), CO_FPT(50),
    CO_FPT(51), CO_FPT(52), CO_FPT(53), CO_FPT(54), CO_FPT(55), CO_FPT(56), CO_FPT(57), CO_FPT(58),
    CO_FPT(59), CO_FPT(60), CO_FPT(61), CO_FPT(62), CO_FPT(63), CO_FPT(64), CO_FPT(65), CO_FPT(66),
};

static const void *co_pick_thunk(int32_t vslot, uint16_t fp_mask) {
  return fp_mask == 0 ? k_co_vtbl[vslot] : k_co_fp_vtbl[vslot];
}
#endif

static void co_init_iface_vtbl(co_iface_t *iface) {
  int has_fp = 0;
  for (int32_t i = 0; i < iface->n_methods; i++) {
    if (iface->fp_masks[i] != 0) {
      has_fp = 1;
      break;
    }
  }
  if (!has_fp) {
    iface->vtbl = k_co_vtbl;
    return;
  }
  iface->vtbl_storage[0] = (const void *)co_qi;
  iface->vtbl_storage[1] = (const void *)co_addref;
  iface->vtbl_storage[2] = (const void *)co_release;
  int32_t base = iface->inspectable ? 6 : 3;
  for (int32_t s = 3; s < base; s++) {
    iface->vtbl_storage[s] = k_co_vtbl[s];
  }
  for (int32_t i = 0; i < iface->n_methods; i++) {
    int32_t s = base + i;
    iface->vtbl_storage[s] = co_pick_thunk(s, iface->fp_masks[i]);
  }
  for (int32_t s = base + iface->n_methods; s < 3 + COMOBJ_MAX_SLOTS; s++) {
    iface->vtbl_storage[s] = k_co_vtbl[s];
  }
  iface->vtbl = iface->vtbl_storage;
}

void win32_comobj_bind_dispatch(comobj_dispatch_fn fn) { g_comobj_dispatch = fn; }

static comobj_root *co_alloc_root(int32_t n_ifaces, moonbit_string_t name, uint64_t slot) {
  if (n_ifaces <= 0 || n_ifaces > COMOBJ_MAX_IFACES) return NULL;
  comobj_root *o = (comobj_root *)calloc(1, sizeof(comobj_root));
  if (o == NULL) return NULL;
  o->ifaces = (co_iface_t *)calloc((size_t)n_ifaces, sizeof(co_iface_t));
  if (o->ifaces == NULL) {
    free(o);
    return NULL;
  }
  int32_t name_len = name ? (int32_t)Moonbit_array_length(name) : 0;
  if (name_len > 0) {
    o->name = (uint16_t *)malloc((size_t)name_len * sizeof(uint16_t));
    if (o->name == NULL) {
      free(o->ifaces);
      free(o);
      return NULL;
    }
    memcpy(o->name, name, (size_t)name_len * sizeof(uint16_t));
    o->name_len = name_len;
  }
  o->refs = 1;
  o->slot = slot;
  o->n_ifaces = n_ifaces;
  return o;
}

/* Single-interface convenience ctor (+1), now supporting up to 12 args + fp_masks. */
uint64_t win32_comobj_new(moonbit_bytes_t iids16, int32_t n_iids, int32_t n_methods,
                          int32_t inspectable, moonbit_string_t name, uint64_t slot,
                          moonbit_bytes_t fp_masks_bytes) {
  int32_t base = inspectable ? 6 : 3;
  if (n_iids < 0 || n_iids > COMOBJ_MAX_IIDS || n_methods < 0 ||
      base + n_methods > 3 + COMOBJ_MAX_SLOTS) {
    return 0;
  }
  if (n_iids > 0 && (iids16 == NULL || (int32_t)Moonbit_array_length(iids16) < n_iids * 16)) {
    return 0;
  }
  comobj_root *o = co_alloc_root(1, name, slot);
  if (o == NULL) return 0;
  co_iface_t *iface = &o->ifaces[0];
  iface->root = o;
  iface->iface_idx = 0;
  iface->method_offset = 0;
  iface->n_methods = n_methods;
  iface->inspectable = inspectable;
  iface->n_iids = n_iids;
  if (n_iids > 0) {
    memcpy(iface->iids, iids16, (size_t)n_iids * 16);
  }
  if (fp_masks_bytes != NULL) {
    int32_t mlen = (int32_t)Moonbit_array_length(fp_masks_bytes) / 2;
    int32_t cnt = mlen < n_methods ? mlen : n_methods;
    for (int32_t i = 0; i < cnt; i++) {
      uint16_t mask = (uint16_t)(unsigned char)fp_masks_bytes[i * 2] |
                      ((uint16_t)(unsigned char)fp_masks_bytes[i * 2 + 1] << 8);
      iface->fp_masks[i] = mask;
    }
  }
  co_init_iface_vtbl(iface);
  win32_gil_source_acquire();
  co_inc(&g_live_comobjs);
  return (uint64_t)(uintptr_t)&o->ifaces[0];
}

/* Multi-interface tear-off ctor (+1).
 * `iid_counts[k]` is # of IIDs for iface k; `iids16` is flat packed 16-byte IIDs.
 * `method_counts[k]` is # of methods; `inspectables[k]` is 0/1;
 * `fp_masks16` is flat packed uint16 fp_masks (sum(method_counts) * 2 bytes). */
uint64_t win32_comobj_new_multi(
    int32_t n_ifaces, moonbit_bytes_t iid_counts_bytes, moonbit_bytes_t iids16,
    moonbit_bytes_t method_counts_bytes, moonbit_bytes_t inspectables_bytes,
    moonbit_bytes_t fp_masks16, moonbit_string_t name, uint64_t slot) {
  if (n_ifaces <= 0 || n_ifaces > COMOBJ_MAX_IFACES) return 0;
  if (!iid_counts_bytes || !method_counts_bytes || !inspectables_bytes) return 0;
  if ((int32_t)Moonbit_array_length(iid_counts_bytes) < n_ifaces * 4 ||
      (int32_t)Moonbit_array_length(method_counts_bytes) < n_ifaces * 4 ||
      (int32_t)Moonbit_array_length(inspectables_bytes) < n_ifaces * 4) {
    return 0;
  }
  int32_t total_iids = 0, total_methods = 0;
  for (int32_t k = 0; k < n_ifaces; k++) {
    int32_t ni = 0, nm = 0, insp = 0;
    memcpy(&ni, iid_counts_bytes + k * 4, 4);
    memcpy(&nm, method_counts_bytes + k * 4, 4);
    memcpy(&insp, inspectables_bytes + k * 4, 4);
    int32_t base = insp ? 6 : 3;
    if (ni < 0 || ni > COMOBJ_MAX_IIDS || nm < 0 || base + nm > 3 + COMOBJ_MAX_SLOTS) {
      return 0;
    }
    total_iids += ni;
    total_methods += nm;
  }
  if (total_iids > 0 &&
      (!iids16 || (int32_t)Moonbit_array_length(iids16) < total_iids * 16)) {
    return 0;
  }
  comobj_root *o = co_alloc_root(n_ifaces, name, slot);
  if (o == NULL) return 0;

  int32_t iid_off = 0, m_off = 0;
  int32_t fp_avail = fp_masks16 ? (int32_t)Moonbit_array_length(fp_masks16) / 2 : 0;
  for (int32_t k = 0; k < n_ifaces; k++) {
    int32_t ni = 0, nm = 0, insp = 0;
    memcpy(&ni, iid_counts_bytes + k * 4, 4);
    memcpy(&nm, method_counts_bytes + k * 4, 4);
    memcpy(&insp, inspectables_bytes + k * 4, 4);
    co_iface_t *iface = &o->ifaces[k];
    iface->root = o;
    iface->iface_idx = k;
    iface->method_offset = m_off;
    iface->n_methods = nm;
    iface->inspectable = insp;
    iface->n_iids = ni;
    if (ni > 0) {
      memcpy(iface->iids, iids16 + (size_t)iid_off * 16, (size_t)ni * 16);
      iid_off += ni;
    }
    for (int32_t m = 0; m < nm; m++) {
      int32_t idx = m_off + m;
      if (idx < fp_avail) {
        uint16_t mask = (uint16_t)(unsigned char)fp_masks16[idx * 2] |
                        ((uint16_t)(unsigned char)fp_masks16[idx * 2 + 1] << 8);
        iface->fp_masks[m] = mask;
      }
    }
    m_off += nm;
    co_init_iface_vtbl(iface);
  }
  win32_gil_source_acquire();
  co_inc(&g_live_comobjs);
  return (uint64_t)(uintptr_t)&o->ifaces[0];
}

/* Return interface tear-off pointer `index` (borrowed; does NOT AddRef). */
uint64_t win32_comobj_iface_ptr(uint64_t raw, int32_t index) {
  co_iface_t *iface0 = (co_iface_t *)(uintptr_t)raw;
  if (iface0 == NULL || iface0->root == NULL) return 0;
  comobj_root *o = iface0->root;
  if (index < 0 || index >= o->n_ifaces) return 0;
  return (uint64_t)(uintptr_t)&o->ifaces[index];
}

/* Detach from MoonBit (ComObject::close): methods then fail with RO_E_CLOSED
 * and the GIL source is released. Idempotent. */
void win32_comobj_detach(uint64_t raw) {
  co_iface_t *iface0 = (co_iface_t *)(uintptr_t)raw;
  if (iface0 != NULL && iface0->root != NULL && co_xchg(&iface0->root->detached, 1) == 0) {
    win32_gil_source_release();
  }
}

/* ComObject::into_com: MoonBit gives up its handle; the closures stay
 * registered until the final Release, which unregisters them. */
void win32_comobj_hand_over(uint64_t raw) {
  co_iface_t *iface0 = (co_iface_t *)(uintptr_t)raw;
  if (iface0 != NULL && iface0->root != NULL) {
    co_xchg(&iface0->root->handed_over, 1);
  }
}

int32_t win32_comobj_refs(uint64_t raw) {
  co_iface_t *iface0 = (co_iface_t *)(uintptr_t)raw;
  return (iface0 == NULL || iface0->root == NULL) ? 0 : (int32_t)co_load(&iface0->root->refs);
}

int64_t win32_live_comobjs(void) {
  win32_drain_deferred_releases();
  return (int64_t)co_load(&g_live_comobjs);
}
