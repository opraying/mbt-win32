/*
 * Fast batched DirectWrite text layout + metrics helper.
 * Measures `(width, height, baseline, line_count)` in a single GIL-released C
 * loop per batch, avoiding per-item MoonBit COM/FFI hops and marshaling.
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
#define WIN32_COM_CALL __stdcall
#else
#include <pthread.h>
#define WIN32_COM_CALL
#endif

static inline long dw_atomic_inc(volatile long *p) {
#ifdef _WIN32
  return InterlockedIncrement(p);
#else
  return __atomic_add_fetch(p, 1, __ATOMIC_SEQ_CST);
#endif
}

static inline long dw_atomic_fetch_add1(volatile long *p) {
#ifdef _WIN32
  return InterlockedIncrement(p) - 1;
#else
  return __atomic_fetch_add(p, 1, __ATOMIC_RELAXED);
#endif
}

static inline long dw_atomic_load(volatile long *p) {
#ifdef _WIN32
  return InterlockedCompareExchange(p, 0, 0);
#else
  return __atomic_load_n(p, __ATOMIC_ACQUIRE);
#endif
}

static inline void dw_atomic_record_err(volatile long *p, int32_t hr) {
#ifdef _WIN32
  InterlockedCompareExchange(p, (long)hr, 0);
#else
  long expected = 0;
  __atomic_compare_exchange_n(p, &expected, (long)hr, 0, __ATOMIC_RELEASE, __ATOMIC_RELAXED);
#endif
}

extern int32_t win32_gil_release(void);
extern void win32_gil_restore(int32_t token);

typedef struct {
  float left;
  float top;
  float width;
  float width_including_trailing_whitespace;
  float height;
  float layout_width;
  float layout_height;
  uint32_t max_bidi_reordering_depth;
  uint32_t line_count;
} dw_text_metrics_t;

typedef struct {
  uint32_t length;
  uint32_t trailing_whitespace_length;
  uint32_t newline_length;
  float height;
  float baseline;
  int32_t is_trimmed;
} dw_line_metrics_t;

typedef struct {
  float width;
  float height;
  float baseline;
  uint32_t line_count;
} dw_measure_out_t;

typedef uint32_t(WIN32_COM_CALL *dw_release_fn)(void *self);
typedef int32_t(WIN32_COM_CALL *dw_create_text_layout_fn)(
    void *factory, const uint16_t *str, uint32_t len, void *fmt, float max_w,
    float max_h, void **out_layout);
typedef int32_t(WIN32_COM_CALL *dw_get_line_metrics_fn)(
    void *layout, dw_line_metrics_t *lines, uint32_t max_lines,
    uint32_t *actual_lines);
typedef int32_t(WIN32_COM_CALL *dw_get_metrics_fn)(
    void *layout, dw_text_metrics_t *metrics);

static int32_t dw_measure_item(
    void *factory, void **fvtbl, void *format, const uint16_t *wstr,
    uint32_t wlen, float max_w, float max_h, dw_measure_out_t *out) {
  void *layout = NULL;
  dw_create_text_layout_fn create_fn = (dw_create_text_layout_fn)fvtbl[18];
  int32_t hr = create_fn(factory, wstr, wlen, format, max_w, max_h, &layout);
  if (hr < 0 || layout == NULL) {
    return hr < 0 ? hr : (int32_t)0x80004003u;
  }

  void **lvtbl = *(void ***)layout;
  dw_text_metrics_t tm;
  memset(&tm, 0, sizeof(tm));
  dw_get_metrics_fn metrics_fn = (dw_get_metrics_fn)lvtbl[60];
  hr = metrics_fn(layout, &tm);
  if (hr < 0) {
    ((dw_release_fn)lvtbl[2])(layout);
    return hr;
  }

  float baseline = 0.0f;
  dw_line_metrics_t lines_stack[8];
  memset(lines_stack, 0, sizeof(lines_stack));
  uint32_t actual_lines = 0;
  dw_get_line_metrics_fn lines_fn = (dw_get_line_metrics_fn)lvtbl[59];
  hr = lines_fn(layout, lines_stack, 8u, &actual_lines);
  if (hr == (int32_t)0x8007007Au && actual_lines > 8u) {
    /* E_NOT_SUFFICIENT_BUFFER: retry with exact line count so >8-line text succeeds. */
    dw_line_metrics_t *dyn = (dw_line_metrics_t *)calloc(
        (size_t)actual_lines, sizeof(dw_line_metrics_t));
    if (dyn == NULL) {
      ((dw_release_fn)lvtbl[2])(layout);
      return (int32_t)0x8007000Eu; /* E_OUTOFMEMORY */
    }
    uint32_t retry_actual = 0;
    hr = lines_fn(layout, dyn, actual_lines, &retry_actual);
    if (hr >= 0 && retry_actual > 0u) {
      baseline = dyn[0].baseline;
    }
    free(dyn);
  } else if (hr >= 0 && actual_lines > 0u) {
    baseline = lines_stack[0].baseline;
  }

  ((dw_release_fn)lvtbl[2])(layout);
  if (hr < 0) {
    return hr;
  }

  out->width = tm.width;
  out->height = tm.height;
  out->baseline = baseline;
  out->line_count = tm.line_count;
  return 0;
}

