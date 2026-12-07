// GC-finalized OLE/COM RAII helpers: BSTR, VARIANT, PROPVARIANT, SAFEARRAY.
// On _WIN32, resolves SysAllocStringLen / SysFreeString / SysStringLen /
// VariantClear / SafeArray* from oleaut32.dll and PropVariantClear /
// CoTaskMemAlloc / CoTaskMemFree from ole32.dll lazily via LoadLibraryW +
// GetProcAddress (no static link dependency added to Win32Runtime).
// Off Windows, provides faithful in-memory mock implementations with exact
// Win64/ARM64 struct sizes and leak counters for host unit tests.

#include "runtime.h"
#include <moonbit.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#endif

static volatile int64_t g_live_bstrs = 0;
static volatile int64_t g_live_variants = 0;
static volatile int64_t g_live_propvariants = 0;
static volatile int64_t g_live_safearrays = 0;

static void ole_inc(volatile int64_t *p) {
#ifdef _WIN32
  InterlockedIncrement64(p);
#else
  __atomic_add_fetch(p, 1, __ATOMIC_SEQ_CST);
#endif
}

static void ole_dec(volatile int64_t *p) {
#ifdef _WIN32
  InterlockedDecrement64(p);
#else
  __atomic_sub_fetch(p, 1, __ATOMIC_SEQ_CST);
#endif
}

static int64_t ole_load(volatile int64_t *p) {
#ifdef _WIN32
  return InterlockedCompareExchange64(p, 0, 0);
#else
  return __atomic_load_n(p, __ATOMIC_SEQ_CST);
#endif
}

/* ----------------------------------------------------------------------------
 * Lazy Win32 DLL entry points (oleaut32.dll / ole32.dll)
 * ------------------------------------------------------------------------- */
#ifdef _WIN32
typedef uint16_t *(WINAPI *sys_alloc_len_fn)(const uint16_t *, uint32_t);
typedef void(WINAPI *sys_free_fn)(uint16_t *);
typedef uint32_t(WINAPI *sys_len_fn)(uint16_t *);
typedef int32_t(WINAPI *variant_clear_fn)(void *);
typedef int32_t(WINAPI *propvariant_clear_fn)(void *);
typedef void *(WINAPI *cotask_alloc_fn)(size_t);
typedef void(WINAPI *cotask_free_fn)(void *);
typedef void *(WINAPI *sa_create_vec_fn)(uint16_t, int32_t, uint32_t);
typedef int32_t(WINAPI *sa_destroy_fn)(void *);
typedef int32_t(WINAPI *sa_access_fn)(void *, void **);
typedef int32_t(WINAPI *sa_unaccess_fn)(void *);
typedef int32_t(WINAPI *sa_get_bound_fn)(void *, uint32_t, int32_t *);
typedef int32_t(WINAPI *sa_get_vt_fn)(void *, uint16_t *);

static INIT_ONCE g_ole_api_once = INIT_ONCE_STATIC_INIT;
static sys_alloc_len_fn g_sys_alloc_len = NULL;
static sys_free_fn g_sys_free = NULL;
static sys_len_fn g_sys_len = NULL;
static variant_clear_fn g_variant_clear = NULL;
static propvariant_clear_fn g_propvariant_clear = NULL;
static cotask_alloc_fn g_cotask_alloc = NULL;
static sa_create_vec_fn g_sa_create_vec = NULL;
static sa_destroy_fn g_sa_destroy = NULL;
static sa_access_fn g_sa_access = NULL;
static sa_unaccess_fn g_sa_unaccess = NULL;
static sa_get_bound_fn g_sa_get_lbound = NULL;
static sa_get_bound_fn g_sa_get_ubound = NULL;
static sa_get_vt_fn g_sa_get_vt = NULL;

