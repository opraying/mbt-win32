/*
 * Lazy runtime d3d12.dll loader and x64 C11 COM ABI helpers.
 * Zero static d3d12.lib link flags required.
 *
 * Written in strict C11 (/std:c11 on MSVC, -std=c11 on Clang).
 */
#include <moonbit.h>
#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#define WIN32_D3D12_CALL __stdcall
#else
#define WIN32_D3D12_CALL
#endif

extern int32_t win32_gil_release(void);
extern void win32_gil_restore(int32_t token);

#define D3D12_HR_E_NOTIMPL ((int32_t)0x80004001u)
#define D3D12_HR_E_POINTER ((int32_t)0x80004003u)
#define D3D12_HR_E_INVALIDARG ((int32_t)0x80070057u)
#define D3D12_HR_E_FAIL ((int32_t)0x80004005u)

/* Exact MSVC x64 D3D12 struct layouts verified against Windows SDK d3d12.h. */
typedef struct {
  int32_t type;
  int32_t priority;
  uint32_t flags;
  uint32_t node_mask;
} d3d12_command_queue_desc_t;

typedef struct {
  int32_t type;
  uint32_t num_descriptors;
  uint32_t flags;
  uint32_t node_mask;
} d3d12_descriptor_heap_desc_t;

typedef struct {
  int32_t type;
  int32_t cpu_page_property;
  int32_t memory_pool_preference;
  uint32_t creation_node_mask;
  uint32_t visible_node_mask;
} d3d12_heap_properties_t;

typedef struct {
  int32_t dimension;
  uint64_t alignment;
  uint64_t width;
  uint32_t height;
  uint16_t depth_or_array_size;
  uint16_t mip_levels;
  uint32_t format;
  uint32_t sample_count;
  uint32_t sample_quality;
  int32_t layout;
  uint32_t flags;
} d3d12_resource_desc_t;

typedef struct {
  uint32_t num_parameters;
  const void *p_parameters;
  uint32_t num_static_samplers;
  const void *p_static_samplers;
  uint32_t flags;
} d3d12_root_signature_desc_t;

typedef struct {
  void *p_resource;
  uint32_t subresource;
  uint32_t state_before;
  uint32_t state_after;
} d3d12_resource_transition_barrier_t;

typedef struct {
  int32_t type;
  uint32_t flags;
  d3d12_resource_transition_barrier_t transition;
} d3d12_resource_barrier_t;

typedef struct {
  uintptr_t ptr;
} d3d12_cpu_descriptor_handle_t;

typedef struct {
  uint64_t ptr;
} d3d12_gpu_descriptor_handle_t;

typedef struct {
  uint32_t low_part;
  int32_t high_part;
} d3d12_luid_t;

_Static_assert(sizeof(d3d12_command_queue_desc_t) == 16, "D3D12_COMMAND_QUEUE_DESC size");
_Static_assert(sizeof(d3d12_descriptor_heap_desc_t) == 16, "D3D12_DESCRIPTOR_HEAP_DESC size");
_Static_assert(sizeof(d3d12_heap_properties_t) == 20, "D3D12_HEAP_PROPERTIES size");
_Static_assert(sizeof(d3d12_resource_desc_t) == 56, "D3D12_RESOURCE_DESC size");
_Static_assert(offsetof(d3d12_resource_desc_t, alignment) == 8, "D3D12_RESOURCE_DESC.Alignment");
_Static_assert(offsetof(d3d12_resource_desc_t, flags) == 48, "D3D12_RESOURCE_DESC.Flags");
_Static_assert(sizeof(d3d12_root_signature_desc_t) == 40, "D3D12_ROOT_SIGNATURE_DESC size");
_Static_assert(sizeof(d3d12_resource_barrier_t) == 32, "D3D12_RESOURCE_BARRIER size");

typedef int32_t(WIN32_D3D12_CALL *pfn_D3D12CreateDevice)(
    void *adapter, int32_t min_feature_level, const uint8_t *riid,
    void **pp_device);
typedef int32_t(WIN32_D3D12_CALL *pfn_D3D12GetDebugInterface)(
    const uint8_t *riid, void **ppv_debug);
typedef int32_t(WIN32_D3D12_CALL *pfn_D3D12SerializeRootSignature)(
    const d3d12_root_signature_desc_t *p_root_sig_desc, int32_t version,
    void **pp_blob, void **pp_error_blob);

typedef struct {
  pfn_D3D12CreateDevice create_device;
  pfn_D3D12GetDebugInterface get_debug_interface;
  pfn_D3D12SerializeRootSignature serialize_root_signature;
} win32_d3d12_api_t;

static win32_d3d12_api_t g_d3d12;
static int32_t g_d3d12_ready = 0;

#ifdef _WIN32
static INIT_ONCE g_d3d12_once = INIT_ONCE_STATIC_INIT;

static int d3d12_sym(HMODULE mod, const char *name, void *dst, size_t sz) {
  FARPROC p = GetProcAddress(mod, name);
  if (p == NULL) {
    return 0;
  }
  memcpy(dst, &p, sz);
  return 1;
}

static BOOL CALLBACK d3d12_init_once_cb(
    PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  HMODULE mod = LoadLibraryExW(
      L"d3d12.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  if (mod == NULL) {
    g_d3d12_ready = 0;
    return TRUE;
  }
  int ok = 1;
  ok = ok && d3d12_sym(mod, "D3D12CreateDevice", &g_d3d12.create_device, sizeof(g_d3d12.create_device));
  ok = ok && d3d12_sym(mod, "D3D12GetDebugInterface", &g_d3d12.get_debug_interface, sizeof(g_d3d12.get_debug_interface));
  ok = ok && d3d12_sym(mod, "D3D12SerializeRootSignature", &g_d3d12.serialize_root_signature, sizeof(g_d3d12.serialize_root_signature));
  g_d3d12_ready = ok ? 1 : 0;
  return TRUE;
}
#endif