static inline uint32_t dw_read_u32_le(const uint8_t *p) {
  uint32_t v = 0;
  memcpy(&v, p, sizeof(v));
  return v;
}

static inline float dw_read_f32_le(const uint8_t *p) {
  float v = 0.0f;
  memcpy(&v, p, sizeof(v));
  return v;
}

static inline uint64_t dw_read_u64_le(const uint8_t *p) {
  uint64_t v = 0;
  memcpy(&v, p, sizeof(v));
  return v;
}

int32_t win32_dwrite_measure_one(
    uint64_t factory_raw, uint64_t format_raw, moonbit_string_t text,
    uint32_t utf16_len, float max_w, float max_h, moonbit_bytes_t out_16b) {
  if (factory_raw == 0 || format_raw == 0 || out_16b == NULL) {
    return (int32_t)0x80004003u; /* E_POINTER */
  }
  if (Moonbit_array_length(out_16b) < 16) {
    return (int32_t)0x80070057u; /* E_INVALIDARG */
  }
  static const uint16_t empty_wstr[1] = {0};
  const uint16_t *wstr = empty_wstr;
  if (utf16_len > 0u) {
    if (text == NULL) {
      return (int32_t)0x80070057u;
    }
    uint32_t actual = (uint32_t)Moonbit_array_length(text);
    if (utf16_len > actual) {
      utf16_len = actual;
    }
    wstr = (const uint16_t *)text;
  }

  void *factory = (void *)(uintptr_t)factory_raw;
  void **fvtbl = *(void ***)factory;
  dw_measure_out_t out;
  memset(&out, 0, sizeof(out));

  if (text != NULL) {
    moonbit_incref(text);
  }
  int32_t tok = win32_gil_release();
  int32_t hr = dw_measure_item(
      factory, fvtbl, (void *)(uintptr_t)format_raw, wstr, utf16_len, max_w,
      max_h, &out);
  win32_gil_restore(tok);
  if (text != NULL) {
    moonbit_decref(text);
  }

  if (hr >= 0) {
    memcpy(out_16b, &out, sizeof(out));
  }
  return hr;
}