static BOOL CALLBACK ole_api_init_cb(PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  HMODULE m_oleaut = LoadLibraryExW(L"oleaut32.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  if (m_oleaut != NULL) {
    g_sys_alloc_len = (sys_alloc_len_fn)(void *)GetProcAddress(m_oleaut, "SysAllocStringLen");
    g_sys_free = (sys_free_fn)(void *)GetProcAddress(m_oleaut, "SysFreeString");
    g_sys_len = (sys_len_fn)(void *)GetProcAddress(m_oleaut, "SysStringLen");
    g_variant_clear = (variant_clear_fn)(void *)GetProcAddress(m_oleaut, "VariantClear");
    g_sa_create_vec = (sa_create_vec_fn)(void *)GetProcAddress(m_oleaut, "SafeArrayCreateVector");
    g_sa_destroy = (sa_destroy_fn)(void *)GetProcAddress(m_oleaut, "SafeArrayDestroy");
    g_sa_access = (sa_access_fn)(void *)GetProcAddress(m_oleaut, "SafeArrayAccessData");
    g_sa_unaccess = (sa_unaccess_fn)(void *)GetProcAddress(m_oleaut, "SafeArrayUnaccessData");
    g_sa_get_lbound = (sa_get_bound_fn)(void *)GetProcAddress(m_oleaut, "SafeArrayGetLBound");
    g_sa_get_ubound = (sa_get_bound_fn)(void *)GetProcAddress(m_oleaut, "SafeArrayGetUBound");
    g_sa_get_vt = (sa_get_vt_fn)(void *)GetProcAddress(m_oleaut, "SafeArrayGetVartype");
  }
  HMODULE m_ole32 = LoadLibraryExW(L"ole32.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  if (m_ole32 != NULL) {
    g_propvariant_clear =
        (propvariant_clear_fn)(void *)GetProcAddress(m_ole32, "PropVariantClear");
    g_cotask_alloc = (cotask_alloc_fn)(void *)GetProcAddress(m_ole32, "CoTaskMemAlloc");
  }
  return TRUE;
}

static void ole_ensure_api(void) {
  InitOnceExecuteOnce(&g_ole_api_once, ole_api_init_cb, NULL, NULL);
}

static uint16_t *win_sys_alloc_len(const uint16_t *s, uint32_t n) {
  ole_ensure_api();
  return g_sys_alloc_len ? g_sys_alloc_len(s, n) : NULL;
}
static void win_sys_free(uint16_t *b) {
  if (!b) return;
  ole_ensure_api();
  if (g_sys_free) g_sys_free(b);
}
static uint32_t win_sys_len(uint16_t *b) {
  if (!b) return 0;
  ole_ensure_api();
  return g_sys_len ? g_sys_len(b) : 0;
}
static int32_t win_variant_clear(void *v) {
  ole_ensure_api();
  return g_variant_clear ? g_variant_clear(v) : 0;
}
static int32_t win_propvariant_clear(void *v) {
  ole_ensure_api();
  return g_propvariant_clear ? g_propvariant_clear(v) : 0;
}
static void *win_cotask_alloc(size_t n) {
  ole_ensure_api();
  return g_cotask_alloc ? g_cotask_alloc(n) : NULL;
}
static void *win_sa_create_vector(uint16_t vt, int32_t lbound, uint32_t count) {
  ole_ensure_api();
  return g_sa_create_vec ? g_sa_create_vec(vt, lbound, count) : NULL;
}
static int32_t win_sa_destroy(void *psa) {
  if (!psa) return 0;
  ole_ensure_api();
  return g_sa_destroy ? g_sa_destroy(psa) : 0;
}
static int32_t win_sa_access(void *psa, void **pdata) {
  ole_ensure_api();
  return g_sa_access ? g_sa_access(psa, pdata) : (int32_t)0x80004001u;
}
static int32_t win_sa_unaccess(void *psa) {
  ole_ensure_api();
  return g_sa_unaccess ? g_sa_unaccess(psa) : (int32_t)0x80004001u;
}
static int32_t win_sa_get_lbound(void *psa, uint32_t dim, int32_t *out) {
  ole_ensure_api();
  return g_sa_get_lbound ? g_sa_get_lbound(psa, dim, out) : (int32_t)0x80004001u;
}
static int32_t win_sa_get_ubound(void *psa, uint32_t dim, int32_t *out) {
  ole_ensure_api();
  return g_sa_get_ubound ? g_sa_get_ubound(psa, dim, out) : (int32_t)0x80004001u;
}
static int32_t win_sa_get_vartype(void *psa, uint16_t *out) {
  ole_ensure_api();
  return g_sa_get_vt ? g_sa_get_vt(psa, out) : (int32_t)0x80004001u;
}
#else
/* Host mock BSTR: [uint32_t byte_len][uint16_t data[n + 1]] */
static uint16_t *win_sys_alloc_len(const uint16_t *s, uint32_t n) {
  uint32_t byte_len = n * 2u;
  uint8_t *blk = (uint8_t *)malloc(4u + (size_t)byte_len + 2u);
  if (!blk) return NULL;
  memcpy(blk, &byte_len, 4);
  uint16_t *chars = (uint16_t *)(blk + 4);
  if (n > 0 && s != NULL) {
    memcpy(chars, s, byte_len);
  }
  chars[n] = 0;
  return chars;
}
static void win_sys_free(uint16_t *b) {
  if (b != NULL) {
    free(((uint8_t *)b) - 4);
  }
}
static uint32_t win_sys_len(uint16_t *b) {
  if (b == NULL) return 0;
  uint32_t byte_len = 0;
  memcpy(&byte_len, ((const uint8_t *)b) - 4, 4);
  return byte_len / 2u;
}
static void *win_cotask_alloc(size_t n) { return malloc(n ? n : 1); }