static int32_t d3d12_ensure_loaded(void) {
#ifdef _WIN32
  InitOnceExecuteOnce(&g_d3d12_once, d3d12_init_once_cb, NULL, NULL);
#else
  g_d3d12_ready = 0;
#endif
  return g_d3d12_ready;
}

int32_t win32_d3d12_available(void) {
  return d3d12_ensure_loaded();
}

int32_t win32_d3d12_create_device(
    uint64_t adapter_raw, int32_t min_feature_level, moonbit_bytes_t iid16,
    moonbit_bytes_t out_ptr8) {
  if (!d3d12_ensure_loaded()) {
    return D3D12_HR_E_NOTIMPL;
  }
  if (iid16 == NULL || out_ptr8 == NULL) {
    return D3D12_HR_E_POINTER;
  }
  if (Moonbit_array_length(iid16) < 16 || Moonbit_array_length(out_ptr8) < 8) {
    return D3D12_HR_E_INVALIDARG;
  }
  uint8_t iid_copy[16];
  memcpy(iid_copy, iid16, 16);
  void *dev = NULL;
  int32_t tok = win32_gil_release();
  int32_t hr = g_d3d12.create_device(
      (void *)(uintptr_t)adapter_raw, min_feature_level, iid_copy, &dev);
  win32_gil_restore(tok);
  uint64_t raw = (uint64_t)(uintptr_t)dev;
  memcpy(out_ptr8, &raw, 8);
  return hr;
}

int32_t win32_d3d12_get_debug_interface(
    moonbit_bytes_t iid16, moonbit_bytes_t out_ptr8) {
  if (!d3d12_ensure_loaded()) {
    return D3D12_HR_E_NOTIMPL;
  }
  if (iid16 == NULL || out_ptr8 == NULL) {
    return D3D12_HR_E_POINTER;
  }
  if (Moonbit_array_length(iid16) < 16 || Moonbit_array_length(out_ptr8) < 8) {
    return D3D12_HR_E_INVALIDARG;
  }
  uint8_t iid_copy[16];
  memcpy(iid_copy, iid16, 16);
  void *dbg = NULL;
  int32_t tok = win32_gil_release();
  int32_t hr = g_d3d12.get_debug_interface(iid_copy, &dbg);
  win32_gil_restore(tok);
  uint64_t raw = (uint64_t)(uintptr_t)dbg;
  memcpy(out_ptr8, &raw, 8);
  return hr;
}

int32_t win32_d3d12_serialize_root_signature(
    moonbit_bytes_t desc_40b, int32_t version, moonbit_bytes_t out_blob8,
    moonbit_bytes_t out_err_blob8) {
  if (!d3d12_ensure_loaded()) {
    return D3D12_HR_E_NOTIMPL;
  }
  if (desc_40b == NULL || out_blob8 == NULL || out_err_blob8 == NULL) {
    return D3D12_HR_E_POINTER;
  }
  if (Moonbit_array_length(desc_40b) < (int32_t)sizeof(d3d12_root_signature_desc_t) ||
      Moonbit_array_length(out_blob8) < 8 ||
      Moonbit_array_length(out_err_blob8) < 8) {
    return D3D12_HR_E_INVALIDARG;
  }
  d3d12_root_signature_desc_t desc;
  memcpy(&desc, desc_40b, sizeof(desc));
  void *blob = NULL;
  void *err_blob = NULL;
  int32_t tok = win32_gil_release();
  int32_t hr = g_d3d12.serialize_root_signature(
      &desc, version, &blob, &err_blob);
  win32_gil_restore(tok);
  uint64_t blob_raw = (uint64_t)(uintptr_t)blob;
  uint64_t err_raw = (uint64_t)(uintptr_t)err_blob;
  memcpy(out_blob8, &blob_raw, 8);
  memcpy(out_err_blob8, &err_raw, 8);
  return hr;
}

/* ----------------------------------------------------------------------------
 * COM vtable / MSVC x64 RetVal ABI helpers.
 * ------------------------------------------------------------------------- */
typedef uint32_t(WIN32_D3D12_CALL *d3d12_get_uint_0_fn)(void *self);
typedef uint32_t(WIN32_D3D12_CALL *d3d12_get_uint_1_fn)(void *self, int32_t arg0);
typedef int32_t(WIN32_D3D12_CALL *d3d12_get_i32_0_fn)(void *self);
typedef uint64_t(WIN32_D3D12_CALL *d3d12_get_u64_0_fn)(void *self);
typedef void(WIN32_D3D12_CALL *d3d12_void_0_fn)(void *self);
typedef void(WIN32_D3D12_CALL *d3d12_exec_cmdlists_fn)(
    void *self, uint32_t num, void *const *lists);
typedef d3d12_descriptor_heap_desc_t *(WIN32_D3D12_CALL *d3d12_heap_get_desc_fn)(
    void *self, d3d12_descriptor_heap_desc_t *ret_val);
typedef d3d12_cpu_descriptor_handle_t *(WIN32_D3D12_CALL *d3d12_heap_cpu_start_fn)(
    void *self, d3d12_cpu_descriptor_handle_t *ret_val);
typedef d3d12_gpu_descriptor_handle_t *(WIN32_D3D12_CALL *d3d12_heap_gpu_start_fn)(
    void *self, d3d12_gpu_descriptor_handle_t *ret_val);
typedef d3d12_resource_desc_t *(WIN32_D3D12_CALL *d3d12_res_get_desc_fn)(
    void *self, d3d12_resource_desc_t *ret_val);
typedef d3d12_command_queue_desc_t *(WIN32_D3D12_CALL *d3d12_queue_get_desc_fn)(
    void *self, d3d12_command_queue_desc_t *ret_val);
typedef d3d12_luid_t *(WIN32_D3D12_CALL *d3d12_dev_get_luid_fn)(
    void *self, d3d12_luid_t *ret_val);