static int32_t dw_measure_batch_internal(
    void *factory, const uint8_t *req, int32_t req_len, uint8_t *out,
    int32_t out_cap) {
  if (req == NULL || req_len < 4) {
    return (int32_t)0x80070057u; /* E_INVALIDARG */
  }
  uint32_t count = dw_read_u32_le(req);
  if ((uint64_t)count * 16u > (uint64_t)out_cap ||
      (count > 0u && out == NULL)) {
    return (int32_t)0x80070057u;
  }
  if (count == 0u) {
    return 0;
  }

  void **fvtbl = *(void ***)factory;
  int32_t off = 4;
  uint16_t empty_wstr[1] = {0};
  uint16_t stack_wstr[256];

  for (uint32_t i = 0; i < count; i++) {
    if (20 > req_len - off) {
      return (int32_t)0x80070057u;
    }
    uint64_t fmt_raw = dw_read_u64_le(req + off);
    float max_w = dw_read_f32_le(req + off + 8);
    float max_h = dw_read_f32_le(req + off + 12);
    uint32_t u16_len = dw_read_u32_le(req + off + 16);
    off += 20;

    if (fmt_raw == 0) {
      return (int32_t)0x80004003u;
    }
    uint64_t byte_len64 = (uint64_t)u16_len * 2u;
    if (byte_len64 > (uint64_t)(req_len - off)) {
      return (int32_t)0x80070057u;
    }

    uint16_t *dyn_wstr = NULL;
    const uint16_t *wstr = empty_wstr;
    if (u16_len > 0u) {
      if (u16_len <= 255u) {
        memcpy(stack_wstr, req + off, (size_t)byte_len64);
        stack_wstr[u16_len] = 0;
        wstr = stack_wstr;
      } else {
        dyn_wstr = (uint16_t *)malloc((size_t)byte_len64 + 2u);
        if (dyn_wstr == NULL) {
          return (int32_t)0x8007000Eu;
        }
        memcpy(dyn_wstr, req + off, (size_t)byte_len64);
        dyn_wstr[u16_len] = 0;
        wstr = dyn_wstr;
      }
    }
    off += (int32_t)byte_len64;

    dw_measure_out_t item_out;
    memset(&item_out, 0, sizeof(item_out));
    int32_t hr = dw_measure_item(
        factory, fvtbl, (void *)(uintptr_t)fmt_raw, wstr, u16_len, max_w,
        max_h, &item_out);
    if (dyn_wstr != NULL) {
      free(dyn_wstr);
    }
    if (hr < 0) {
      return hr;
    }
    memcpy(out + (size_t)i * 16u, &item_out, sizeof(item_out));
  }
  return 0;
}

int32_t win32_dwrite_measure_batch(
    uint64_t factory_raw, moonbit_bytes_t req_buf, int32_t req_len,
    moonbit_bytes_t out_buf, int32_t out_cap) {
  if (factory_raw == 0) {
    return (int32_t)0x80004003u; /* E_POINTER */
  }
  if (req_buf == NULL || req_len < 4 || out_cap < 0 ||
      req_len > (int32_t)Moonbit_array_length(req_buf)) {
    return (int32_t)0x80070057u;
  }
  if (out_cap > 0 &&
      (out_buf == NULL || out_cap > (int32_t)Moonbit_array_length(out_buf))) {
    return (int32_t)0x80070057u;
  }
  uint32_t count = dw_read_u32_le((const uint8_t *)req_buf);
  if ((uint64_t)count * 16u > (uint64_t)out_cap ||
      (count > 0u && out_buf == NULL)) {
    return (int32_t)0x80070057u;
  }
  if (count == 0u) {
    return 0;
  }

  size_t need = (size_t)count * 16u;
  uint8_t stack_out[512];
  uint8_t *heap_out = NULL;
  uint8_t *tmp_out = stack_out;
  if (need > sizeof(stack_out)) {
    heap_out = (uint8_t *)calloc(1, need);
    if (heap_out == NULL) {
      return (int32_t)0x8007000Eu; /* E_OUTOFMEMORY */
    }
    tmp_out = heap_out;
  } else {
    memset(stack_out, 0, need);
  }

  moonbit_incref(req_buf);
  int32_t tok = win32_gil_release();
  int32_t hr = dw_measure_batch_internal(
      (void *)(uintptr_t)factory_raw, (const uint8_t *)req_buf, req_len,
      tmp_out, (int32_t)need);
  win32_gil_restore(tok);
  moonbit_decref(req_buf);

  if (hr >= 0) {
    memcpy(out_buf, tmp_out, need);
  }
  if (heap_out != NULL) {
    free(heap_out);
  }
  return hr;
}

/* ----------------------------------------------------------------------------
 * Parallel ThreadPool batch measurement (P4-3).
 * Calling thread pre-parses/validates item headers once; worker threads never
 * touch MoonBit heap/RC and write each result to its disjoint slot i * 16.
 * ------------------------------------------------------------------------- */
typedef struct {
  void *format;
  const uint8_t *utf16_bytes;
  uint32_t u16_len;
  float max_w;
  float max_h;
} dw_parsed_item_t;