typedef struct {
  uint16_t cDims;
  uint16_t fFeatures;
  uint32_t cbElements;
  uint32_t cLocks;
  void *pvData;
  uint32_t cElements;
  int32_t lLbound;
  uint16_t vt;
} mock_safearray_t;

static void *win_sa_create_vector(uint16_t vt, int32_t lbound, uint32_t count) {
  uint32_t elem_sz = 8;
  if (vt == 2 || vt == 11 || vt == 18) elem_sz = 2;
  else if (vt == 3 || vt == 4 || vt == 19 || vt == 22 || vt == 23) elem_sz = 4;
  else if (vt == 16 || vt == 17) elem_sz = 1;
  mock_safearray_t *sa = (mock_safearray_t *)calloc(1, sizeof(mock_safearray_t));
  if (!sa) return NULL;
  sa->cDims = 1;
  sa->cbElements = elem_sz;
  sa->cElements = count;
  sa->lLbound = lbound;
  sa->vt = vt;
  sa->pvData = calloc(count ? count : 1u, elem_sz);
  if (!sa->pvData) {
    free(sa);
    return NULL;
  }
  return sa;
}
static int32_t win_sa_destroy(void *psa) {
  mock_safearray_t *sa = (mock_safearray_t *)psa;
  if (!sa) return 0;
  if (sa->vt == 8 && sa->pvData) { /* VT_BSTR */
    uint16_t **arr = (uint16_t **)sa->pvData;
    for (uint32_t i = 0; i < sa->cElements; i++) {
      if (arr[i]) win_sys_free(arr[i]);
    }
  } else if ((sa->vt == 9 || sa->vt == 13) && sa->pvData) { /* VT_DISPATCH / VT_UNKNOWN */
    void **arr = (void **)sa->pvData;
    typedef uint32_t (*rel_fn)(void *);
    for (uint32_t i = 0; i < sa->cElements; i++) {
      if (arr[i]) {
        void **vtbl = *(void ***)arr[i];
        ((rel_fn)vtbl[2])(arr[i]);
      }
    }
  }
  free(sa->pvData);
  free(sa);
  return 0;
}
static int32_t win_sa_access(void *psa, void **pdata) {
  mock_safearray_t *sa = (mock_safearray_t *)psa;
  if (!sa || !pdata) return (int32_t)0x80070057u;
  sa->cLocks++;
  *pdata = sa->pvData;
  return 0;
}
static int32_t win_sa_unaccess(void *psa) {
  mock_safearray_t *sa = (mock_safearray_t *)psa;
  if (!sa) return (int32_t)0x80070057u;
  if (sa->cLocks > 0) sa->cLocks--;
  return 0;
}
static int32_t win_sa_get_lbound(void *psa, uint32_t dim, int32_t *out) {
  mock_safearray_t *sa = (mock_safearray_t *)psa;
  if (!sa || !out || dim != 1) return (int32_t)0x80070057u;
  *out = sa->lLbound;
  return 0;
}
static int32_t win_sa_get_ubound(void *psa, uint32_t dim, int32_t *out) {
  mock_safearray_t *sa = (mock_safearray_t *)psa;
  if (!sa || !out || dim != 1) return (int32_t)0x80070057u;
  *out = sa->lLbound + (int32_t)sa->cElements - 1;
  return 0;
}
static int32_t win_sa_get_vartype(void *psa, uint16_t *out) {
  mock_safearray_t *sa = (mock_safearray_t *)psa;
  if (!sa || !out) return (int32_t)0x80070057u;
  *out = sa->vt;
  return 0;
}
static int32_t win_variant_clear(void *v) {
  uint8_t *b = (uint8_t *)v;
  uint16_t vt = 0;
  uint64_t val = 0;
  memcpy(&vt, b, 2);
  memcpy(&val, b + 8, 8);
  if (vt == 8 && val != 0) {
    win_sys_free((uint16_t *)(uintptr_t)val);
  } else if ((vt == 9 || vt == 13) && val != 0) {
    void *punk = (void *)(uintptr_t)val;
    typedef uint32_t (*rel_fn)(void *);
    void **vtbl = *(void ***)punk;
    ((rel_fn)vtbl[2])(punk);
  } else if ((vt & 0x2000u) && val != 0) {
    win_sa_destroy((void *)(uintptr_t)val);
  }
  memset(b, 0, 24);
  return 0;
}
static int32_t win_propvariant_clear(void *v) {
  uint8_t *b = (uint8_t *)v;
  uint16_t vt = 0;
  uint64_t val = 0;
  memcpy(&vt, b, 2);
  memcpy(&val, b + 8, 8);
  if (vt == 31 && val != 0) { /* VT_LPWSTR */
    free((void *)(uintptr_t)val);
  } else if (vt == 8 && val != 0) {
    win_sys_free((uint16_t *)(uintptr_t)val);
  } else if ((vt == 9 || vt == 13) && val != 0) {
    void *punk = (void *)(uintptr_t)val;
    typedef uint32_t (*rel_fn)(void *);
    void **vtbl = *(void ***)punk;
    ((rel_fn)vtbl[2])(punk);
  }
  memset(b, 0, 24);
  return 0;
}
#endif