typedef int32_t(WIN32_D3D12_CALL *d3d12_create_committed_resource_fn)(
    void *dev, const d3d12_heap_properties_t *p_heap_props, uint32_t heap_flags,
    const d3d12_resource_desc_t *p_desc, uint32_t initial_state,
    const void *p_clear_value, const uint8_t *riid, void **ppv_resource);
typedef void(WIN32_D3D12_CALL *d3d12_copy_buffer_region_fn)(
    void *cmd, void *dst, uint64_t dst_off, void *src, uint64_t src_off,
    uint64_t num_bytes);
typedef void(WIN32_D3D12_CALL *d3d12_resource_barrier_fn)(
    void *cmd, uint32_t num_barriers, const d3d12_resource_barrier_t *barriers);
typedef void(WIN32_D3D12_CALL *d3d12_clear_rtv_fn)(
    void *cmd, uintptr_t rtv_ptr, const float rgba[4], uint32_t num_rects,
    const void *rects);
typedef void *(WIN32_D3D12_CALL *d3d12_blob_ptr_fn)(void *blob);
typedef size_t(WIN32_D3D12_CALL *d3d12_blob_size_fn)(void *blob);

uint32_t win32_d3d12_device_get_node_count(uint64_t dev_raw) {
  if (dev_raw == 0) {
    return 0u;
  }
  void *dev = (void *)(uintptr_t)dev_raw;
  void **vtbl = *(void ***)dev;
  return ((d3d12_get_uint_0_fn)vtbl[7])(dev);
}

uint32_t win32_d3d12_device_get_desc_increment(
    uint64_t dev_raw, int32_t heap_type) {
  if (dev_raw == 0) {
    return 0u;
  }
  void *dev = (void *)(uintptr_t)dev_raw;
  void **vtbl = *(void ***)dev;
  return ((d3d12_get_uint_1_fn)vtbl[15])(dev, heap_type);
}

static int32_t d3d12_device_get_adapter_luid_impl(
    uint64_t dev_raw, uint8_t *out_8b) {
  if (dev_raw == 0 || out_8b == NULL) {
    return D3D12_HR_E_POINTER;
  }
  void *dev = (void *)(uintptr_t)dev_raw;
  void **vtbl = *(void ***)dev;
  d3d12_luid_t luid;
  memset(&luid, 0, sizeof(luid));
  ((d3d12_dev_get_luid_fn)vtbl[43])(dev, &luid);
  memcpy(out_8b, &luid, sizeof(luid));
  return 0;
}

int32_t win32_d3d12_device_get_adapter_luid(
    uint64_t dev_raw, moonbit_bytes_t out_8b) {
  if (dev_raw == 0 || out_8b == NULL) {
    return D3D12_HR_E_POINTER;
  }
  if (Moonbit_array_length(out_8b) < (int32_t)sizeof(d3d12_luid_t)) {
    return D3D12_HR_E_INVALIDARG;
  }
  return d3d12_device_get_adapter_luid_impl(dev_raw, (uint8_t *)out_8b);
}

static int32_t d3d12_device_create_committed_resource_impl(
    uint64_t dev_raw, const uint8_t *heap_props_20b, uint32_t heap_flags,
    const uint8_t *res_desc_56b, uint32_t initial_state,
    uint64_t clear_value_ptr, const uint8_t *iid16, uint8_t *out_ptr8) {
  if (dev_raw == 0 || heap_props_20b == NULL || res_desc_56b == NULL ||
      iid16 == NULL || out_ptr8 == NULL) {
    return D3D12_HR_E_POINTER;
  }
  d3d12_heap_properties_t hp;
  d3d12_resource_desc_t rd;
  uint8_t iid_copy[16];
  memcpy(&hp, heap_props_20b, sizeof(hp));
  memcpy(&rd, res_desc_56b, sizeof(rd));
  memcpy(iid_copy, iid16, 16);
  void *dev = (void *)(uintptr_t)dev_raw;
  void **vtbl = *(void ***)dev;
  d3d12_create_committed_resource_fn fn =
      (d3d12_create_committed_resource_fn)vtbl[27];
  void *res = NULL;
  int32_t tok = win32_gil_release();
  int32_t hr = fn(
      dev, &hp, heap_flags, &rd, initial_state,
      (const void *)(uintptr_t)clear_value_ptr, iid_copy, &res);
  win32_gil_restore(tok);
  uint64_t raw = (uint64_t)(uintptr_t)res;
  memcpy(out_ptr8, &raw, 8);
  return hr;
}

int32_t win32_d3d12_device_create_committed_resource(
    uint64_t dev_raw, moonbit_bytes_t heap_props_20b, uint32_t heap_flags,
    moonbit_bytes_t res_desc_56b, uint32_t initial_state,
    uint64_t clear_value_ptr, moonbit_bytes_t iid16, moonbit_bytes_t out_ptr8) {
  if (dev_raw == 0 || heap_props_20b == NULL || res_desc_56b == NULL ||
      iid16 == NULL || out_ptr8 == NULL) {
    return D3D12_HR_E_POINTER;
  }
  if (Moonbit_array_length(heap_props_20b) < (int32_t)sizeof(d3d12_heap_properties_t) ||
      Moonbit_array_length(res_desc_56b) < (int32_t)sizeof(d3d12_resource_desc_t) ||
      Moonbit_array_length(iid16) < 16 ||
      Moonbit_array_length(out_ptr8) < 8) {
    return D3D12_HR_E_INVALIDARG;
  }
  return d3d12_device_create_committed_resource_impl(
      dev_raw, (const uint8_t *)heap_props_20b, heap_flags,
      (const uint8_t *)res_desc_56b, initial_state, clear_value_ptr,
      (const uint8_t *)iid16, (uint8_t *)out_ptr8);
}

void win32_d3d12_debug_enable(uint64_t dbg_raw) {
  if (dbg_raw == 0) {
    return;
  }
  void *dbg = (void *)(uintptr_t)dbg_raw;
  void **vtbl = *(void ***)dbg;
  ((d3d12_void_0_fn)vtbl[3])(dbg);
}