typedef struct {
  void *factory;
  void **fvtbl;
  const dw_parsed_item_t *items;
  uint32_t count;
  uint8_t *out;
  volatile long next_idx;
  volatile long first_hr;
} dw_parallel_ctx_t;

static void dw_parallel_worker_run(dw_parallel_ctx_t *ctx) {
  uint16_t empty_wstr[1] = {0};
  uint16_t stack_wstr[256];
  for (;;) {
    if (dw_atomic_load(&ctx->first_hr) < 0) {
      break;
    }
    long raw_idx = dw_atomic_fetch_add1(&ctx->next_idx);
    if (raw_idx < 0 || (uint32_t)raw_idx >= ctx->count) {
      break;
    }
    uint32_t idx = (uint32_t)raw_idx;
    const dw_parsed_item_t *it = &ctx->items[idx];
    uint16_t *dyn_wstr = NULL;
    const uint16_t *wstr = empty_wstr;
    if (it->u16_len > 0u) {
      size_t byte_len = (size_t)it->u16_len * 2u;
      if (it->u16_len <= 255u) {
        memcpy(stack_wstr, it->utf16_bytes, byte_len);
        stack_wstr[it->u16_len] = 0;
        wstr = stack_wstr;
      } else {
        dyn_wstr = (uint16_t *)malloc(byte_len + 2u);
        if (dyn_wstr == NULL) {
          dw_atomic_record_err(&ctx->first_hr, (int32_t)0x8007000Eu);
          break;
        }
        memcpy(dyn_wstr, it->utf16_bytes, byte_len);
        dyn_wstr[it->u16_len] = 0;
        wstr = dyn_wstr;
      }
    }
    dw_measure_out_t item_out;
    memset(&item_out, 0, sizeof(item_out));
    int32_t hr = dw_measure_item(
        ctx->factory, ctx->fvtbl, it->format, wstr, it->u16_len, it->max_w,
        it->max_h, &item_out);
    if (dyn_wstr != NULL) {
      free(dyn_wstr);
    }
    if (hr < 0) {
      dw_atomic_record_err(&ctx->first_hr, hr);
      break;
    }
    memcpy(ctx->out + (size_t)idx * 16u, &item_out, sizeof(item_out));
  }
}

#ifdef _WIN32
static VOID CALLBACK dw_tp_work_cb(
    PTP_CALLBACK_INSTANCE inst, PVOID context, PTP_WORK work) {
  (void)inst;
  (void)work;
  dw_parallel_worker_run((dw_parallel_ctx_t *)context);
}
#else
static void *dw_pthread_cb(void *arg) {
  dw_parallel_worker_run((dw_parallel_ctx_t *)arg);
  return NULL;
}
#endif

static uint32_t dw_pick_worker_count(uint32_t count, int32_t max_threads) {
  uint32_t workers = 0;
  if (max_threads <= 0) {
#ifdef _WIN32
    DWORD ncpu = GetActiveProcessorCount(ALL_PROCESSOR_GROUPS);
    workers = ncpu == 0u ? 4u : (ncpu > 16u ? 16u : (uint32_t)ncpu);
#else
    workers = 4u;
#endif
  } else if (max_threads > 64) {
    workers = 64u;
  } else {
    workers = (uint32_t)max_threads;
  }
  if (workers > count) {
    workers = count;
  }
  return workers == 0u ? 1u : workers;
}