/* ----------------------------------------------------------------------------
 * BSTR
 * ------------------------------------------------------------------------- */
typedef struct {
  uint16_t *raw;
} win32_bstr_t;

static void win32_bstr_finalize(void *p) {
  win32_bstr_t *b = (win32_bstr_t *)p;
  if (b && b->raw != NULL) {
    uint16_t *r = b->raw;
    b->raw = NULL;
    ole_dec(&g_live_bstrs);
    win_sys_free(r);
  }
}

void *win32_bstr_from_raw(uint64_t raw) {
  win32_bstr_t *b = (win32_bstr_t *)moonbit_make_external_object(
      win32_bstr_finalize, sizeof(win32_bstr_t));
  b->raw = (uint16_t *)(uintptr_t)raw;
  if (b->raw != NULL) ole_inc(&g_live_bstrs);
  return b;
}

void *win32_bstr_from_string(moonbit_string_t s) {
  int32_t len = s ? (int32_t)Moonbit_array_length(s) : 0;
  uint16_t *raw = win_sys_alloc_len((const uint16_t *)s, (uint32_t)len);
  return win32_bstr_from_raw((uint64_t)(uintptr_t)raw);
}

void *win32_bstr_from_string_slice(
    moonbit_string_t s, int32_t offset, int32_t len) {
  int32_t total = s ? (int32_t)Moonbit_array_length(s) : 0;
  if (s == NULL || offset < 0 || offset >= total || len <= 0) {
    uint16_t *raw = win_sys_alloc_len(NULL, 0);
    return win32_bstr_from_raw((uint64_t)(uintptr_t)raw);
  }
  int32_t avail = total - offset;
  int32_t n = len < avail ? len : avail;
  uint16_t *raw = win_sys_alloc_len((const uint16_t *)s + offset, (uint32_t)n);
  return win32_bstr_from_raw((uint64_t)(uintptr_t)raw);
}

moonbit_string_t win32_bstr_to_string(void *obj) {
  win32_bstr_t *b = (win32_bstr_t *)obj;
  if (!b || !b->raw) return moonbit_make_string_raw(0);
  uint32_t len = win_sys_len(b->raw);
  if (len == 0) return moonbit_make_string_raw(0);
  moonbit_string_t out = moonbit_make_string_raw((int32_t)len);
  memcpy(out, b->raw, (size_t)len * 2);
  return out;
}

int32_t win32_bstr_len(void *obj) {
  win32_bstr_t *b = (win32_bstr_t *)obj;
  if (!b || !b->raw) return 0;
  return (int32_t)win_sys_len(b->raw);
}

uint64_t win32_bstr_raw_ptr(void *obj) {
  win32_bstr_t *b = (win32_bstr_t *)obj;
  return b ? (uint64_t)(uintptr_t)b->raw : 0;
}

uint64_t win32_bstr_into_raw(void *obj) {
  win32_bstr_t *b = (win32_bstr_t *)obj;
  if (!b || !b->raw) return 0;
  uint64_t raw = (uint64_t)(uintptr_t)b->raw;
  b->raw = NULL;
  ole_dec(&g_live_bstrs);
  return raw;
}

void win32_bstr_free(void *obj) { win32_bstr_finalize(obj); }

int32_t win32_live_bstrs(void) { return (int32_t)ole_load(&g_live_bstrs); }

/* ----------------------------------------------------------------------------
 * VARIANT / PROPVARIANT (24-byte struct on x64 / ARM64)
 * ------------------------------------------------------------------------- */