static int32_t d3d12_command_queue_get_desc_impl(
    uint64_t queue_raw, uint8_t *out_16b) {
  if (queue_raw == 0 || out_16b == NULL) {
    return D3D12_HR_E_POINTER;
  }
  void *queue = (void *)(uintptr_t)queue_raw;
  void **vtbl = *(void ***)queue;
  d3d12_command_queue_desc_t desc;
  memset(&desc, 0, sizeof(desc));
  ((d3d12_queue_get_desc_fn)vtbl[18])(queue, &desc);
  memcpy(out_16b, &desc, sizeof(desc));
  return 0;
}

int32_t win32_d3d12_command_queue_get_desc(
    uint64_t queue_raw, moonbit_bytes_t out_16b) {
  if (queue_raw == 0 || out_16b == NULL) {
    return D3D12_HR_E_POINTER;
  }
  if (Moonbit_array_length(out_16b) < (int32_t)sizeof(d3d12_command_queue_desc_t)) {
    return D3D12_HR_E_INVALIDARG;
  }
  return d3d12_command_queue_get_desc_impl(queue_raw, (uint8_t *)out_16b);
}

static void d3d12_command_queue_execute_impl(
    uint64_t queue_raw, const uint8_t *cmdlists_u64_buf, uint32_t count) {
  if (queue_raw == 0 || count == 0u || cmdlists_u64_buf == NULL) {
    return;
  }
  void *stack_ptrs[16];
  void **ptrs = stack_ptrs;
  if (count > 16u) {
    ptrs = (void **)malloc((size_t)count * sizeof(void *));
    if (ptrs == NULL) {
      return;
    }
  }
  for (uint32_t i = 0; i < count; i++) {
    uint64_t v = 0;
    memcpy(&v, cmdlists_u64_buf + (size_t)i * 8u, 8);
    ptrs[i] = (void *)(uintptr_t)v;
  }
  void *queue = (void *)(uintptr_t)queue_raw;
  void **vtbl = *(void ***)queue;
  d3d12_exec_cmdlists_fn fn = (d3d12_exec_cmdlists_fn)vtbl[10];
  int32_t tok = win32_gil_release();
  fn(queue, count, ptrs);
  win32_gil_restore(tok);
  if (ptrs != stack_ptrs) {
    free(ptrs);
  }
}

void win32_d3d12_command_queue_execute(
    uint64_t queue_raw, moonbit_bytes_t cmdlists_u64_buf, uint32_t count) {
  if (queue_raw == 0 || count == 0u || cmdlists_u64_buf == NULL) {
    return;
  }
  if ((uint64_t)count * 8u > (uint64_t)Moonbit_array_length(cmdlists_u64_buf)) {
    return;
  }
  d3d12_command_queue_execute_impl(
      queue_raw, (const uint8_t *)cmdlists_u64_buf, count);
}

int32_t win32_d3d12_cmdlist_get_type(uint64_t cmd_raw) {
  if (cmd_raw == 0) {
    return 0;
  }
  void *cmd = (void *)(uintptr_t)cmd_raw;
  void **vtbl = *(void ***)cmd;
  return ((d3d12_get_i32_0_fn)vtbl[8])(cmd);
}

void win32_d3d12_cmdlist_copy_buffer_region(
    uint64_t cmd_raw, uint64_t dst_raw, uint64_t dst_off, uint64_t src_raw,
    uint64_t src_off, uint64_t num_bytes) {
  if (cmd_raw == 0) {
    return;
  }
  void *cmd = (void *)(uintptr_t)cmd_raw;
  void **vtbl = *(void ***)cmd;
  ((d3d12_copy_buffer_region_fn)vtbl[15])(
      cmd, (void *)(uintptr_t)dst_raw, dst_off, (void *)(uintptr_t)src_raw,
      src_off, num_bytes);
}

void win32_d3d12_cmdlist_resource_barrier_transition(
    uint64_t cmd_raw, uint64_t res_raw, uint32_t subresource,
    uint32_t state_before, uint32_t state_after, uint32_t flags) {
  if (cmd_raw == 0 || res_raw == 0) {
    return;
  }
  d3d12_resource_barrier_t b;
  memset(&b, 0, sizeof(b));
  b.type = 0; /* D3D12_RESOURCE_BARRIER_TYPE_TRANSITION */
  b.flags = flags;
  b.transition.p_resource = (void *)(uintptr_t)res_raw;
  b.transition.subresource = subresource;
  b.transition.state_before = state_before;
  b.transition.state_after = state_after;
  void *cmd = (void *)(uintptr_t)cmd_raw;
  void **vtbl = *(void ***)cmd;
  ((d3d12_resource_barrier_fn)vtbl[26])(cmd, 1u, &b);
}

void win32_d3d12_cmdlist_clear_rtv(
    uint64_t cmd_raw, uint64_t rtv_cpu_ptr, float r, float g, float b, float a) {
  if (cmd_raw == 0) {
    return;
  }
  float rgba[4] = {r, g, b, a};
  void *cmd = (void *)(uintptr_t)cmd_raw;
  void **vtbl = *(void ***)cmd;
  ((d3d12_clear_rtv_fn)vtbl[48])(cmd, (uintptr_t)rtv_cpu_ptr, rgba, 0u, NULL);
}

static int32_t d3d12_descriptor_heap_get_desc_impl(
    uint64_t heap_raw, uint8_t *out_16b) {
  if (heap_raw == 0 || out_16b == NULL) {
    return D3D12_HR_E_POINTER;
  }
  void *heap = (void *)(uintptr_t)heap_raw;
  void **vtbl = *(void ***)heap;
  d3d12_descriptor_heap_desc_t desc;
  memset(&desc, 0, sizeof(desc));
  ((d3d12_heap_get_desc_fn)vtbl[8])(heap, &desc);
  memcpy(out_16b, &desc, sizeof(desc));
  return 0;
}