static int32_t dw_measure_batch_parallel_internal(
    void *factory, const uint8_t *req, int32_t req_len, uint8_t *out,
    int32_t out_cap, int32_t max_threads) {
  if (req == NULL || req_len < 4) {
    return (int32_t)0x80070057u; /* E_INVALIDARG */
  }
  uint32_t count = dw_read_u32_le(req);
  if ((uint64_t)count * 16u > (uint64_t)out_cap ||
      (count > 0u && out == NULL)) {
    return (int32_t)0x80070057u;
  }
  if (count == 0u) {
    return 0;
  }

  dw_parsed_item_t stack_items[64];
  dw_parsed_item_t *dyn_items = NULL;
  dw_parsed_item_t *items = stack_items;
  if (count > 64u) {
    dyn_items = (dw_parsed_item_t *)malloc(
        (size_t)count * sizeof(dw_parsed_item_t));
    if (dyn_items == NULL) {
      return (int32_t)0x8007000Eu;
    }
    items = dyn_items;
  }

  int32_t off = 4;
  for (uint32_t i = 0; i < count; i++) {
    if (20 > req_len - off) {
      if (dyn_items != NULL) {
        free(dyn_items);
      }
      return (int32_t)0x80070057u;
    }
    uint64_t fmt_raw = dw_read_u64_le(req + off);
    float max_w = dw_read_f32_le(req + off + 8);
    float max_h = dw_read_f32_le(req + off + 12);
    uint32_t u16_len = dw_read_u32_le(req + off + 16);
    off += 20;

    if (fmt_raw == 0) {
      if (dyn_items != NULL) {
        free(dyn_items);
      }
      return (int32_t)0x80004003u;
    }
    uint64_t byte_len64 = (uint64_t)u16_len * 2u;
    if (byte_len64 > (uint64_t)(req_len - off)) {
      if (dyn_items != NULL) {
        free(dyn_items);
      }
      return (int32_t)0x80070057u;
    }
    items[i].format = (void *)(uintptr_t)fmt_raw;
    items[i].utf16_bytes = req + off;
    items[i].u16_len = u16_len;
    items[i].max_w = max_w;
    items[i].max_h = max_h;
    off += (int32_t)byte_len64;
  }

  dw_parallel_ctx_t ctx;
  ctx.factory = factory;
  ctx.fvtbl = *(void ***)factory;
  ctx.items = items;
  ctx.count = count;
  ctx.out = out;
  ctx.next_idx = 0;
  ctx.first_hr = 0;

  uint32_t workers = dw_pick_worker_count(count, max_threads);
  if (workers <= 1u) {
    dw_parallel_worker_run(&ctx);
  } else {
#ifdef _WIN32
    PTP_WORK tp = CreateThreadpoolWork(dw_tp_work_cb, &ctx, NULL);
    if (tp == NULL) {
      dw_parallel_worker_run(&ctx);
    } else {
      for (uint32_t w = 1u; w < workers; w++) {
        SubmitThreadpoolWork(tp);
      }
      dw_parallel_worker_run(&ctx);
      WaitForThreadpoolWorkCallbacks(tp, FALSE);
      CloseThreadpoolWork(tp);
    }
#else
    pthread_t tids[63];
    uint32_t spawned = 0;
    for (uint32_t w = 1u; w < workers && spawned < 63u; w++) {
      if (pthread_create(&tids[spawned], NULL, dw_pthread_cb, &ctx) == 0) {
        spawned += 1u;
      }
    }
    dw_parallel_worker_run(&ctx);
    for (uint32_t w = 0u; w < spawned; w++) {
      pthread_join(tids[w], NULL);
    }
#endif
  }

  if (dyn_items != NULL) {
    free(dyn_items);
  }
  return (int32_t)dw_atomic_load(&ctx.first_hr);
}

int32_t win32_dwrite_measure_batch_parallel(
    uint64_t factory_raw, moonbit_bytes_t req_buf, int32_t req_len,
    moonbit_bytes_t out_buf, int32_t out_cap, int32_t max_threads) {
  if (factory_raw == 0) {
    return (int32_t)0x80004003u; /* E_POINTER */
  }
  if (req_buf == NULL || req_len < 4 || out_cap < 0 ||
      req_len > (int32_t)Moonbit_array_length(req_buf)) {
    return (int32_t)0x80070057u;
  }
  if (out_cap > 0 &&
      (out_buf == NULL || out_cap > (int32_t)Moonbit_array_length(out_buf))) {
    return (int32_t)0x80070057u;
  }
  uint32_t count = dw_read_u32_le((const uint8_t *)req_buf);
  if ((uint64_t)count * 16u > (uint64_t)out_cap ||
      (count > 0u && out_buf == NULL)) {
    return (int32_t)0x80070057u;
  }
  if (count == 0u) {
    return 0;
  }

  size_t need = (size_t)count * 16u;
  uint8_t stack_out[512];
  uint8_t *heap_out = NULL;
  uint8_t *tmp_out = stack_out;
  if (need > sizeof(stack_out)) {
    heap_out = (uint8_t *)calloc(1, need);
    if (heap_out == NULL) {
      return (int32_t)0x8007000Eu; /* E_OUTOFMEMORY */
    }
    tmp_out = heap_out;
  } else {
    memset(stack_out, 0, need);
  }

  moonbit_incref(req_buf);
  int32_t tok = win32_gil_release();
  int32_t hr = dw_measure_batch_parallel_internal(
      (void *)(uintptr_t)factory_raw, (const uint8_t *)req_buf, req_len,
      tmp_out, (int32_t)need, max_threads);
  win32_gil_restore(tok);
  moonbit_decref(req_buf);

  if (hr >= 0) {
    memcpy(out_buf, tmp_out, need);
  }
  if (heap_out != NULL) {
    free(heap_out);
  }
  return hr;
}