typedef struct {
  uint8_t data[24];
  int32_t alive;
  int32_t _pad; /* Keep sizeof % 8 == 0 for moonbit_make_external_object trailing finalize ptr. */
} win32_variant_t;
_Static_assert(sizeof(win32_variant_t) % 8 == 0, "win32_variant_t must be 8-byte aligned");

static int ole_variant_may_hold_com(const uint8_t data[24]) {
  uint16_t vt = 0;
  memcpy(&vt, data, 2);
  uint16_t base = (uint16_t)(vt & 0x0FFFu);
  return base == 9u /* VT_DISPATCH */ ||
         base == 13u /* VT_UNKNOWN */ ||
         base == 12u /* VT_VARIANT */ ||
         (vt & 0x2000u) != 0u /* VT_ARRAY */ ||
         (vt & 0x1000u) != 0u /* VT_VECTOR */ ||
         (vt & 0x4000u) != 0u /* VT_BYREF */;
}

static void ole_defer_variant_clear_cb(void *ctx) {
  if (ctx == NULL) return;
  (void)win_variant_clear(ctx);
  free(ctx);
}

static void ole_defer_propvariant_clear_cb(void *ctx) {
  if (ctx == NULL) return;
  (void)win_propvariant_clear(ctx);
  free(ctx);
}

static void ole_defer_sa_destroy_cb(void *psa) {
  if (psa == NULL) return;
  (void)win_sa_destroy(psa);
}

static void ole_clear_variant_explicit(uint8_t data[24]) {
  uint8_t tmp[24];
  memcpy(tmp, data, 24);
  memset(data, 0, 24);
  if (ole_variant_may_hold_com(tmp)) {
    int32_t tok = win32_gil_release();
    (void)win_variant_clear(tmp);
    win32_gil_restore(tok);
  } else {
    (void)win_variant_clear(tmp);
  }
}

static void ole_clear_propvariant_explicit(uint8_t data[24]) {
  uint8_t tmp[24];
  memcpy(tmp, data, 24);
  memset(data, 0, 24);
  if (ole_variant_may_hold_com(tmp)) {
    int32_t tok = win32_gil_release();
    (void)win_propvariant_clear(tmp);
    win32_gil_restore(tok);
  } else {
    (void)win_propvariant_clear(tmp);
  }
}

static void win32_variant_finalize(void *p) {
  win32_variant_t *v = (win32_variant_t *)p;
  if (v && v->alive) {
    v->alive = 0;
    ole_dec(&g_live_variants);
    if (ole_variant_may_hold_com(v->data)) {
      uint8_t *copy = (uint8_t *)malloc(24);
      if (copy != NULL) {
        memcpy(copy, v->data, 24);
        memset(v->data, 0, 24);
        win32_defer_same_thread(copy, ole_defer_variant_clear_cb);
      } else {
        memset(v->data, 0, 24);
      }
    } else {
      (void)win_variant_clear(v->data);
    }
  }
}

static void win32_propvariant_finalize(void *p) {
  win32_variant_t *v = (win32_variant_t *)p;
  if (v && v->alive) {
    v->alive = 0;
    ole_dec(&g_live_propvariants);
    if (ole_variant_may_hold_com(v->data)) {
      uint8_t *copy = (uint8_t *)malloc(24);
      if (copy != NULL) {
        memcpy(copy, v->data, 24);
        memset(v->data, 0, 24);
        win32_defer_same_thread(copy, ole_defer_propvariant_clear_cb);
      } else {
        memset(v->data, 0, 24);
      }
    } else {
      (void)win_propvariant_clear(v->data);
    }
  }
}

void *win32_variant_new(void) {
  win32_variant_t *v = (win32_variant_t *)moonbit_make_external_object(
      win32_variant_finalize, sizeof(win32_variant_t));
  memset(v->data, 0, 24);
  v->alive = 1;
  ole_inc(&g_live_variants);
  return v;
}

void win32_variant_clear(void *obj) {
  win32_variant_t *v = (win32_variant_t *)obj;
  if (v && v->alive) {
    ole_clear_variant_explicit(v->data);
  }
  win32_drain_deferred_releases();
}

void win32_variant_drop(void *obj) {
  win32_variant_t *v = (win32_variant_t *)obj;
  if (v && v->alive) {
    v->alive = 0;
    ole_dec(&g_live_variants);
    ole_clear_variant_explicit(v->data);
  }
  win32_drain_deferred_releases();
}

uint64_t win32_variant_ptr(void *obj) {
  win32_variant_t *v = (win32_variant_t *)obj;
  return (v && v->alive) ? (uint64_t)(uintptr_t)v->data : 0;
}