int32_t win32_d3d12_descriptor_heap_get_desc(
    uint64_t heap_raw, moonbit_bytes_t out_16b) {
  if (heap_raw == 0 || out_16b == NULL) {
    return D3D12_HR_E_POINTER;
  }
  if (Moonbit_array_length(out_16b) < (int32_t)sizeof(d3d12_descriptor_heap_desc_t)) {
    return D3D12_HR_E_INVALIDARG;
  }
  return d3d12_descriptor_heap_get_desc_impl(heap_raw, (uint8_t *)out_16b);
}

uint64_t win32_d3d12_descriptor_heap_get_cpu_start(
    uint64_t heap_raw) {
  if (heap_raw == 0) {
    return 0;
  }
  void *heap = (void *)(uintptr_t)heap_raw;
  void **vtbl = *(void ***)heap;
  d3d12_cpu_descriptor_handle_t h;
  memset(&h, 0, sizeof(h));
  ((d3d12_heap_cpu_start_fn)vtbl[9])(heap, &h);
  return (uint64_t)h.ptr;
}

uint64_t win32_d3d12_descriptor_heap_get_gpu_start(
    uint64_t heap_raw) {
  if (heap_raw == 0) {
    return 0;
  }
  void *heap = (void *)(uintptr_t)heap_raw;
  void **vtbl = *(void ***)heap;
  d3d12_gpu_descriptor_handle_t h;
  memset(&h, 0, sizeof(h));
  ((d3d12_heap_gpu_start_fn)vtbl[10])(heap, &h);
  return h.ptr;
}

static int32_t d3d12_resource_get_desc_impl(
    uint64_t res_raw, uint8_t *out_56b) {
  if (res_raw == 0 || out_56b == NULL) {
    return D3D12_HR_E_POINTER;
  }
  void *res = (void *)(uintptr_t)res_raw;
  void **vtbl = *(void ***)res;
  d3d12_resource_desc_t desc;
  memset(&desc, 0, sizeof(desc));
  ((d3d12_res_get_desc_fn)vtbl[10])(res, &desc);
  memcpy(out_56b, &desc, sizeof(desc));
  return 0;
}

int32_t win32_d3d12_resource_get_desc(
    uint64_t res_raw, moonbit_bytes_t out_56b) {
  if (res_raw == 0 || out_56b == NULL) {
    return D3D12_HR_E_POINTER;
  }
  if (Moonbit_array_length(out_56b) < (int32_t)sizeof(d3d12_resource_desc_t)) {
    return D3D12_HR_E_INVALIDARG;
  }
  return d3d12_resource_get_desc_impl(res_raw, (uint8_t *)out_56b);
}

uint64_t win32_d3d12_resource_get_gpu_va(uint64_t res_raw) {
  if (res_raw == 0) {
    return 0;
  }
  void *res = (void *)(uintptr_t)res_raw;
  void **vtbl = *(void ***)res;
  return ((d3d12_get_u64_0_fn)vtbl[11])(res);
}

uint64_t win32_d3d12_fence_get_completed_value(
    uint64_t fence_raw) {
  if (fence_raw == 0) {
    return 0;
  }
  void *fence = (void *)(uintptr_t)fence_raw;
  void **vtbl = *(void ***)fence;
  return ((d3d12_get_u64_0_fn)vtbl[8])(fence);
}

uint64_t win32_d3d12_blob_get_pointer(uint64_t blob_raw) {
  if (blob_raw == 0) {
    return 0;
  }
  void *blob = (void *)(uintptr_t)blob_raw;
  void **vtbl = *(void ***)blob;
  return (uint64_t)(uintptr_t)((d3d12_blob_ptr_fn)vtbl[3])(blob);
}

uint64_t win32_d3d12_blob_get_size(uint64_t blob_raw) {
  if (blob_raw == 0) {
    return 0;
  }
  void *blob = (void *)(uintptr_t)blob_raw;
  void **vtbl = *(void ***)blob;
  return (uint64_t)((d3d12_blob_size_fn)vtbl[4])(blob);
}

static int32_t d3d12_blob_copy_bytes_impl(
    uint64_t blob_raw, uint8_t *out_buf, int32_t cap) {
  if (blob_raw == 0 || out_buf == NULL || cap < 0) {
    return D3D12_HR_E_INVALIDARG;
  }
  void *blob = (void *)(uintptr_t)blob_raw;
  void **vtbl = *(void ***)blob;
  size_t sz = ((d3d12_blob_size_fn)vtbl[4])(blob);
  const void *ptr = ((d3d12_blob_ptr_fn)vtbl[3])(blob);
  if (sz > (size_t)cap || (sz > 0 && ptr == NULL)) {
    return D3D12_HR_E_INVALIDARG;
  }
  if (sz > 0) {
    memcpy(out_buf, ptr, sz);
  }
  return (int32_t)sz;
}

int32_t win32_d3d12_blob_copy_bytes(
    uint64_t blob_raw, moonbit_bytes_t out_buf, int32_t cap) {
  if (blob_raw == 0 || out_buf == NULL || cap < 0 ||
      cap > (int32_t)Moonbit_array_length(out_buf)) {
    return D3D12_HR_E_INVALIDARG;
  }
  return d3d12_blob_copy_bytes_impl(blob_raw, (uint8_t *)out_buf, cap);
}

void win32_d3d12_memcpy_to_mapped(
    uint64_t mapped_ptr, moonbit_bytes_t src, int32_t len) {
  if (mapped_ptr == 0 || src == NULL || len <= 0 ||
      len > (int32_t)Moonbit_array_length(src)) {
    return;
  }
  memcpy((void *)(uintptr_t)mapped_ptr, src, (size_t)len);
}