/* ----------------------------------------------------------------------------
 * In-process COM vtable self-test (thread-safe across macOS & Windows 11).
 * ------------------------------------------------------------------------- */
typedef struct dw_mock_factory_s {
  void **vtbl;
  volatile long created;
  volatile long released;
  int32_t fail_on_len;
} dw_mock_factory_t;

typedef struct {
  void **vtbl;
  dw_mock_factory_t *owner;
  uint32_t len;
  float max_w;
  float max_h;
  uint32_t line_count;
} dw_mock_layout_t;

static uint32_t WIN32_COM_CALL mock_dw_layout_release(void *self) {
  dw_mock_layout_t *l = (dw_mock_layout_t *)self;
  dw_mock_factory_t *owner = l->owner;
  free(l);
  if (owner != NULL) {
    dw_atomic_inc(&owner->released);
  }
  return 0u;
}

static int32_t WIN32_COM_CALL mock_dw_get_line_metrics(
    void *self, dw_line_metrics_t *lines, uint32_t max_lines,
    uint32_t *actual_lines) {
  dw_mock_layout_t *l = (dw_mock_layout_t *)self;
  *actual_lines = l->line_count;
  if (max_lines < l->line_count) {
    return (int32_t)0x8007007Au; /* E_NOT_SUFFICIENT_BUFFER */
  }
  for (uint32_t i = 0; i < l->line_count; i++) {
    memset(&lines[i], 0, sizeof(dw_line_metrics_t));
    lines[i].height = 16.0f;
    lines[i].baseline = 12.5f + (float)i;
  }
  return 0;
}

static int32_t WIN32_COM_CALL mock_dw_get_metrics(
    void *self, dw_text_metrics_t *tm) {
  dw_mock_layout_t *l = (dw_mock_layout_t *)self;
  memset(tm, 0, sizeof(*tm));
  float raw_w = (float)l->len * 8.0f;
  tm->width = raw_w < l->max_w ? raw_w : l->max_w;
  tm->width_including_trailing_whitespace = tm->width;
  tm->height = (float)l->line_count * 16.0f;
  tm->layout_width = l->max_w;
  tm->layout_height = l->max_h;
  tm->line_count = l->line_count;
  return 0;
}

static void *g_mock_dw_layout_vtbl[64];

static int32_t WIN32_COM_CALL mock_dw_create_layout(
    void *self, const uint16_t *str, uint32_t len, void *fmt, float max_w,
    float max_h, void **out_layout) {
  (void)str;
  (void)fmt;
  dw_mock_factory_t *f = (dw_mock_factory_t *)self;
  if (f->fail_on_len >= 0 && (int32_t)len == f->fail_on_len) {
    *out_layout = NULL;
    return (int32_t)0x80004005u; /* E_FAIL */
  }
  dw_mock_layout_t *l = (dw_mock_layout_t *)calloc(1, sizeof(dw_mock_layout_t));
  if (l == NULL) {
    return (int32_t)0x8007000Eu;
  }
  l->vtbl = g_mock_dw_layout_vtbl;
  l->owner = f;
  l->len = len;
  l->max_w = max_w;
  l->max_h = max_h;
  /* Trigger >8-line fallback when len >= 20 so both GetLineMetrics paths run. */
  l->line_count = len == 0u ? 1u : (len >= 20u ? 10u : 2u);
  dw_atomic_inc(&f->created);
  *out_layout = l;
  return 0;
}