int32_t win32_variant_get_vt(void *obj) {
  win32_variant_t *v = (win32_variant_t *)obj;
  if (!v || !v->alive) return 0;
  uint16_t vt = 0;
  memcpy(&vt, v->data, 2);
  return (int32_t)vt;
}

void win32_variant_set_u64(void *obj, int32_t vt, uint64_t val) {
  win32_variant_t *v = (win32_variant_t *)obj;
  if (!v || !v->alive) return;
  ole_clear_variant_explicit(v->data);
  uint16_t vt16 = (uint16_t)vt;
  memcpy(v->data, &vt16, 2);
  memcpy(v->data + 8, &val, 8);
}

uint64_t win32_variant_get_u64(void *obj) {
  win32_variant_t *v = (win32_variant_t *)obj;
  if (!v || !v->alive) return 0;
  uint64_t val = 0;
  memcpy(&val, v->data + 8, 8);
  return val;
}

int32_t win32_variant_set_bstr(void *obj, moonbit_string_t s) {
  win32_variant_t *v = (win32_variant_t *)obj;
  if (!v || !v->alive) return (int32_t)0x80004003u;
  int32_t len = s ? (int32_t)Moonbit_array_length(s) : 0;
  uint16_t *b = win_sys_alloc_len((const uint16_t *)s, (uint32_t)len);
  if (!b) return (int32_t)0x8007000Eu;
  ole_clear_variant_explicit(v->data);
  uint16_t vt = 8; /* VT_BSTR */
  uint64_t ptr = (uint64_t)(uintptr_t)b;
  memcpy(v->data, &vt, 2);
  memcpy(v->data + 8, &ptr, 8);
  return 0;
}

moonbit_string_t win32_variant_get_string(void *obj) {
  win32_variant_t *v = (win32_variant_t *)obj;
  if (!v || !v->alive) return moonbit_make_string_raw(0);
  uint16_t vt = 0;
  uint64_t ptr = 0;
  memcpy(&vt, v->data, 2);
  memcpy(&ptr, v->data + 8, 8);
  if (vt == 8 && ptr != 0) {
    uint16_t *b = (uint16_t *)(uintptr_t)ptr;
    uint32_t len = win_sys_len(b);
    if (len == 0) return moonbit_make_string_raw(0);
    moonbit_string_t out = moonbit_make_string_raw((int32_t)len);
    memcpy(out, b, (size_t)len * 2);
    return out;
  }
  if (vt == 31 && ptr != 0) { /* VT_LPWSTR */
    const uint16_t *w = (const uint16_t *)(uintptr_t)ptr;
    uint32_t len = 0;
    while (w[len] != 0) len++;
    if (len == 0) return moonbit_make_string_raw(0);
    moonbit_string_t out = moonbit_make_string_raw((int32_t)len);
    memcpy(out, w, (size_t)len * 2);
    return out;
  }
  return moonbit_make_string_raw(0);
}

int32_t win32_live_variants(void) {
  win32_drain_deferred_releases();
  return (int32_t)ole_load(&g_live_variants);
}

void *win32_propvariant_new(void) {
  win32_variant_t *v = (win32_variant_t *)moonbit_make_external_object(
      win32_propvariant_finalize, sizeof(win32_variant_t));
  memset(v->data, 0, 24);
  v->alive = 1;
  ole_inc(&g_live_propvariants);
  return v;
}

void win32_propvariant_clear(void *obj) {
  win32_variant_t *v = (win32_variant_t *)obj;
  if (v && v->alive) {
    ole_clear_propvariant_explicit(v->data);
  }
  win32_drain_deferred_releases();
}

void win32_propvariant_drop(void *obj) {
  win32_variant_t *v = (win32_variant_t *)obj;
  if (v && v->alive) {
    v->alive = 0;
    ole_dec(&g_live_propvariants);
    ole_clear_propvariant_explicit(v->data);
  }
  win32_drain_deferred_releases();
}

void win32_propvariant_set_u64(void *obj, int32_t vt, uint64_t val) {
  win32_variant_t *v = (win32_variant_t *)obj;
  if (!v || !v->alive) return;
  ole_clear_propvariant_explicit(v->data);
  uint16_t vt16 = (uint16_t)vt;
  memcpy(v->data, &vt16, 2);
  memcpy(v->data + 8, &val, 8);
}