void win32_d3d12_memcpy_from_mapped(
    uint64_t mapped_ptr, moonbit_bytes_t dst, int32_t len) {
  if (mapped_ptr == 0 || dst == NULL || len <= 0 ||
      len > (int32_t)Moonbit_array_length(dst)) {
    return;
  }
  memcpy(dst, (const void *)(uintptr_t)mapped_ptr, (size_t)len);
}

/* ----------------------------------------------------------------------------
 * In-process COM vtable self-test for all D3D12 ABI wrappers (runs on macOS & Win11).
 * ------------------------------------------------------------------------- */
typedef struct {
  void **vtbl;
  int32_t *live_counter;
  uint8_t tag;
  uint64_t gpu_va;
  uint64_t completed_value;
  uint64_t copied_bytes;
  uint32_t executed_lists;
  uint32_t clear_calls;
  uint32_t barrier_calls;
  uint32_t debug_enabled;
  uint8_t blob_data[8];
} d3d12_mock_obj_t;

static uint32_t WIN32_D3D12_CALL mock12_addref(void *self) {
  d3d12_mock_obj_t *o = (d3d12_mock_obj_t *)self;
  *(o->live_counter) += 1;
  return 2u;
}

static uint32_t WIN32_D3D12_CALL mock12_release(void *self) {
  d3d12_mock_obj_t *o = (d3d12_mock_obj_t *)self;
  *(o->live_counter) -= 1;
  free(o);
  return 0u;
}

static uint32_t WIN32_D3D12_CALL mock12_dev_node_count(void *self) {
  (void)self;
  return 2u;
}

static uint32_t WIN32_D3D12_CALL mock12_dev_inc_size(void *self, int32_t ty) {
  (void)self;
  return 32u + (uint32_t)ty * 8u;
}

static d3d12_luid_t *WIN32_D3D12_CALL mock12_dev_luid(
    void *self, d3d12_luid_t *ret) {
  (void)self;
  ret->low_part = 0x12345678u;
  ret->high_part = 42;
  return ret;
}

static int32_t WIN32_D3D12_CALL mock12_create_res(
    void *dev, const d3d12_heap_properties_t *hp, uint32_t heap_flags,
    const d3d12_resource_desc_t *rd, uint32_t init_state, const void *clear,
    const uint8_t *riid, void **out_res) {
  (void)hp;
  (void)heap_flags;
  (void)init_state;
  (void)clear;
  (void)riid;
  d3d12_mock_obj_t *d = (d3d12_mock_obj_t *)dev;
  if (rd == NULL || rd->width == 0) {
    return D3D12_HR_E_INVALIDARG;
  }
  d3d12_mock_obj_t *r = (d3d12_mock_obj_t *)calloc(1, sizeof(d3d12_mock_obj_t));
  if (r == NULL) {
    return D3D12_HR_E_FAIL;
  }
  static void *res_vtbl[16];
  memset(res_vtbl, 0, sizeof(res_vtbl));
  r->vtbl = res_vtbl;
  r->live_counter = d->live_counter;
  r->gpu_va = 0xCAFE0000ULL + rd->width;
  *(d->live_counter) += 1;
  *out_res = r;
  return 0;
}

static d3d12_command_queue_desc_t *WIN32_D3D12_CALL mock12_queue_desc(
    void *self, d3d12_command_queue_desc_t *ret) {
  (void)self;
  ret->type = 2;
  ret->priority = 100;
  ret->flags = 1u;
  ret->node_mask = 1u;
  return ret;
}

static void WIN32_D3D12_CALL mock12_queue_exec(
    void *self, uint32_t num, void *const *lists) {
  d3d12_mock_obj_t *q = (d3d12_mock_obj_t *)self;
  if (num > 0 && lists != NULL && lists[0] != NULL) {
    q->executed_lists += num;
  }
}

static d3d12_descriptor_heap_desc_t *WIN32_D3D12_CALL mock12_heap_desc(
    void *self, d3d12_descriptor_heap_desc_t *ret) {
  (void)self;
  ret->type = 0;
  ret->num_descriptors = 16u;
  ret->flags = 1u;
  ret->node_mask = 1u;
  return ret;
}

static d3d12_cpu_descriptor_handle_t *WIN32_D3D12_CALL mock12_heap_cpu(
    void *self, d3d12_cpu_descriptor_handle_t *ret) {
  (void)self;
  ret->ptr = 0x10203040u;
  return ret;
}

static d3d12_gpu_descriptor_handle_t *WIN32_D3D12_CALL mock12_heap_gpu(
    void *self, d3d12_gpu_descriptor_handle_t *ret) {
  (void)self;
  ret->ptr = 0xAABBCCDD00112233ULL;
  return ret;
}

static d3d12_resource_desc_t *WIN32_D3D12_CALL mock12_res_desc(
    void *self, d3d12_resource_desc_t *ret) {
  (void)self;
  memset(ret, 0, sizeof(*ret));
  ret->dimension = 1;
  ret->width = 512u;
  ret->height = 1u;
  ret->depth_or_array_size = 1u;
  ret->mip_levels = 1u;
  ret->sample_count = 1u;
  ret->layout = 1;
  return ret;
}

static uint64_t WIN32_D3D12_CALL mock12_res_gpu_va(void *self) {
  return ((d3d12_mock_obj_t *)self)->gpu_va;
}

static uint64_t WIN32_D3D12_CALL mock12_fence_val(void *self) {
  return ((d3d12_mock_obj_t *)self)->completed_value;
}

static int32_t WIN32_D3D12_CALL mock12_cmd_type(void *self) {
  (void)self;
  return 3; /* COPY */
}

static void WIN32_D3D12_CALL mock12_cmd_copy(
    void *self, void *dst, uint64_t dst_off, void *src, uint64_t src_off,
    uint64_t n) {
  (void)dst;
  (void)dst_off;
  (void)src;
  (void)src_off;
  ((d3d12_mock_obj_t *)self)->copied_bytes += n;
}