static void dw_init_mock_vtbls(void *fvtbl[20]) {
  memset(g_mock_dw_layout_vtbl, 0, sizeof(g_mock_dw_layout_vtbl));
  g_mock_dw_layout_vtbl[2] = (void *)mock_dw_layout_release;
  g_mock_dw_layout_vtbl[59] = (void *)mock_dw_get_line_metrics;
  g_mock_dw_layout_vtbl[60] = (void *)mock_dw_get_metrics;

  memset(fvtbl, 0, sizeof(void *) * 20u);
  fvtbl[18] = (void *)mock_dw_create_layout;
}

int32_t win32_dwrite_batch_self_test(
    moonbit_bytes_t req_buf, int32_t req_len, moonbit_bytes_t out_buf,
    int32_t out_cap) {
  if (req_buf == NULL || req_len < 4 || out_cap < 0 ||
      req_len > (int32_t)Moonbit_array_length(req_buf)) {
    return (int32_t)0x80070057u;
  }
  if (out_cap > 0 &&
      (out_buf == NULL || out_cap > (int32_t)Moonbit_array_length(out_buf))) {
    return (int32_t)0x80070057u;
  }
  void *fvtbl[20];
  dw_init_mock_vtbls(fvtbl);

  dw_mock_factory_t fac;
  fac.vtbl = fvtbl;
  fac.created = 0;
  fac.released = 0;
  fac.fail_on_len = -1;

  int32_t hr = dw_measure_batch_internal(
      &fac, (const uint8_t *)req_buf, req_len, (uint8_t *)out_buf, out_cap);
  if (hr < 0) {
    return hr;
  }
  long created = dw_atomic_load(&fac.created);
  long released = dw_atomic_load(&fac.released);
  if (created != released) {
    return (int32_t)0x8000FFFFu; /* E_UNEXPECTED */
  }
  return (int32_t)created;
}

int32_t win32_dwrite_batch_parallel_self_test(
    moonbit_bytes_t req_buf, int32_t req_len, moonbit_bytes_t out_buf,
    int32_t out_cap, int32_t max_threads, int32_t fail_on_len) {
  if (req_buf == NULL || req_len < 4 || out_cap < 0 ||
      req_len > (int32_t)Moonbit_array_length(req_buf)) {
    return (int32_t)0x80070057u;
  }
  if (out_cap > 0 &&
      (out_buf == NULL || out_cap > (int32_t)Moonbit_array_length(out_buf))) {
    return (int32_t)0x80070057u;
  }
  uint32_t count = dw_read_u32_le((const uint8_t *)req_buf);
  if ((uint64_t)count * 16u > (uint64_t)out_cap ||
      (count > 0u && out_buf == NULL)) {
    return (int32_t)0x80070057u;
  }
  if (count == 0u) {
    return 0;
  }

  size_t need = (size_t)count * 16u;
  uint8_t stack_out[512];
  uint8_t *heap_out = NULL;
  uint8_t *tmp_out = stack_out;
  if (need > sizeof(stack_out)) {
    heap_out = (uint8_t *)calloc(1, need);
    if (heap_out == NULL) {
      return (int32_t)0x8007000Eu;
    }
    tmp_out = heap_out;
  } else {
    memset(stack_out, 0, need);
  }

  void *fvtbl[20];
  dw_init_mock_vtbls(fvtbl);

  dw_mock_factory_t fac;
  fac.vtbl = fvtbl;
  fac.created = 0;
  fac.released = 0;
  fac.fail_on_len = fail_on_len;

  moonbit_incref(req_buf);
  int32_t tok = win32_gil_release();
  int32_t hr = dw_measure_batch_parallel_internal(
      &fac, (const uint8_t *)req_buf, req_len, tmp_out, (int32_t)need,
      max_threads);
  win32_gil_restore(tok);
  moonbit_decref(req_buf);

  if (hr >= 0) {
    memcpy(out_buf, tmp_out, need);
  }
  if (heap_out != NULL) {
    free(heap_out);
  }

  long created = dw_atomic_load(&fac.created);
  long released = dw_atomic_load(&fac.released);
  if (created != released) {
    return (int32_t)0x8000FFFFu; /* E_UNEXPECTED */
  }
  if (hr < 0) {
    return hr;
  }
  return (int32_t)created;
}