int32_t win32_propvariant_set_lpwstr(void *obj, moonbit_string_t s) {
  win32_variant_t *v = (win32_variant_t *)obj;
  if (!v || !v->alive) return (int32_t)0x80004003u;
  int32_t len = s ? (int32_t)Moonbit_array_length(s) : 0;
  uint16_t *w = (uint16_t *)win_cotask_alloc(((size_t)len + 1u) * 2u);
  if (!w) return (int32_t)0x8007000Eu;
  if (len > 0) memcpy(w, s, (size_t)len * 2u);
  w[len] = 0;
  ole_clear_propvariant_explicit(v->data);
  uint16_t vt = 31; /* VT_LPWSTR */
  uint64_t ptr = (uint64_t)(uintptr_t)w;
  memcpy(v->data, &vt, 2);
  memcpy(v->data + 8, &ptr, 8);
  return 0;
}

int32_t win32_propvariant_set_bstr(void *obj, moonbit_string_t s) {
  win32_variant_t *v = (win32_variant_t *)obj;
  if (!v || !v->alive) return (int32_t)0x80004003u;
  int32_t len = s ? (int32_t)Moonbit_array_length(s) : 0;
  uint16_t *b = win_sys_alloc_len((const uint16_t *)s, (uint32_t)len);
  if (!b) return (int32_t)0x8007000Eu;
  ole_clear_propvariant_explicit(v->data);
  uint16_t vt = 8; /* VT_BSTR */
  uint64_t ptr = (uint64_t)(uintptr_t)b;
  memcpy(v->data, &vt, 2);
  memcpy(v->data + 8, &ptr, 8);
  return 0;
}

int32_t win32_live_propvariants(void) {
  win32_drain_deferred_releases();
  return (int32_t)ole_load(&g_live_propvariants);
}

/* ----------------------------------------------------------------------------
 * SAFEARRAY
 * ------------------------------------------------------------------------- */
typedef struct {
  void *psa;
} win32_safearray_t;

static void win32_safearray_finalize(void *p) {
  win32_safearray_t *s = (win32_safearray_t *)p;
  if (s && s->psa != NULL) {
    void *psa = s->psa;
    s->psa = NULL;
    ole_dec(&g_live_safearrays);
    /* Defer SafeArrayDestroy to same thread outside Perceus decref (elements
     * may hold VT_UNKNOWN / VT_DISPATCH / VT_VARIANT COM pointers). */
    win32_defer_same_thread(psa, ole_defer_sa_destroy_cb);
  }
}

void *win32_safearray_from_raw(uint64_t raw) {
  win32_safearray_t *s = (win32_safearray_t *)moonbit_make_external_object(
      win32_safearray_finalize, sizeof(win32_safearray_t));
  s->psa = (void *)(uintptr_t)raw;
  if (s->psa != NULL) ole_inc(&g_live_safearrays);
  return s;
}

void *win32_safearray_create_vector(int32_t vt, int32_t len) {
  if (len < 0 || len > (INT32_MAX / 16)) {
    return win32_safearray_from_raw(0);
  }
  void *psa = win_sa_create_vector((uint16_t)vt, 0, (uint32_t)len);
  return win32_safearray_from_raw((uint64_t)(uintptr_t)psa);
}

int32_t win32_safearray_len(void *obj) {
  win32_safearray_t *s = (win32_safearray_t *)obj;
  if (!s || !s->psa) return 0;
  int32_t lb = 0, ub = -1;
  if (win_sa_get_lbound(s->psa, 1, &lb) < 0) return 0;
  if (win_sa_get_ubound(s->psa, 1, &ub) < 0) return 0;
  return ub >= lb ? (ub - lb + 1) : 0;
}

int32_t win32_safearray_vartype(void *obj) {
  win32_safearray_t *s = (win32_safearray_t *)obj;
  if (!s || !s->psa) return 0;
  uint16_t vt = 0;
  if (win_sa_get_vartype(s->psa, &vt) < 0) return 0;
  return (int32_t)vt;
}

uint64_t win32_safearray_raw_ptr(void *obj) {
  win32_safearray_t *s = (win32_safearray_t *)obj;
  return s ? (uint64_t)(uintptr_t)s->psa : 0;
}

uint64_t win32_safearray_into_raw(void *obj) {
  win32_safearray_t *s = (win32_safearray_t *)obj;
  if (!s || !s->psa) return 0;
  uint64_t raw = (uint64_t)(uintptr_t)s->psa;
  s->psa = NULL;
  ole_dec(&g_live_safearrays);
  return raw;
}

void win32_safearray_destroy(void *obj) {
  win32_safearray_t *s = (win32_safearray_t *)obj;
  if (s && s->psa != NULL) {
    void *psa = s->psa;
    s->psa = NULL;
    ole_dec(&g_live_safearrays);
    int32_t tok = win32_gil_release();
    (void)win_sa_destroy(psa);
    win32_gil_restore(tok);
  }
  win32_drain_deferred_releases();
}