static void WIN32_D3D12_CALL mock12_cmd_barrier(
    void *self, uint32_t n, const d3d12_resource_barrier_t *b) {
  (void)b;
  ((d3d12_mock_obj_t *)self)->barrier_calls += n;
}

static void WIN32_D3D12_CALL mock12_cmd_clear_rtv(
    void *self, uintptr_t ptr, const float rgba[4], uint32_t n,
    const void *rects) {
  (void)ptr;
  (void)n;
  (void)rects;
  if (rgba[0] == 0.5f && rgba[3] == 1.0f) {
    ((d3d12_mock_obj_t *)self)->clear_calls += 1u;
  }
}

static void WIN32_D3D12_CALL mock12_debug_enable(void *self) {
  ((d3d12_mock_obj_t *)self)->debug_enabled = 1u;
}

static void *WIN32_D3D12_CALL mock12_blob_ptr(void *self) {
  return ((d3d12_mock_obj_t *)self)->blob_data;
}

static size_t WIN32_D3D12_CALL mock12_blob_size(void *self) {
  (void)self;
  return 4u;
}

int32_t win32_d3d12_mock_lifecycle_self_test(void) {
  int32_t live = 0;

  void *dev_vtbl[44];
  memset(dev_vtbl, 0, sizeof(dev_vtbl));
  dev_vtbl[1] = (void *)mock12_addref;
  dev_vtbl[2] = (void *)mock12_release;
  dev_vtbl[7] = (void *)mock12_dev_node_count;
  dev_vtbl[15] = (void *)mock12_dev_inc_size;
  dev_vtbl[27] = (void *)mock12_create_res;
  dev_vtbl[43] = (void *)mock12_dev_luid;

  d3d12_mock_obj_t *dev = (d3d12_mock_obj_t *)calloc(1, sizeof(d3d12_mock_obj_t));
  dev->vtbl = dev_vtbl;
  dev->live_counter = &live;
  live += 1;

  if (win32_d3d12_device_get_node_count((uint64_t)(uintptr_t)dev) != 2u ||
      win32_d3d12_device_get_desc_increment((uint64_t)(uintptr_t)dev, 2) != 48u) {
    mock12_release(dev);
    return -1;
  }
  uint8_t luid_buf[8];
  memset(luid_buf, 0, sizeof(luid_buf));
  if (d3d12_device_get_adapter_luid_impl(
          (uint64_t)(uintptr_t)dev, luid_buf) != 0) {
    mock12_release(dev);
    return -2;
  }
  d3d12_luid_t luid_out;
  memcpy(&luid_out, luid_buf, 8);
  if (luid_out.low_part != 0x12345678u || luid_out.high_part != 42) {
    mock12_release(dev);
    return -3;
  }

  d3d12_heap_properties_t hp;
  memset(&hp, 0, sizeof(hp));
  hp.type = 2; /* UPLOAD */
  d3d12_resource_desc_t rd;
  memset(&rd, 0, sizeof(rd));
  rd.dimension = 1;
  rd.width = 512u;
  rd.height = 1u;
  rd.depth_or_array_size = 1u;
  rd.mip_levels = 1u;
  rd.sample_count = 1u;
  rd.layout = 1;
  uint8_t iid16[16];
  uint8_t out8[8];
  memset(iid16, 0, 16);
  memset(out8, 0, 8);
  if (d3d12_device_create_committed_resource_impl(
          (uint64_t)(uintptr_t)dev, (const uint8_t *)&hp, 0u,
          (const uint8_t *)&rd, 1u, 0ULL, iid16, out8) != 0) {
    mock12_release(dev);
    return -4;
  }
  uint64_t res_raw = 0;
  memcpy(&res_raw, out8, 8);
  d3d12_mock_obj_t *res = (d3d12_mock_obj_t *)(uintptr_t)res_raw;
  res->vtbl[2] = (void *)mock12_release;
  res->vtbl[10] = (void *)mock12_res_desc;
  res->vtbl[11] = (void *)mock12_res_gpu_va;
  if (win32_d3d12_resource_get_gpu_va(res_raw) != 0xCAFE0000ULL + 512u) {
    mock12_release(res);
    mock12_release(dev);
    return -5;
  }
  uint8_t rdesc_buf[56];
  d3d12_resource_get_desc_impl(res_raw, rdesc_buf);
  d3d12_resource_desc_t rd_back;
  memcpy(&rd_back, rdesc_buf, sizeof(rd_back));
  if (rd_back.width != 512u || rd_back.dimension != 1) {
    mock12_release(res);
    mock12_release(dev);
    return -6;
  }

  void *q_vtbl[20];
  memset(q_vtbl, 0, sizeof(q_vtbl));
  q_vtbl[2] = (void *)mock12_release;
  q_vtbl[10] = (void *)mock12_queue_exec;
  q_vtbl[18] = (void *)mock12_queue_desc;
  d3d12_mock_obj_t *q = (d3d12_mock_obj_t *)calloc(1, sizeof(d3d12_mock_obj_t));
  q->vtbl = q_vtbl;
  q->live_counter = &live;
  live += 1;
  uint8_t qdesc_buf[16];
  d3d12_command_queue_get_desc_impl((uint64_t)(uintptr_t)q, qdesc_buf);
  d3d12_command_queue_desc_t qd;
  memcpy(&qd, qdesc_buf, 16);
  if (qd.type != 2 || qd.priority != 100) {
    mock12_release(q);
    mock12_release(res);
    mock12_release(dev);
    return -7;
  }

  void *cmd_vtbl[60];
  memset(cmd_vtbl, 0, sizeof(cmd_vtbl));
  cmd_vtbl[2] = (void *)mock12_release;
  cmd_vtbl[8] = (void *)mock12_cmd_type;
  cmd_vtbl[15] = (void *)mock12_cmd_copy;
  cmd_vtbl[26] = (void *)mock12_cmd_barrier;
  cmd_vtbl[48] = (void *)mock12_cmd_clear_rtv;
  d3d12_mock_obj_t *cmd = (d3d12_mock_obj_t *)calloc(1, sizeof(d3d12_mock_obj_t));
  cmd->vtbl = cmd_vtbl;
  cmd->live_counter = &live;
  live += 1;
  uint64_t cmd_raw = (uint64_t)(uintptr_t)cmd;
  uint8_t cmd_arr[8];
  memcpy(cmd_arr, &cmd_raw, 8);
  d3d12_command_queue_execute_impl((uint64_t)(uintptr_t)q, cmd_arr, 1u);
  win32_d3d12_cmdlist_copy_buffer_region(cmd_raw, res_raw, 0u, res_raw, 16u, 64u);
  win32_d3d12_cmdlist_resource_barrier_transition(cmd_raw, res_raw, 0u, 0u, 8u, 0u);
  win32_d3d12_cmdlist_clear_rtv(cmd_raw, 0x1000ULL, 0.5f, 0.25f, 0.1f, 1.0f);
  if (win32_d3d12_cmdlist_get_type(cmd_raw) != 3 || q->executed_lists != 1u ||
      cmd->copied_bytes != 64u || cmd->barrier_calls != 1u ||
      cmd->clear_calls != 1u) {
    mock12_release(cmd);
    mock12_release(q);
    mock12_release(res);
    mock12_release(dev);
    return -8;
  }

  void *heap_vtbl[14];
  memset(heap_vtbl, 0, sizeof(heap_vtbl));
  heap_vtbl[2] = (void *)mock12_release;
  heap_vtbl[8] = (void *)mock12_heap_desc;
  heap_vtbl[9] = (void *)mock12_heap_cpu;
  heap_vtbl[10] = (void *)mock12_heap_gpu;
  d3d12_mock_obj_t *heap = (d3d12_mock_obj_t *)calloc(1, sizeof(d3d12_mock_obj_t));
  heap->vtbl = heap_vtbl;
  heap->live_counter = &live;
  live += 1;
  uint64_t heap_raw = (uint64_t)(uintptr_t)heap;
  uint8_t hdesc_buf[16];
  d3d12_descriptor_heap_get_desc_impl(heap_raw, hdesc_buf);
  if (win32_d3d12_descriptor_heap_get_cpu_start(heap_raw) != 0x10203040ULL ||
      win32_d3d12_descriptor_heap_get_gpu_start(heap_raw) != 0xAABBCCDD00112233ULL) {
    mock12_release(heap);
    mock12_release(cmd);
    mock12_release(q);
    mock12_release(res);
    mock12_release(dev);
    return -9;
  }

  void *fence_vtbl[11];
  memset(fence_vtbl, 0, sizeof(fence_vtbl));
  fence_vtbl[2] = (void *)mock12_release;
  fence_vtbl[8] = (void *)mock12_fence_val;
  d3d12_mock_obj_t *fence = (d3d12_mock_obj_t *)calloc(1, sizeof(d3d12_mock_obj_t));
  fence->vtbl = fence_vtbl;
  fence->live_counter = &live;
  fence->completed_value = 99ULL;
  live += 1;
  if (win32_d3d12_fence_get_completed_value((uint64_t)(uintptr_t)fence) != 99ULL) {
    mock12_release(fence);
    mock12_release(heap);
    mock12_release(cmd);
    mock12_release(q);
    mock12_release(res);
    mock12_release(dev);
    return -10;
  }

  void *dbg_vtbl[4];
  memset(dbg_vtbl, 0, sizeof(dbg_vtbl));
  dbg_vtbl[2] = (void *)mock12_release;
  dbg_vtbl[3] = (void *)mock12_debug_enable;
  d3d12_mock_obj_t *dbg = (d3d12_mock_obj_t *)calloc(1, sizeof(d3d12_mock_obj_t));
  dbg->vtbl = dbg_vtbl;
  dbg->live_counter = &live;
  live += 1;
  win32_d3d12_debug_enable((uint64_t)(uintptr_t)dbg);
  if (dbg->debug_enabled != 1u) {
    mock12_release(dbg);
    mock12_release(fence);
    mock12_release(heap);
    mock12_release(cmd);
    mock12_release(q);
    mock12_release(res);
    mock12_release(dev);
    return -11;
  }

  void *blob_vtbl[5];
  memset(blob_vtbl, 0, sizeof(blob_vtbl));
  blob_vtbl[2] = (void *)mock12_release;
  blob_vtbl[3] = (void *)mock12_blob_ptr;
  blob_vtbl[4] = (void *)mock12_blob_size;
  d3d12_mock_obj_t *blob = (d3d12_mock_obj_t *)calloc(1, sizeof(d3d12_mock_obj_t));
  blob->vtbl = blob_vtbl;
  blob->live_counter = &live;
  blob->blob_data[0] = 0x44u;
  blob->blob_data[1] = 0x33u;
  blob->blob_data[2] = 0x12u;
  blob->blob_data[3] = 0x00u;
  live += 1;
  uint8_t blob_copy[4];
  int32_t bsz = d3d12_blob_copy_bytes_impl(
      (uint64_t)(uintptr_t)blob, blob_copy, 4);
  if (bsz != 4 || blob_copy[0] != 0x44u || blob_copy[2] != 0x12u ||
      win32_d3d12_blob_get_size((uint64_t)(uintptr_t)blob) != 4ULL ||
      win32_d3d12_blob_get_pointer((uint64_t)(uintptr_t)blob) == 0ULL) {
    mock12_release(blob);
    mock12_release(dbg);
    mock12_release(fence);
    mock12_release(heap);
    mock12_release(cmd);
    mock12_release(q);
    mock12_release(res);
    mock12_release(dev);
    return -12;
  }

  mock12_release(blob);
  mock12_release(dbg);
  mock12_release(fence);
  mock12_release(heap);
  mock12_release(cmd);
  mock12_release(q);
  mock12_release(res);
  mock12_release(dev);
  return live == 0 ? 1 : -99;
}