static int sa_index_valid(void *psa, int32_t idx) {
  if (psa == NULL || idx < 0) return 0;
  int32_t lb = 0, ub = -1;
  if (win_sa_get_lbound(psa, 1, &lb) < 0) return 0;
  if (win_sa_get_ubound(psa, 1, &ub) < 0) return 0;
  if (ub < lb) return 0;
  int64_t len = (int64_t)ub - (int64_t)lb + 1;
  return (int64_t)idx < len;
}

static int sa_is_i32_vt(uint16_t vt) {
  return vt == 3u /* VT_I4 */ || vt == 19u /* VT_UI4 */ ||
         vt == 22u /* VT_INT */ || vt == 23u /* VT_UINT */;
}

int32_t win32_safearray_set_i32(void *obj, int32_t idx, int32_t val) {
  win32_safearray_t *s = (win32_safearray_t *)obj;
  if (!s || !s->psa) return (int32_t)0x80004003u;
  uint16_t vt = 0;
  if (win_sa_get_vartype(s->psa, &vt) < 0 || !sa_is_i32_vt(vt) ||
      !sa_index_valid(s->psa, idx)) {
    return (int32_t)0x80070057u; /* E_INVALIDARG */
  }
  void *pdata = NULL;
  int32_t hr = win_sa_access(s->psa, &pdata);
  if (hr < 0) return hr;
  ((int32_t *)pdata)[idx] = val;
  return win_sa_unaccess(s->psa);
}

int32_t win32_safearray_get_i32(void *obj, int32_t idx) {
  win32_safearray_t *s = (win32_safearray_t *)obj;
  if (!s || !s->psa) return 0;
  uint16_t vt = 0;
  if (win_sa_get_vartype(s->psa, &vt) < 0 || !sa_is_i32_vt(vt) ||
      !sa_index_valid(s->psa, idx)) {
    return 0;
  }
  void *pdata = NULL;
  if (win_sa_access(s->psa, &pdata) < 0) return 0;
  int32_t v = ((int32_t *)pdata)[idx];
  (void)win_sa_unaccess(s->psa);
  return v;
}

int32_t win32_safearray_set_bstr(void *obj, int32_t idx, moonbit_string_t str) {
  win32_safearray_t *s = (win32_safearray_t *)obj;
  if (!s || !s->psa) return (int32_t)0x80004003u;
  uint16_t vt = 0;
  if (win_sa_get_vartype(s->psa, &vt) < 0 || vt != 8u /* VT_BSTR */ ||
      !sa_index_valid(s->psa, idx)) {
    return (int32_t)0x80070057u; /* E_INVALIDARG */
  }
  int32_t len = str ? (int32_t)Moonbit_array_length(str) : 0;
  uint16_t *b = win_sys_alloc_len((const uint16_t *)str, (uint32_t)len);
  if (!b) return (int32_t)0x8007000Eu;
  void *pdata = NULL;
  int32_t hr = win_sa_access(s->psa, &pdata);
  if (hr < 0) {
    win_sys_free(b);
    return hr;
  }
  uint16_t **arr = (uint16_t **)pdata;
  if (arr[idx]) win_sys_free(arr[idx]);
  arr[idx] = b;
  return win_sa_unaccess(s->psa);
}

moonbit_string_t win32_safearray_get_bstr(void *obj, int32_t idx) {
  win32_safearray_t *s = (win32_safearray_t *)obj;
  if (!s || !s->psa) return moonbit_make_string_raw(0);
  uint16_t vt = 0;
  if (win_sa_get_vartype(s->psa, &vt) < 0 || vt != 8u /* VT_BSTR */ ||
      !sa_index_valid(s->psa, idx)) {
    return moonbit_make_string_raw(0);
  }
  void *pdata = NULL;
  if (win_sa_access(s->psa, &pdata) < 0) return moonbit_make_string_raw(0);
  uint16_t *b = ((uint16_t **)pdata)[idx];
  uint32_t len = b ? win_sys_len(b) : 0;
  moonbit_string_t out = moonbit_make_string_raw((int32_t)len);
  if (len > 0 && b != NULL) memcpy(out, b, (size_t)len * 2u);
  (void)win_sa_unaccess(s->psa);
  return out;
}

int32_t win32_live_safearrays(void) {
  win32_drain_deferred_releases();
  return (int32_t)ole_load(&g_live_safearrays);
}
