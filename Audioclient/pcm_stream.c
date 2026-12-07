/*
 * Native float32 interleaved PCM output/input stream for WASAPI shared-mode
 * render/capture (plus deterministic software/mock ring buffer mode for host
 * unit testing).
 *
 * Concurrency & real-time safety architecture:
 * - Thin MoonBit GC handle (`pcm_stream_handle_t`) wraps a heap-allocated,
 *   atomically refcounted `pcm_stream_inner_t` so in-flight control calls,
 *   the WASAPI RT thread, and background GC disposal never UAF.
 * - Lock-free SPSC atomic ring buffer (monotonic 64-bit `write_idx` / `read_idx`)
 *   and atomic clock/state snapshots: the MMCSS "Pro Audio" RT audio thread
 *   NEVER acquires any mutex or CRITICAL_SECTION.
 * - Control-plane mutex (`ctrl_mu`) serializes `start`/`suspend`/`resume`/`close`
 *   (always acquired AFTER `win32_gil_release()`); `pcm_send_ctrl_win` waits on
 *   `{ctrl_done_ev, stop_ev}` so concurrent `close()` wakes waiters cleanly.
 * - Perceus GC finalizer NEVER releases the GIL or waits on the audio thread:
 *   real streams offload teardown to `win32_bg_dispose_submit()`.
 * - Zero new static .lib dependencies; strict C11 (/std:c11 MSVC, -std=c11 Clang).
 */
#include <moonbit.h>
#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>

extern int32_t win32_gil_release(void);
extern void win32_gil_restore(int32_t token);
typedef void (*win32_bg_dispose_fn)(void *ctx);
extern void win32_bg_dispose_init(void);
extern void win32_bg_dispose_submit(void *ctx, win32_bg_dispose_fn fn);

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

enum {
  PCM_STATE_CREATED = 0,
  PCM_STATE_RUNNING = 1,
  PCM_STATE_SUSPENDED = 2,
  PCM_STATE_CLOSED = 3
};

enum {
  PCM_CMD_NONE = 0,
  PCM_CMD_START = 1,
  PCM_CMD_SUSPEND = 2,
  PCM_CMD_RESUME = 3
};

static volatile int64_t g_live_pcm_streams = 0;

static void pcm_inc_live(void) {
#ifdef _WIN32
  InterlockedIncrement64((volatile LONG64 *)&g_live_pcm_streams);
#else
  __atomic_add_fetch(&g_live_pcm_streams, 1, __ATOMIC_SEQ_CST);
#endif
}

static void pcm_dec_live(void) {
#ifdef _WIN32
  InterlockedDecrement64((volatile LONG64 *)&g_live_pcm_streams);
#else
  __atomic_sub_fetch(&g_live_pcm_streams, 1, __ATOMIC_SEQ_CST);
#endif
}

static int64_t pcm_load_live(void) {
#ifdef _WIN32
  return InterlockedCompareExchange64((volatile LONG64 *)&g_live_pcm_streams, 0, 0);
#else
  return __atomic_load_n(&g_live_pcm_streams, __ATOMIC_SEQ_CST);
#endif
}

static int32_t pcm_atomic_inc_i32(volatile int32_t *p) {
#ifdef _WIN32
  return (int32_t)InterlockedIncrement((volatile LONG *)p);
#else
  return __atomic_add_fetch(p, 1, __ATOMIC_SEQ_CST);
#endif
}

static int32_t pcm_atomic_dec_i32(volatile int32_t *p) {
#ifdef _WIN32
  return (int32_t)InterlockedDecrement((volatile LONG *)p);
#else
  return __atomic_sub_fetch(p, 1, __ATOMIC_SEQ_CST);
#endif
}

static int32_t pcm_atomic_load_i32(volatile int32_t *p) {
#ifdef _WIN32
  return (int32_t)InterlockedCompareExchange((volatile LONG *)p, 0, 0);
#else
  return __atomic_load_n(p, __ATOMIC_ACQUIRE);
#endif
}

static void pcm_atomic_store_i32(volatile int32_t *p, int32_t v) {
#ifdef _WIN32
  InterlockedExchange((volatile LONG *)p, (LONG)v);
#else
  __atomic_store_n(p, v, __ATOMIC_RELEASE);
#endif
}

static int32_t pcm_atomic_xchg_i32(volatile int32_t *p, int32_t v) {
#ifdef _WIN32
  return (int32_t)InterlockedExchange((volatile LONG *)p, (LONG)v);
#else
  return __atomic_exchange_n(p, v, __ATOMIC_SEQ_CST);
#endif
}

static uint32_t pcm_atomic_load_u32(volatile uint32_t *p) {
#ifdef _WIN32
  return (uint32_t)InterlockedCompareExchange((volatile LONG *)p, 0, 0);
#else
  return __atomic_load_n(p, __ATOMIC_ACQUIRE);
#endif
}

#ifdef _WIN32
static void pcm_atomic_store_u32(volatile uint32_t *p, uint32_t v) {
  InterlockedExchange((volatile LONG *)p, (LONG)v);
}
#endif

static uint64_t pcm_atomic_load_u64(volatile uint64_t *p) {
#ifdef _WIN32
  return (uint64_t)InterlockedCompareExchange64((volatile LONG64 *)p, 0, 0);
#else
  return __atomic_load_n(p, __ATOMIC_ACQUIRE);
#endif
}

static void pcm_atomic_store_u64(volatile uint64_t *p, uint64_t v) {
#ifdef _WIN32
  InterlockedExchange64((volatile LONG64 *)p, (LONG64)v);
#else
  __atomic_store_n(p, v, __ATOMIC_RELEASE);
#endif
}

static void pcm_atomic_add_u64(volatile uint64_t *p, uint64_t delta) {
#ifdef _WIN32
  InterlockedExchangeAdd64((volatile LONG64 *)p, (LONG64)delta);
#else
  __atomic_add_fetch(p, delta, __ATOMIC_RELAXED);
#endif
}

typedef struct {
  uint64_t frames_written;
  uint64_t frames_played;
  uint64_t clock_position;
  uint64_t clock_frequency;
  uint64_t qpc_position;
  uint32_t queued_frames;
  uint32_t buffer_frames;
  uint32_t sample_rate;
  uint32_t channels;
  uint64_t underruns;
} pcm_clock_snapshot_t;

typedef struct {
  volatile int32_t refs;
  uint32_t sample_rate;
  uint32_t channels;
  uint32_t buffer_ms;
  uint32_t ring_frames;
  volatile uint32_t device_buffer_frames;
  int32_t is_mock;
  int32_t is_capture;
  volatile int32_t state;
  volatile int32_t closed;
  volatile int32_t counted_live;

  /* Lock-free SPSC ring buffer: write_idx is producer-owned, read_idx is
   * consumer-owned; flush_to lets clear_buffer request an RT-safe skip. */
  float *ring;
  volatile uint64_t read_idx;
  volatile uint64_t write_idx;
  volatile uint64_t flush_to;

  /* Atomic telemetry/clock counters (RT audio thread never locks). */
  volatile uint64_t frames_written;
  volatile uint64_t frames_played;
  volatile uint64_t clock_position;
  volatile uint64_t clock_frequency;
  volatile uint64_t qpc_position;
  volatile uint64_t underruns;

#ifdef _WIN32
  /* Control-plane mutex: ONLY acquired by control calls & close (never RT thread). */
  CRITICAL_SECTION ctrl_mu;
  HANDLE thread;
  HANDLE init_done_ev;
  HANDLE stop_ev;
  HANDLE ctrl_ev;
  HANDLE ctrl_done_ev;
  HANDLE buffer_ev;
  volatile int32_t init_hr;
  volatile int32_t pending_cmd;
  volatile int32_t ctrl_hr;
#else
  pthread_mutex_t ctrl_mu;
#endif
} pcm_stream_inner_t;

typedef struct {
  pcm_stream_inner_t *inner;
} pcm_stream_handle_t;

static void pcm_ctrl_lock(pcm_stream_inner_t *s) {
#ifdef _WIN32
  EnterCriticalSection(&s->ctrl_mu);
#else
  pthread_mutex_lock(&s->ctrl_mu);
#endif
}

static void pcm_ctrl_unlock(pcm_stream_inner_t *s) {
#ifdef _WIN32
  LeaveCriticalSection(&s->ctrl_mu);
#else
  pthread_mutex_unlock(&s->ctrl_mu);
#endif
}

static void pcm_inner_retain(pcm_stream_inner_t *s) {
  if (s != NULL) {
    pcm_atomic_inc_i32(&s->refs);
  }
}

static void pcm_inner_release(pcm_stream_inner_t *s) {
  if (s == NULL) {
    return;
  }
  if (pcm_atomic_dec_i32(&s->refs) == 0) {
#ifdef _WIN32
    if (s->thread != NULL) {
      CloseHandle(s->thread);
      s->thread = NULL;
    }
    if (s->init_done_ev != NULL) CloseHandle(s->init_done_ev);
    if (s->stop_ev != NULL) CloseHandle(s->stop_ev);
    if (s->ctrl_ev != NULL) CloseHandle(s->ctrl_ev);
    if (s->ctrl_done_ev != NULL) CloseHandle(s->ctrl_done_ev);
    if (s->buffer_ev != NULL) CloseHandle(s->buffer_ev);
    DeleteCriticalSection(&s->ctrl_mu);
#else
    pthread_mutex_destroy(&s->ctrl_mu);
#endif
    free(s->ring);
    free(s);
  }
}

static pcm_stream_inner_t *pcm_handle_inner(void *obj) {
  if (obj == NULL) return NULL;
  return ((pcm_stream_handle_t *)obj)->inner;
}

static uint32_t ring_queued_frames(pcm_stream_inner_t *s) {
  uint64_t w = pcm_atomic_load_u64(&s->write_idx);
  uint64_t r = pcm_atomic_load_u64(&s->read_idx);
  uint64_t ft = pcm_atomic_load_u64(&s->flush_to);
  if (ft > r) {
    r = ft;
  }
  if (w <= r) {
    return 0u;
  }
  uint64_t diff = w - r;
  return diff > s->ring_frames ? s->ring_frames : (uint32_t)diff;
}

/* Lock-free SPSC producer write (output push on MoonBit thread). */
static uint32_t ring_write_spsc(
    pcm_stream_inner_t *s, const float *src, uint32_t frames) {
  if (frames == 0u || s->ring == NULL) {
    return 0u;
  }
  uint64_t w = pcm_atomic_load_u64(&s->write_idx);
  uint64_t r = pcm_atomic_load_u64(&s->read_idx);
  uint64_t used = (w >= r) ? (w - r) : (uint64_t)s->ring_frames;
  if (used >= s->ring_frames) {
    return 0u;
  }
  uint32_t free_frames = s->ring_frames - (uint32_t)used;
  uint32_t take = frames < free_frames ? frames : free_frames;
  if (take == 0u) {
    return 0u;
  }
  uint32_t ch = s->channels;
  uint32_t write_pos = (uint32_t)(w % (uint64_t)s->ring_frames);
  uint32_t first = s->ring_frames - write_pos;
  if (take <= first) {
    memcpy(
        s->ring + (size_t)write_pos * ch, src,
        (size_t)take * ch * sizeof(float));
  } else {
    memcpy(
        s->ring + (size_t)write_pos * ch, src,
        (size_t)first * ch * sizeof(float));
    uint32_t rem = take - first;
    memcpy(
        s->ring, src + (size_t)first * ch, (size_t)rem * ch * sizeof(float));
  }
  pcm_atomic_store_u64(&s->write_idx, w + (uint64_t)take);
  pcm_atomic_add_u64(&s->frames_written, (uint64_t)take);
  return take;
}

/* Lock-free SPSC consumer read (RT WASAPI render thread or capture pull). */
static uint32_t ring_read_spsc(
    pcm_stream_inner_t *s, float *dst, uint32_t max_frames) {
  if (max_frames == 0u || s->ring == NULL) {
    return 0u;
  }
  uint64_t r = pcm_atomic_load_u64(&s->read_idx);
  uint64_t ft = pcm_atomic_load_u64(&s->flush_to);
  if (ft > r) {
    r = ft;
    pcm_atomic_store_u64(&s->read_idx, r);
  }
  uint64_t w = pcm_atomic_load_u64(&s->write_idx);
  if (w <= r) {
    return 0u;
  }
  uint64_t avail64 = w - r;
  uint32_t avail = avail64 > s->ring_frames ? s->ring_frames : (uint32_t)avail64;
  uint32_t take = max_frames < avail ? max_frames : avail;
  uint32_t ch = s->channels;
  uint32_t read_pos = (uint32_t)(r % (uint64_t)s->ring_frames);
  uint32_t first = s->ring_frames - read_pos;
  if (take <= first) {
    memcpy(
        dst, s->ring + (size_t)read_pos * ch,
        (size_t)take * ch * sizeof(float));
  } else {
    memcpy(
        dst, s->ring + (size_t)read_pos * ch,
        (size_t)first * ch * sizeof(float));
    uint32_t rem = take - first;
    memcpy(
        dst + (size_t)first * ch, s->ring, (size_t)rem * ch * sizeof(float));
  }
  pcm_atomic_store_u64(&s->read_idx, r + (uint64_t)take);
  return take;
}

/* Lock-free SPSC producer write for capture (drops excess frames on overflow
 * without mutating consumer read_idx, preserving SPSC race-freedom). */
static uint32_t ring_write_capture_spsc(
    pcm_stream_inner_t *s, const float *src, uint32_t frames) {
  if (frames == 0u || s->ring == NULL) {
    return 0u;
  }
  uint32_t wrote = ring_write_spsc(s, src, frames);
  if (wrote < frames) {
    pcm_atomic_add_u64(&s->underruns, (uint64_t)(frames - wrote));
  }
  return wrote;
}

#ifdef _WIN32

typedef HRESULT(WINAPI *ole_co_init_ex_fn)(LPVOID, DWORD);
typedef void(WINAPI *ole_co_uninit_fn)(void);
typedef HRESULT(WINAPI *ole_co_create_fn)(
    const GUID *, void *, DWORD, const GUID *, void **);
typedef HANDLE(WINAPI *avrt_set_fn)(LPCWSTR, LPDWORD);
typedef BOOL(WINAPI *avrt_revert_fn)(HANDLE);

typedef struct {
  ole_co_init_ex_fn co_init_ex;
  ole_co_uninit_fn co_uninit;
  ole_co_create_fn co_create;
  avrt_set_fn avrt_set;
  avrt_revert_fn avrt_revert;
} pcm_win_apis_t;

static pcm_win_apis_t g_pcm_win;
static INIT_ONCE g_pcm_win_once = INIT_ONCE_STATIC_INIT;

static void pcm_sym(HMODULE mod, const char *name, void *dst, size_t sz) {
  if (mod == NULL) {
    return;
  }
  FARPROC p = GetProcAddress(mod, name);
  if (p != NULL) {
    memcpy(dst, &p, sz);
  }
}

static BOOL CALLBACK pcm_win_init_cb(PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  HMODULE ole32 = GetModuleHandleW(L"ole32.dll");
  if (ole32 == NULL) {
    ole32 = LoadLibraryExW(L"ole32.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  }
  pcm_sym(ole32, "CoInitializeEx", &g_pcm_win.co_init_ex, sizeof(g_pcm_win.co_init_ex));
  pcm_sym(ole32, "CoUninitialize", &g_pcm_win.co_uninit, sizeof(g_pcm_win.co_uninit));
  pcm_sym(ole32, "CoCreateInstance", &g_pcm_win.co_create, sizeof(g_pcm_win.co_create));

  HMODULE avrt = GetModuleHandleW(L"avrt.dll");
  if (avrt == NULL) {
    avrt = LoadLibraryExW(L"avrt.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  }
  pcm_sym(avrt, "AvSetMmThreadCharacteristicsW", &g_pcm_win.avrt_set, sizeof(g_pcm_win.avrt_set));
  pcm_sym(avrt, "AvRevertMmThreadCharacteristics", &g_pcm_win.avrt_revert, sizeof(g_pcm_win.avrt_revert));
  return TRUE;
}

static void pcm_ensure_win_apis(void) {
  InitOnceExecuteOnce(&g_pcm_win_once, pcm_win_init_cb, NULL, NULL);
}

static const GUID k_clsid_mm_device_enumerator = {
    0xBCDE0395u, 0xE52Fu, 0x467Cu,
    {0x8Eu, 0x3Du, 0xC4u, 0x57u, 0x92u, 0x91u, 0x69u, 0x2Eu}};
static const GUID k_iid_mm_device_enumerator = {
    0xA95664D2u, 0x9614u, 0x4F35u,
    {0xA7u, 0x46u, 0xDEu, 0x8Du, 0xB6u, 0x36u, 0x17u, 0xE6u}};
static const GUID k_iid_iaudio_client = {
    0x1CB9AD4Cu, 0xDBFAu, 0x4C32u,
    {0xB1u, 0x78u, 0xC2u, 0xF5u, 0x68u, 0xA7u, 0x03u, 0xB2u}};
static const GUID k_iid_iaudio_render_client = {
    0xF294ACFCu, 0x3146u, 0x4483u,
    {0xA7u, 0xBFu, 0xADu, 0xDCu, 0xA7u, 0xC2u, 0x60u, 0xE2u}};
static const GUID k_iid_iaudio_capture_client = {
    0xC8ADBD64u, 0xE71Eu, 0x48A0u,
    {0xA4u, 0xDEu, 0x18u, 0x5Cu, 0x39u, 0x5Cu, 0xD3u, 0x17u}};
static const GUID k_iid_iaudio_clock = {
    0xCD63314Fu, 0x3FBAu, 0x4A1Bu,
    {0x81u, 0x2Cu, 0xEFu, 0x96u, 0x35u, 0x87u, 0x28u, 0xE7u}};
static const GUID k_subformat_ieee_float = {
    0x00000003u, 0x0000u, 0x0010u,
    {0x80u, 0x00u, 0x00u, 0xAAu, 0x00u, 0x38u, 0x9Bu, 0x71u}};

#pragma pack(push, 1)
typedef struct {
  uint16_t format_tag;
  uint16_t channels;
  uint32_t samples_per_sec;
  uint32_t avg_bytes_per_sec;
  uint16_t block_align;
  uint16_t bits_per_sample;
  uint16_t cb_size;
} pcm_wave_format_ex_t;

typedef struct {
  pcm_wave_format_ex_t format;
  uint16_t valid_bits_per_sample;
  uint32_t channel_mask;
  GUID sub_format;
} pcm_wave_format_extensible_t;
#pragma pack(pop)

typedef uint32_t(WIN32_COM_CALL *com_release_fn)(void *self);
typedef int32_t(WIN32_COM_CALL *mm_get_default_endpoint_fn)(
    void *self, int32_t data_flow, int32_t role, void **out_dev);
typedef int32_t(WIN32_COM_CALL *mm_device_activate_fn)(
    void *self, const GUID *iid, uint32_t clsctx, void *params, void **out);
typedef int32_t(WIN32_COM_CALL *ac_initialize_fn)(
    void *self, int32_t share_mode, uint32_t stream_flags,
    int64_t hns_buf_dur, int64_t hns_periodicity, const void *fmt,
    const GUID *session_guid);
typedef int32_t(WIN32_COM_CALL *ac_get_buffer_size_fn)(
    void *self, uint32_t *out_frames);
typedef int32_t(WIN32_COM_CALL *ac_get_padding_fn)(
    void *self, uint32_t *out_frames);
typedef int32_t(WIN32_COM_CALL *ac_start_stop_fn)(void *self);
typedef int32_t(WIN32_COM_CALL *ac_set_event_fn)(void *self, HANDLE ev);
typedef int32_t(WIN32_COM_CALL *ac_get_service_fn)(
    void *self, const GUID *iid, void **out);
typedef int32_t(WIN32_COM_CALL *arc_get_buffer_fn)(
    void *self, uint32_t frames, uint8_t **out_data);
typedef int32_t(WIN32_COM_CALL *arc_release_buffer_fn)(
    void *self, uint32_t frames, uint32_t flags);
typedef int32_t(WIN32_COM_CALL *acc_get_buffer_fn)(
    void *self, uint8_t **out_data, uint32_t *out_frames, uint32_t *out_flags,
    uint64_t *out_dev_pos, uint64_t *out_qpc_pos);
typedef int32_t(WIN32_COM_CALL *acc_release_buffer_fn)(
    void *self, uint32_t frames);
typedef int32_t(WIN32_COM_CALL *acc_get_next_packet_fn)(
    void *self, uint32_t *out_frames);
typedef int32_t(WIN32_COM_CALL *aclk_get_freq_fn)(void *self, uint64_t *freq);
typedef int32_t(WIN32_COM_CALL *aclk_get_pos_fn)(
    void *self, uint64_t *pos, uint64_t *qpc);

static void com_safe_release(void **pp) {
  if (pp != NULL && *pp != NULL) {
    void **vt = *(void ***)(*pp);
    ((com_release_fn)vt[2])(*pp);
    *pp = NULL;
  }
}

static uint32_t default_channel_mask(uint32_t ch) {
  switch (ch) {
  case 1u:
    return 0x4u;
  case 2u:
    return 0x3u;
  case 4u:
    return 0x33u;
  case 6u:
    return 0x3Fu;
  case 8u:
    return 0x63Fu;
  default:
    return 0u;
  }
}

static int32_t wasapi_pump_period(
    pcm_stream_inner_t *s, void *client, void *render, void *clock_obj,
    uint32_t dev_frames) {
  void **ac_vt = *(void ***)client;
  void **rc_vt = *(void ***)render;
  uint32_t padding = 0;
  int32_t hr = ((ac_get_padding_fn)ac_vt[6])(client, &padding);
  if (hr < 0) {
    return hr;
  }
  if (padding < dev_frames) {
    uint32_t avail = dev_frames - padding;
    uint8_t *dst = NULL;
    hr = ((arc_get_buffer_fn)rc_vt[3])(render, avail, &dst);
    if (hr < 0) {
      return hr;
    }
    uint32_t read_frames = ring_read_spsc(s, (float *)(void *)dst, avail);
    uint32_t flags = 0;
    if (read_frames == 0u) {
      flags = 2u; /* AUDCLNT_BUFFERFLAGS_SILENT */
      pcm_atomic_add_u64(&s->underruns, 1u);
    } else {
      if (read_frames < avail) {
        size_t rem_bytes = (size_t)(avail - read_frames) * s->channels * sizeof(float);
        memset(
            dst + (size_t)read_frames * s->channels * sizeof(float), 0,
            rem_bytes);
      }
      pcm_atomic_add_u64(&s->frames_played, (uint64_t)read_frames);
    }
    hr = ((arc_release_buffer_fn)rc_vt[4])(render, avail, flags);
    if (hr < 0) {
      return hr;
    }
  }
  if (clock_obj != NULL) {
    void **clk_vt = *(void ***)clock_obj;
    uint64_t pos = 0;
    uint64_t qpc = 0;
    if (((aclk_get_pos_fn)clk_vt[4])(clock_obj, &pos, &qpc) >= 0) {
      pcm_atomic_store_u64(&s->clock_position, pos);
      pcm_atomic_store_u64(&s->qpc_position, qpc);
    }
  }
  return 0;
}

static DWORD WINAPI pcm_render_thread_proc(LPVOID param) {
  pcm_stream_inner_t *s = (pcm_stream_inner_t *)param;
  pcm_ensure_win_apis();
  if (g_pcm_win.co_init_ex == NULL || g_pcm_win.co_create == NULL) {
    pcm_atomic_store_i32(&s->init_hr, (int32_t)0x80004005u); /* E_FAIL */
    SetEvent(s->init_done_ev);
    pcm_inner_release(s);
    return 1u;
  }

  HRESULT co_hr = g_pcm_win.co_init_ex(NULL, 0x0u /* COINIT_MULTITHREADED */);
  int should_co_uninit = (co_hr == S_OK || co_hr == S_FALSE);
  if (FAILED(co_hr) && co_hr != (HRESULT)0x80010106L /* RPC_E_CHANGED_MODE */) {
    pcm_atomic_store_i32(&s->init_hr, (int32_t)co_hr);
    SetEvent(s->init_done_ev);
    pcm_inner_release(s);
    return 1u;
  }

  void *enumerator = NULL;
  void *device = NULL;
  void *client = NULL;
  void *render = NULL;
  void *clock_obj = NULL;
  HANDLE avrt_handle = NULL;

  int32_t hr = (int32_t)g_pcm_win.co_create(
      &k_clsid_mm_device_enumerator, NULL, 0x17u /* CLSCTX_ALL */,
      &k_iid_mm_device_enumerator, &enumerator);
  if (hr < 0 || enumerator == NULL) {
    goto init_fail;
  }

  void **enum_vt = *(void ***)enumerator;
  hr = ((mm_get_default_endpoint_fn)enum_vt[4])(
      enumerator, 0 /* eRender */, 0 /* eConsole */, &device);
  if (hr < 0 || device == NULL) {
    goto init_fail;
  }

  void **dev_vt = *(void ***)device;
  hr = ((mm_device_activate_fn)dev_vt[3])(
      device, &k_iid_iaudio_client, 0x17u, NULL, &client);
  if (hr < 0 || client == NULL) {
    goto init_fail;
  }

  pcm_wave_format_extensible_t wfext;
  memset(&wfext, 0, sizeof(wfext));
  wfext.format.channels = (uint16_t)s->channels;
  wfext.format.samples_per_sec = s->sample_rate;
  wfext.format.bits_per_sample = 32u;
  wfext.format.block_align = (uint16_t)(s->channels * 4u);
  wfext.format.avg_bytes_per_sec = s->sample_rate * (uint32_t)wfext.format.block_align;

  /* AUDCLNT_STREAMFLAGS_EVENTCALLBACK | AUTOCONVERTPCM | SRC_DEFAULT_QUALITY */
  uint32_t stream_flags = 0x00040000u | 0x80000000u | 0x08000000u;
  int64_t hns_dur = (int64_t)s->buffer_ms * 10000LL;
  void **ac_vt = *(void ***)client;

  if (s->channels <= 2u) {
    wfext.format.format_tag = 3u; /* WAVE_FORMAT_IEEE_FLOAT */
    wfext.format.cb_size = 0u;
    hr = ((ac_initialize_fn)ac_vt[3])(
        client, 0 /* SHARED */, stream_flags, hns_dur, 0, &wfext.format, NULL);
    if (hr < 0) {
      wfext.format.format_tag = 0xFFFEu; /* WAVE_FORMAT_EXTENSIBLE */
      wfext.format.cb_size = 22u;
      wfext.valid_bits_per_sample = 32u;
      wfext.channel_mask = default_channel_mask(s->channels);
      wfext.sub_format = k_subformat_ieee_float;
      hr = ((ac_initialize_fn)ac_vt[3])(
          client, 0, stream_flags, hns_dur, 0, &wfext.format, NULL);
    }
  } else {
    wfext.format.format_tag = 0xFFFEu;
    wfext.format.cb_size = 22u;
    wfext.valid_bits_per_sample = 32u;
    wfext.channel_mask = default_channel_mask(s->channels);
    wfext.sub_format = k_subformat_ieee_float;
    hr = ((ac_initialize_fn)ac_vt[3])(
        client, 0, stream_flags, hns_dur, 0, &wfext.format, NULL);
  }
  if (hr < 0) {
    goto init_fail;
  }

  hr = ((ac_set_event_fn)ac_vt[13])(client, s->buffer_ev);
  if (hr < 0) {
    goto init_fail;
  }

  uint32_t dev_frames = 0;
  hr = ((ac_get_buffer_size_fn)ac_vt[4])(client, &dev_frames);
  if (hr < 0 || dev_frames == 0u) {
    if (hr >= 0) {
      hr = (int32_t)0x80004005u;
    }
    goto init_fail;
  }

  hr = ((ac_get_service_fn)ac_vt[14])(
      client, &k_iid_iaudio_render_client, &render);
  if (hr < 0 || render == NULL) {
    goto init_fail;
  }

  uint64_t clk_freq = (uint64_t)s->sample_rate;
  if (((ac_get_service_fn)ac_vt[14])(client, &k_iid_iaudio_clock, &clock_obj) >= 0 &&
      clock_obj != NULL) {
    void **clk_vt = *(void ***)clock_obj;
    uint64_t f = 0;
    if (((aclk_get_freq_fn)clk_vt[3])(clock_obj, &f) >= 0 && f > 0u) {
      clk_freq = f;
    }
  }

  pcm_atomic_store_u32(&s->device_buffer_frames, dev_frames);
  pcm_atomic_store_u64(&s->clock_frequency, clk_freq);

  if (g_pcm_win.avrt_set != NULL) {
    DWORD task_idx = 0;
    avrt_handle = g_pcm_win.avrt_set(L"Pro Audio", &task_idx);
  }

  pcm_atomic_store_i32(&s->init_hr, 0);
  SetEvent(s->init_done_ev);

  HANDLE wait_handles[3] = {s->stop_ev, s->ctrl_ev, s->buffer_ev};
  for (;;) {
    DWORD w = WaitForMultipleObjects(3u, wait_handles, FALSE, 50u);
    if (w == WAIT_OBJECT_0) {
      break;
    }
    if (w == WAIT_OBJECT_0 + 1u) {
      int32_t cmd = pcm_atomic_xchg_i32(&s->pending_cmd, PCM_CMD_NONE);
      int32_t cur_state = pcm_atomic_load_i32(&s->state);

      int32_t cmd_hr = 0;
      if (cmd == PCM_CMD_START || cmd == PCM_CMD_RESUME) {
        if (cur_state != PCM_STATE_RUNNING) {
          /* Pre-fill buffer before Start so WASAPI begins cleanly without glitching. */
          cmd_hr = wasapi_pump_period(s, client, render, clock_obj, dev_frames);
          if (cmd_hr >= 0) {
            cmd_hr = ((ac_start_stop_fn)ac_vt[10])(client);
            if (cmd_hr >= 0) {
              pcm_atomic_store_i32(&s->state, PCM_STATE_RUNNING);
            }
          }
        }
      } else if (cmd == PCM_CMD_SUSPEND) {
        if (cur_state == PCM_STATE_RUNNING) {
          cmd_hr = ((ac_start_stop_fn)ac_vt[11])(client);
          if (cmd_hr >= 0) {
            pcm_atomic_store_i32(&s->state, PCM_STATE_SUSPENDED);
          }
        }
      }
      pcm_atomic_store_i32(&s->ctrl_hr, cmd_hr);
      SetEvent(s->ctrl_done_ev);
      continue;
    }

    int32_t running = (pcm_atomic_load_i32(&s->state) == PCM_STATE_RUNNING);
    if (running) {
      int32_t phr = wasapi_pump_period(s, client, render, clock_obj, dev_frames);
      if (phr == (int32_t)0x88890004u /* AUDCLNT_E_DEVICE_INVALIDATED */ ||
          phr == (int32_t)0x88890010u /* AUDCLNT_E_SERVICE_NOT_RUNNING */) {
        pcm_atomic_store_i32(&s->state, PCM_STATE_SUSPENDED);
      } else if (phr < 0) {
        Sleep(5u);
      }
    }
  }
  goto cleanup;

init_fail:
  pcm_atomic_store_i32(&s->init_hr, hr < 0 ? hr : (int32_t)0x80004005u);
  SetEvent(s->init_done_ev);

cleanup:
  if (avrt_handle != NULL && g_pcm_win.avrt_revert != NULL) {
    g_pcm_win.avrt_revert(avrt_handle);
  }
  if (client != NULL) {
    void **ac_vt2 = *(void ***)client;
    ((ac_start_stop_fn)ac_vt2[11])(client);
  }
  com_safe_release(&clock_obj);
  com_safe_release(&render);
  com_safe_release(&client);
  com_safe_release(&device);
  com_safe_release(&enumerator);
  if (should_co_uninit && g_pcm_win.co_uninit != NULL) {
    g_pcm_win.co_uninit();
  }
  pcm_inner_release(s);
  return 0u;
}

static int32_t pcm_send_ctrl_win(pcm_stream_inner_t *s, int32_t cmd) {
  if (s == NULL) {
    return (int32_t)0x80004003u;
  }
  pcm_inner_retain(s);
  int32_t tok = win32_gil_release();
  pcm_ctrl_lock(s);
  int32_t hr;
  if (pcm_atomic_load_i32(&s->closed) || s->thread == NULL) {
    hr = (int32_t)0x88890001u; /* AUDCLNT_E_NOT_INITIALIZED */
  } else {
    pcm_atomic_store_i32(&s->pending_cmd, cmd);
    ResetEvent(s->ctrl_done_ev);
    SetEvent(s->ctrl_ev);
    HANDLE wait_ev[2] = {s->ctrl_done_ev, s->stop_ev};
    DWORD w = WaitForMultipleObjects(2u, wait_ev, FALSE, 5000u);
    if (w == WAIT_OBJECT_0) {
      hr = pcm_atomic_load_i32(&s->ctrl_hr);
    } else if (w == WAIT_OBJECT_0 + 1u) {
      hr = (int32_t)0x88890001u; /* woken by concurrent close */
    } else {
      hr = (int32_t)0x800705B4u; /* ERROR_TIMEOUT as HRESULT */
    }
  }
  pcm_ctrl_unlock(s);
  win32_gil_restore(tok);
  pcm_inner_release(s);
  return hr;
}

static int32_t wasapi_capture_drain(pcm_stream_inner_t *s, void *capture) {
  void **cc_vt = *(void ***)capture;
  for (;;) {
    uint32_t pkt_frames = 0;
    int32_t hr = ((acc_get_next_packet_fn)cc_vt[5])(capture, &pkt_frames);
    if (hr < 0) {
      return hr;
    }
    if (pkt_frames == 0u) {
      break;
    }
    uint8_t *src_bytes = NULL;
    uint32_t num_frames = 0;
    uint32_t flags = 0;
    uint64_t dev_pos = 0;
    uint64_t qpc_pos = 0;
    hr = ((acc_get_buffer_fn)cc_vt[3])(
        capture, &src_bytes, &num_frames, &flags, &dev_pos, &qpc_pos);
    if (hr < 0) {
      return hr;
    }
    if (hr == (int32_t)0x08890001u /* AUDCLNT_S_BUFFER_EMPTY */) {
      break;
    }
    if (num_frames > 0u) {
      if ((flags & 2u) != 0u || src_bytes == NULL) {
        float zeros[256];
        memset(zeros, 0, sizeof(zeros));
        uint32_t max_chunk = 256u / s->channels;
        uint32_t rem = num_frames;
        while (rem > 0u) {
          uint32_t c = rem < max_chunk ? rem : max_chunk;
          (void)ring_write_capture_spsc(s, zeros, c);
          rem -= c;
        }
      } else {
        (void)ring_write_capture_spsc(
            s, (const float *)(const void *)src_bytes, num_frames);
      }
    }
    hr = ((acc_release_buffer_fn)cc_vt[4])(capture, num_frames);
    if (hr < 0) {
      return hr;
    }
  }
  return 0;
}

static DWORD WINAPI pcm_capture_thread_proc(LPVOID param) {
  pcm_stream_inner_t *s = (pcm_stream_inner_t *)param;
  pcm_ensure_win_apis();
  if (g_pcm_win.co_init_ex == NULL || g_pcm_win.co_create == NULL) {
    pcm_atomic_store_i32(&s->init_hr, (int32_t)0x80004005u);
    SetEvent(s->init_done_ev);
    pcm_inner_release(s);
    return 1u;
  }
  HRESULT co_hr = g_pcm_win.co_init_ex(NULL, 0x0u);
  int should_co_uninit = (co_hr == S_OK || co_hr == S_FALSE);
  if (FAILED(co_hr) && co_hr != (HRESULT)0x80010106L) {
    pcm_atomic_store_i32(&s->init_hr, (int32_t)co_hr);
    SetEvent(s->init_done_ev);
    pcm_inner_release(s);
    return 1u;
  }

  void *enumerator = NULL;
  void *device = NULL;
  void *client = NULL;
  void *capture = NULL;
  HANDLE avrt_handle = NULL;

  int32_t hr = (int32_t)g_pcm_win.co_create(
      &k_clsid_mm_device_enumerator, NULL, 0x17u,
      &k_iid_mm_device_enumerator, &enumerator);
  if (hr < 0 || enumerator == NULL) {
    goto cap_init_fail;
  }
  void **enum_vt = *(void ***)enumerator;
  hr = ((mm_get_default_endpoint_fn)enum_vt[4])(
      enumerator, 1 /* eCapture */, 0 /* eConsole */, &device);
  if (hr < 0 || device == NULL) {
    goto cap_init_fail;
  }
  void **dev_vt = *(void ***)device;
  hr = ((mm_device_activate_fn)dev_vt[3])(
      device, &k_iid_iaudio_client, 0x17u, NULL, &client);
  if (hr < 0 || client == NULL) {
    goto cap_init_fail;
  }

  pcm_wave_format_extensible_t wfext;
  memset(&wfext, 0, sizeof(wfext));
  wfext.format.channels = (uint16_t)s->channels;
  wfext.format.samples_per_sec = s->sample_rate;
  wfext.format.bits_per_sample = 32u;
  wfext.format.block_align = (uint16_t)(s->channels * 4u);
  wfext.format.avg_bytes_per_sec =
      s->sample_rate * (uint32_t)wfext.format.block_align;
  uint32_t stream_flags = 0x00040000u | 0x80000000u | 0x08000000u;
  int64_t hns_dur = (int64_t)s->buffer_ms * 10000LL;
  void **ac_vt = *(void ***)client;

  wfext.format.format_tag = 3u;
  wfext.format.cb_size = 0u;
  hr = ((ac_initialize_fn)ac_vt[3])(
      client, 0, stream_flags, hns_dur, 0, &wfext.format, NULL);
  if (hr < 0) {
    wfext.format.format_tag = 0xFFFEu;
    wfext.format.cb_size = 22u;
    wfext.valid_bits_per_sample = 32u;
    wfext.channel_mask = default_channel_mask(s->channels);
    wfext.sub_format = k_subformat_ieee_float;
    hr = ((ac_initialize_fn)ac_vt[3])(
        client, 0, stream_flags, hns_dur, 0, &wfext.format, NULL);
  }
  if (hr < 0) {
    goto cap_init_fail;
  }
  hr = ((ac_set_event_fn)ac_vt[13])(client, s->buffer_ev);
  if (hr < 0) {
    goto cap_init_fail;
  }
  uint32_t dev_frames = 0;
  hr = ((ac_get_buffer_size_fn)ac_vt[4])(client, &dev_frames);
  if (hr < 0 || dev_frames == 0u) {
    if (hr >= 0) {
      hr = (int32_t)0x80004005u;
    }
    goto cap_init_fail;
  }
  hr = ((ac_get_service_fn)ac_vt[14])(
      client, &k_iid_iaudio_capture_client, &capture);
  if (hr < 0 || capture == NULL) {
    goto cap_init_fail;
  }

  pcm_atomic_store_u32(&s->device_buffer_frames, dev_frames);

  if (g_pcm_win.avrt_set != NULL) {
    DWORD task_idx = 0;
    avrt_handle = g_pcm_win.avrt_set(L"Pro Audio", &task_idx);
  }
  pcm_atomic_store_i32(&s->init_hr, 0);
  SetEvent(s->init_done_ev);

  HANDLE wait_handles[3] = {s->stop_ev, s->ctrl_ev, s->buffer_ev};
  for (;;) {
    DWORD w = WaitForMultipleObjects(3u, wait_handles, FALSE, 50u);
    if (w == WAIT_OBJECT_0) {
      break;
    }
    if (w == WAIT_OBJECT_0 + 1u) {
      int32_t cmd = pcm_atomic_xchg_i32(&s->pending_cmd, PCM_CMD_NONE);
      int32_t cur_state = pcm_atomic_load_i32(&s->state);
      int32_t cmd_hr = 0;
      if (cmd == PCM_CMD_START || cmd == PCM_CMD_RESUME) {
        if (cur_state != PCM_STATE_RUNNING) {
          cmd_hr = ((ac_start_stop_fn)ac_vt[10])(client);
          if (cmd_hr >= 0) {
            pcm_atomic_store_i32(&s->state, PCM_STATE_RUNNING);
          }
        }
      } else if (cmd == PCM_CMD_SUSPEND) {
        if (cur_state == PCM_STATE_RUNNING) {
          cmd_hr = ((ac_start_stop_fn)ac_vt[11])(client);
          if (cmd_hr >= 0) {
            pcm_atomic_store_i32(&s->state, PCM_STATE_SUSPENDED);
          }
        }
      }
      pcm_atomic_store_i32(&s->ctrl_hr, cmd_hr);
      SetEvent(s->ctrl_done_ev);
      continue;
    }
    int32_t running = (pcm_atomic_load_i32(&s->state) == PCM_STATE_RUNNING);
    if (running) {
      int32_t chr = wasapi_capture_drain(s, capture);
      if (chr == (int32_t)0x88890004u /* AUDCLNT_E_DEVICE_INVALIDATED */ ||
          chr == (int32_t)0x88890010u /* AUDCLNT_E_SERVICE_NOT_RUNNING */) {
        pcm_atomic_store_i32(&s->state, PCM_STATE_SUSPENDED);
      } else if (chr < 0) {
        Sleep(5u);
      }
    }
  }
  goto cap_cleanup;

cap_init_fail:
  pcm_atomic_store_i32(&s->init_hr, hr < 0 ? hr : (int32_t)0x80004005u);
  SetEvent(s->init_done_ev);

cap_cleanup:
  if (avrt_handle != NULL && g_pcm_win.avrt_revert != NULL) {
    g_pcm_win.avrt_revert(avrt_handle);
  }
  if (client != NULL) {
    void **ac_vt2 = *(void ***)client;
    ((ac_start_stop_fn)ac_vt2[11])(client);
  }
  com_safe_release(&capture);
  com_safe_release(&client);
  com_safe_release(&device);
  com_safe_release(&enumerator);
  if (should_co_uninit && g_pcm_win.co_uninit != NULL) {
    g_pcm_win.co_uninit();
  }
  pcm_inner_release(s);
  return 0u;
}

#endif

#ifdef _WIN32
static void pcm_join_and_cleanup_unlocked(pcm_stream_inner_t *s) {
  if (s->stop_ev != NULL) {
    SetEvent(s->stop_ev);
  }
  pcm_ctrl_lock(s);
  HANDLE th = s->thread;
  s->thread = NULL;
  pcm_ctrl_unlock(s);
  if (th != NULL) {
    WaitForSingleObject(th, INFINITE);
    CloseHandle(th);
  }
}

static void pcm_bg_dispose_cb(void *ctx) {
  pcm_stream_inner_t *s = (pcm_stream_inner_t *)ctx;
  if (s == NULL) return;
  pcm_join_and_cleanup_unlocked(s);
  pcm_inner_release(s);
}
#endif

static void pcm_stream_close_explicit(pcm_stream_inner_t *s) {
  if (s == NULL) {
    return;
  }
  pcm_inner_retain(s);
  if (pcm_atomic_xchg_i32(&s->closed, 1) != 0) {
    pcm_inner_release(s);
    return;
  }
  pcm_atomic_store_i32(&s->state, PCM_STATE_CLOSED);
  if (pcm_atomic_xchg_i32(&s->counted_live, 0) != 0) {
    pcm_dec_live();
  }
#ifdef _WIN32
  if (s->stop_ev != NULL) {
    SetEvent(s->stop_ev);
  }
  if (!s->is_mock) {
    int32_t tok = win32_gil_release();
    pcm_join_and_cleanup_unlocked(s);
    win32_gil_restore(tok);
  }
#endif
  pcm_inner_release(s);
}

static void pcm_stream_finalize(void *obj) {
  pcm_stream_handle_t *h = (pcm_stream_handle_t *)obj;
  if (h == NULL) return;
  pcm_stream_inner_t *s = h->inner;
  h->inner = NULL;
  if (s == NULL) return;
  if (pcm_atomic_xchg_i32(&s->counted_live, 0) != 0) {
    pcm_dec_live();
  }
  if (pcm_atomic_xchg_i32(&s->closed, 1) == 0) {
    pcm_atomic_store_i32(&s->state, PCM_STATE_CLOSED);
#ifdef _WIN32
    if (s->stop_ev != NULL) {
      SetEvent(s->stop_ev);
    }
    if (!s->is_mock) {
      /* Offload blocking thread join to background dispose worker (no GIL release). */
      win32_bg_dispose_submit(s, pcm_bg_dispose_cb);
      return;
    }
#endif
  }
  pcm_inner_release(s);
}

static pcm_stream_inner_t *pcm_alloc_inner(
    uint32_t sample_rate, uint32_t channels, uint32_t buffer_ms,
    uint32_t ring_frames, int32_t is_mock) {
  pcm_stream_inner_t *s =
      (pcm_stream_inner_t *)calloc(1, sizeof(pcm_stream_inner_t));
  if (s == NULL) {
    return NULL;
  }
  s->refs = 1;
  s->sample_rate = sample_rate;
  s->channels = channels;
  s->buffer_ms = buffer_ms;
  s->ring_frames = ring_frames;
  s->is_mock = is_mock;
  s->state = PCM_STATE_CREATED;
  s->clock_frequency = (uint64_t)sample_rate;
#ifdef _WIN32
  InitializeCriticalSection(&s->ctrl_mu);
#else
  pthread_mutex_init(&s->ctrl_mu, NULL);
#endif
  s->ring = (float *)calloc((size_t)ring_frames * channels, sizeof(float));
  if (s->ring == NULL) {
    pcm_inner_release(s);
    return NULL;
  }
  return s;
}

static void *pcm_wrap_inner(pcm_stream_inner_t *s) {
  pcm_stream_handle_t *h = (pcm_stream_handle_t *)moonbit_make_external_object(
      pcm_stream_finalize, sizeof(pcm_stream_handle_t));
  if (h == NULL) {
    pcm_inner_release(s);
    return NULL;
  }
  h->inner = s;
  s->counted_live = 1;
  pcm_inc_live();
  return h;
}

static void pcm_write_hr(moonbit_bytes_t out_hr_4b, int32_t hr) {
  if (out_hr_4b != NULL && Moonbit_array_length(out_hr_4b) >= 4) {
    memcpy(out_hr_4b, &hr, sizeof(hr));
  }
}

void *win32_pcm_open_mock(
    uint32_t sample_rate, uint32_t channels, uint32_t ring_frames) {
  if (sample_rate == 0u || channels == 0u || channels > 8u ||
      ring_frames == 0u || ring_frames > 1048576u) {
    return NULL;
  }
  pcm_stream_inner_t *s = pcm_alloc_inner(sample_rate, channels, 40u, ring_frames, 1);
  if (s == NULL) {
    return NULL;
  }
  s->device_buffer_frames = ring_frames;
  return pcm_wrap_inner(s);
}

void *win32_pcm_open(
    uint32_t sample_rate, uint32_t channels, uint32_t buffer_ms,
    uint32_t ring_frames, moonbit_bytes_t out_hr_4b) {
  int32_t hr = 0;
  if (sample_rate < 8000u || sample_rate > 384000u || channels == 0u ||
      channels > 8u) {
    hr = (int32_t)0x80070057u; /* E_INVALIDARG */
    pcm_write_hr(out_hr_4b, hr);
    return NULL;
  }
#ifdef _WIN32
  win32_bg_dispose_init();
  uint32_t eff_buf_ms = buffer_ms < 10u ? 10u : buffer_ms;
  uint32_t eff_ring = ring_frames;
  if (eff_ring == 0u) {
    uint64_t calc = ((uint64_t)sample_rate * ((uint64_t)eff_buf_ms * 4ULL)) / 1000ULL;
    if (calc < 2048ULL) {
      calc = 2048ULL;
    } else if (calc > 1048576ULL) {
      calc = 1048576ULL;
    }
    eff_ring = (uint32_t)calc;
  } else if (eff_ring > 1048576u) {
    eff_ring = 1048576u;
  }
  pcm_stream_inner_t *s = pcm_alloc_inner(
      sample_rate, channels, eff_buf_ms, eff_ring, 0);
  if (s == NULL) {
    hr = (int32_t)0x8007000Eu; /* E_OUTOFMEMORY */
    pcm_write_hr(out_hr_4b, hr);
    return NULL;
  }
  s->init_done_ev = CreateEventW(NULL, TRUE, FALSE, NULL);
  s->stop_ev = CreateEventW(NULL, TRUE, FALSE, NULL);
  s->ctrl_ev = CreateEventW(NULL, FALSE, FALSE, NULL);
  s->ctrl_done_ev = CreateEventW(NULL, TRUE, FALSE, NULL);
  s->buffer_ev = CreateEventW(NULL, FALSE, FALSE, NULL);
  if (s->init_done_ev == NULL || s->stop_ev == NULL || s->ctrl_ev == NULL ||
      s->ctrl_done_ev == NULL || s->buffer_ev == NULL) {
    hr = (int32_t)0x8007000Eu;
    pcm_inner_release(s);
    pcm_write_hr(out_hr_4b, hr);
    return NULL;
  }
  pcm_inner_retain(s); /* thread ref */
  s->thread = CreateThread(NULL, 0, pcm_render_thread_proc, s, 0, NULL);
  if (s->thread == NULL) {
    hr = (int32_t)0x8007000Eu;
    pcm_inner_release(s); /* undo thread ref */
    pcm_inner_release(s); /* owner ref */
    pcm_write_hr(out_hr_4b, hr);
    return NULL;
  }
  int32_t tok = win32_gil_release();
  WaitForSingleObject(s->init_done_ev, INFINITE);
  hr = pcm_atomic_load_i32(&s->init_hr);
  if (hr < 0) {
    pcm_atomic_store_i32(&s->closed, 1);
    pcm_join_and_cleanup_unlocked(s);
  }
  win32_gil_restore(tok);
  pcm_write_hr(out_hr_4b, hr);
  if (hr < 0) {
    pcm_inner_release(s);
    return NULL;
  }
  return pcm_wrap_inner(s);
#else
  (void)buffer_ms;
  (void)ring_frames;
  hr = (int32_t)0x80004001u; /* E_NOTIMPL */
  pcm_write_hr(out_hr_4b, hr);
  return NULL;
#endif
}

int32_t win32_pcm_push_f32(
    void *obj, const float *samples, int32_t frame_offset, int32_t frame_count) {
  pcm_stream_inner_t *s = pcm_handle_inner(obj);
  if (s == NULL || samples == NULL || frame_offset < 0 || frame_count < 0) {
    return -1;
  }
  size_t total_floats = (size_t)Moonbit_array_length(samples);
  size_t max_frames = s->channels > 0u ? (total_floats / (size_t)s->channels) : 0u;
  if ((size_t)frame_offset > max_frames ||
      (size_t)frame_count > max_frames - (size_t)frame_offset) {
    return -1;
  }
  if (frame_count == 0) {
    return 0;
  }
  if (pcm_atomic_load_i32(&s->closed)) {
    return -2;
  }
  uint32_t wrote = ring_write_spsc(
      s, samples + (size_t)frame_offset * s->channels, (uint32_t)frame_count);
  return (int32_t)wrote;
}

int32_t win32_pcm_push_f32_bytes(
    void *obj, moonbit_bytes_t buf, int32_t byte_len) {
  pcm_stream_inner_t *s = pcm_handle_inner(obj);
  if (s == NULL || buf == NULL || byte_len < 0) {
    return -1;
  }
  int32_t buf_len = (int32_t)Moonbit_array_length(buf);
  if (byte_len > buf_len) {
    byte_len = buf_len;
  }
  uint32_t frame_bytes = s->channels * (uint32_t)sizeof(float);
  if (frame_bytes == 0u) {
    return -1;
  }
  uint32_t frames = (uint32_t)byte_len / frame_bytes;
  if (frames == 0u) {
    return 0;
  }
  if (pcm_atomic_load_i32(&s->closed)) {
    return -2;
  }
  /* Copy via small stack chunk so unaligned MoonBit Bytes is always safe. */
  float chunk[256];
  uint32_t max_chunk_frames = 256u / s->channels;
  uint32_t total_wrote = 0u;
  const uint8_t *p = (const uint8_t *)buf;
  while (total_wrote < frames) {
    uint32_t want = frames - total_wrote;
    if (want > max_chunk_frames) {
      want = max_chunk_frames;
    }
    memcpy(chunk, p + (size_t)total_wrote * frame_bytes, (size_t)want * frame_bytes);
    uint32_t wrote = ring_write_spsc(s, chunk, want);
    total_wrote += wrote;
    if (wrote < want) {
      break;
    }
  }
  return (int32_t)total_wrote;
}

int32_t win32_pcm_start(void *obj) {
  pcm_stream_inner_t *s = pcm_handle_inner(obj);
  if (s == NULL) {
    return (int32_t)0x80004003u;
  }
  if (s->is_mock) {
    pcm_ctrl_lock(s);
    int32_t hr = 0;
    if (pcm_atomic_load_i32(&s->closed)) {
      hr = (int32_t)0x88890001u;
    } else {
      pcm_atomic_store_i32(&s->state, PCM_STATE_RUNNING);
    }
    pcm_ctrl_unlock(s);
    return hr;
  }
#ifdef _WIN32
  return pcm_send_ctrl_win(s, PCM_CMD_START);
#else
  return (int32_t)0x80004001u;
#endif
}

int32_t win32_pcm_suspend(void *obj) {
  pcm_stream_inner_t *s = pcm_handle_inner(obj);
  if (s == NULL) {
    return (int32_t)0x80004003u;
  }
  if (s->is_mock) {
    pcm_ctrl_lock(s);
    int32_t hr = 0;
    if (pcm_atomic_load_i32(&s->closed)) {
      hr = (int32_t)0x88890001u;
    } else {
      pcm_atomic_store_i32(&s->state, PCM_STATE_SUSPENDED);
    }
    pcm_ctrl_unlock(s);
    return hr;
  }
#ifdef _WIN32
  return pcm_send_ctrl_win(s, PCM_CMD_SUSPEND);
#else
  return (int32_t)0x80004001u;
#endif
}

int32_t win32_pcm_resume(void *obj) {
  pcm_stream_inner_t *s = pcm_handle_inner(obj);
  if (s == NULL) {
    return (int32_t)0x80004003u;
  }
  if (s->is_mock) {
    pcm_ctrl_lock(s);
    int32_t hr = 0;
    if (pcm_atomic_load_i32(&s->closed)) {
      hr = (int32_t)0x88890001u;
    } else {
      pcm_atomic_store_i32(&s->state, PCM_STATE_RUNNING);
    }
    pcm_ctrl_unlock(s);
    return hr;
  }
#ifdef _WIN32
  return pcm_send_ctrl_win(s, PCM_CMD_RESUME);
#else
  return (int32_t)0x80004001u;
#endif
}

void win32_pcm_close(void *obj) {
  pcm_stream_close_explicit(pcm_handle_inner(obj));
}

int32_t win32_pcm_state(void *obj) {
  pcm_stream_inner_t *s = pcm_handle_inner(obj);
  if (s == NULL) {
    return PCM_STATE_CLOSED;
  }
  return pcm_atomic_load_i32(&s->state);
}

void win32_pcm_clear_buffer(void *obj) {
  pcm_stream_inner_t *s = pcm_handle_inner(obj);
  if (s == NULL) {
    return;
  }
  uint64_t w = pcm_atomic_load_u64(&s->write_idx);
  pcm_atomic_store_u64(&s->flush_to, w);
  if (s->is_mock || s->is_capture ||
      pcm_atomic_load_i32(&s->state) != PCM_STATE_RUNNING) {
    pcm_atomic_store_u64(&s->read_idx, w);
  }
}

int32_t win32_pcm_query_clock(
    void *obj, moonbit_bytes_t out_64b) {
  pcm_stream_inner_t *s = pcm_handle_inner(obj);
  if (s == NULL || out_64b == NULL) {
    return (int32_t)0x80004003u;
  }
  if ((size_t)Moonbit_array_length(out_64b) < sizeof(pcm_clock_snapshot_t)) {
    return (int32_t)0x80070057u; /* E_INVALIDARG */
  }
  pcm_clock_snapshot_t snap;
  snap.frames_written = pcm_atomic_load_u64(&s->frames_written);
  snap.frames_played = pcm_atomic_load_u64(&s->frames_played);
  snap.clock_position = pcm_atomic_load_u64(&s->clock_position);
  snap.clock_frequency = pcm_atomic_load_u64(&s->clock_frequency);
  snap.qpc_position = pcm_atomic_load_u64(&s->qpc_position);
  snap.queued_frames = ring_queued_frames(s);
  snap.buffer_frames = pcm_atomic_load_u32(&s->device_buffer_frames);
  snap.sample_rate = s->sample_rate;
  snap.channels = s->channels;
  snap.underruns = pcm_atomic_load_u64(&s->underruns);
  memcpy(out_64b, &snap, sizeof(snap));
  return 0;
}

int32_t win32_pcm_drain_mock_bytes(
    void *obj, int32_t max_frames, moonbit_bytes_t out_buf) {
  pcm_stream_inner_t *s = pcm_handle_inner(obj);
  if (s == NULL || !s->is_mock || max_frames < 0) {
    return -1;
  }
  if (max_frames == 0 || out_buf == NULL) {
    return 0;
  }
  if (pcm_atomic_load_i32(&s->closed) ||
      pcm_atomic_load_i32(&s->state) != PCM_STATE_RUNNING) {
    return 0;
  }
  uint32_t frame_bytes = s->channels * (uint32_t)sizeof(float);
  if (frame_bytes == 0u) {
    return -1;
  }
  uint32_t cap_frames = (uint32_t)Moonbit_array_length(out_buf) / frame_bytes;
  uint32_t limit = (uint32_t)max_frames < cap_frames ? (uint32_t)max_frames : cap_frames;
  if (limit == 0u) {
    return 0;
  }
  float stack[256];
  uint32_t max_chunk = 256u / s->channels;
  uint32_t total = 0u;
  uint8_t *dst = (uint8_t *)out_buf;
  while (total < limit) {
    uint32_t want = limit - total;
    if (want > max_chunk) {
      want = max_chunk;
    }
    uint32_t got = ring_read_spsc(s, stack, want);
    if (got == 0u) {
      break;
    }
    memcpy(dst + (size_t)total * frame_bytes, stack, (size_t)got * frame_bytes);
    total += got;
  }
  pcm_atomic_add_u64(&s->frames_played, (uint64_t)total);
  pcm_atomic_add_u64(&s->clock_position, (uint64_t)total);
  if (total == 0u) {
    pcm_atomic_add_u64(&s->underruns, 1u);
  }
  return (int32_t)total;
}

int64_t win32_pcm_live_streams(void) {
  return pcm_load_live();
}

int32_t win32_pcm_is_null(void *obj) {
  return obj == NULL ? 1 : 0;
}

void *win32_pcm_assume_stream(void *obj) {
  return obj;
}

uint32_t win32_pcm_ring_frames(void *obj) {
  pcm_stream_inner_t *s = pcm_handle_inner(obj);
  if (s == NULL) {
    return 0u;
  }
  return s->ring_frames;
}

/* ============================================================================
 * PcmInputStream FFI (WASAPI eCapture + cross-platform mock)
 * ============================================================================ */

void *win32_pcm_input_open_mock(
    uint32_t sample_rate, uint32_t channels, uint32_t ring_frames) {
  if (sample_rate == 0u || channels == 0u || channels > 8u ||
      ring_frames == 0u || ring_frames > 1048576u) {
    return NULL;
  }
  pcm_stream_inner_t *s = pcm_alloc_inner(sample_rate, channels, 40u, ring_frames, 1);
  if (s == NULL) {
    return NULL;
  }
  s->is_capture = 1;
  s->device_buffer_frames = ring_frames;
  return pcm_wrap_inner(s);
}

void *win32_pcm_input_open(
    uint32_t sample_rate, uint32_t channels, uint32_t buffer_ms,
    uint32_t ring_frames, moonbit_bytes_t out_hr_4b) {
  int32_t hr = 0;
  if (sample_rate < 8000u || sample_rate > 384000u || channels == 0u ||
      channels > 8u) {
    hr = (int32_t)0x80070057u;
    pcm_write_hr(out_hr_4b, hr);
    return NULL;
  }
#ifdef _WIN32
  win32_bg_dispose_init();
  uint32_t eff_buf_ms = buffer_ms < 10u ? 10u : buffer_ms;
  uint32_t eff_ring = ring_frames;
  if (eff_ring == 0u) {
    uint64_t calc = ((uint64_t)sample_rate * ((uint64_t)eff_buf_ms * 4ULL)) / 1000ULL;
    if (calc < 2048ULL) {
      calc = 2048ULL;
    } else if (calc > 1048576ULL) {
      calc = 1048576ULL;
    }
    eff_ring = (uint32_t)calc;
  } else if (eff_ring > 1048576u) {
    eff_ring = 1048576u;
  }
  pcm_stream_inner_t *s =
      pcm_alloc_inner(sample_rate, channels, eff_buf_ms, eff_ring, 0);
  if (s == NULL) {
    hr = (int32_t)0x8007000Eu;
    pcm_write_hr(out_hr_4b, hr);
    return NULL;
  }
  s->is_capture = 1;
  s->init_done_ev = CreateEventW(NULL, TRUE, FALSE, NULL);
  s->stop_ev = CreateEventW(NULL, TRUE, FALSE, NULL);
  s->ctrl_ev = CreateEventW(NULL, FALSE, FALSE, NULL);
  s->ctrl_done_ev = CreateEventW(NULL, TRUE, FALSE, NULL);
  s->buffer_ev = CreateEventW(NULL, FALSE, FALSE, NULL);
  if (s->init_done_ev == NULL || s->stop_ev == NULL || s->ctrl_ev == NULL ||
      s->ctrl_done_ev == NULL || s->buffer_ev == NULL) {
    hr = (int32_t)0x8007000Eu;
    pcm_inner_release(s);
    pcm_write_hr(out_hr_4b, hr);
    return NULL;
  }
  pcm_inner_retain(s); /* thread ref */
  s->thread = CreateThread(NULL, 0, pcm_capture_thread_proc, s, 0, NULL);
  if (s->thread == NULL) {
    hr = (int32_t)0x8007000Eu;
    pcm_inner_release(s); /* undo thread ref */
    pcm_inner_release(s); /* owner ref */
    pcm_write_hr(out_hr_4b, hr);
    return NULL;
  }
  int32_t tok = win32_gil_release();
  WaitForSingleObject(s->init_done_ev, INFINITE);
  hr = pcm_atomic_load_i32(&s->init_hr);
  if (hr < 0) {
    pcm_atomic_store_i32(&s->closed, 1);
    pcm_join_and_cleanup_unlocked(s);
  }
  win32_gil_restore(tok);
  pcm_write_hr(out_hr_4b, hr);
  if (hr < 0) {
    pcm_inner_release(s);
    return NULL;
  }
  return pcm_wrap_inner(s);
#else
  (void)buffer_ms;
  (void)ring_frames;
  hr = (int32_t)0x80004001u;
  pcm_write_hr(out_hr_4b, hr);
  return NULL;
#endif
}

int32_t win32_pcm_input_inject_mock_f32(
    void *obj, const float *samples, int32_t frame_offset, int32_t frame_count) {
  pcm_stream_inner_t *s = pcm_handle_inner(obj);
  if (s == NULL || samples == NULL || frame_offset < 0 || frame_count < 0) {
    return -1;
  }
  size_t total_floats = (size_t)Moonbit_array_length(samples);
  size_t max_frames = s->channels > 0u ? (total_floats / (size_t)s->channels) : 0u;
  if ((size_t)frame_offset > max_frames ||
      (size_t)frame_count > max_frames - (size_t)frame_offset) {
    return -1;
  }
  if (frame_count == 0) {
    return 0;
  }
  if (pcm_atomic_load_i32(&s->closed)) {
    return -2;
  }
  uint32_t wrote = ring_write_capture_spsc(
      s, samples + (size_t)frame_offset * s->channels, (uint32_t)frame_count);
  return (int32_t)wrote;
}

int32_t win32_pcm_input_pull_f32(
    void *obj, float *out_samples, int32_t frame_offset, int32_t frame_count) {
  pcm_stream_inner_t *s = pcm_handle_inner(obj);
  if (s == NULL || out_samples == NULL || frame_offset < 0 || frame_count < 0) {
    return -1;
  }
  size_t total_floats = (size_t)Moonbit_array_length(out_samples);
  size_t max_frames = s->channels > 0u ? (total_floats / (size_t)s->channels) : 0u;
  if ((size_t)frame_offset > max_frames ||
      (size_t)frame_count > max_frames - (size_t)frame_offset) {
    return -1;
  }
  if (frame_count == 0) {
    return 0;
  }
  if (pcm_atomic_load_i32(&s->closed)) {
    return -2;
  }
  uint32_t got = ring_read_spsc(
      s, out_samples + (size_t)frame_offset * s->channels,
      (uint32_t)frame_count);
  pcm_atomic_add_u64(&s->frames_played, (uint64_t)got);
  return (int32_t)got;
}

uint32_t win32_pcm_input_available_frames(void *obj) {
  pcm_stream_inner_t *s = pcm_handle_inner(obj);
  if (s == NULL) {
    return 0u;
  }
  return ring_queued_frames(s);
}

/* ============================================================================
 * Audio Decoding: Built-in RIFF/WAVE + lazy Media Foundation (Windows)
 * ============================================================================ */

static uint16_t win32_rd_u16le(const uint8_t *p) {
  return (uint16_t)((uint16_t)p[0] | ((uint16_t)p[1] << 8));
}

static uint32_t win32_rd_u32le(const uint8_t *p) {
  return (uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) |
         ((uint32_t)p[3] << 24);
}

static int win32_try_decode_wav(
    const uint8_t *buf, size_t len, float **out_samples, int32_t *out_rate,
    int32_t *out_ch, int32_t *out_frames) {
  if (len < 12u || memcmp(buf, "RIFF", 4) != 0 ||
      memcmp(buf + 8, "WAVE", 4) != 0) {
    return 0;
  }
  int have_fmt = 0;
  uint16_t fmt_tag = 0;
  uint16_t channels = 0;
  uint32_t sample_rate = 0;
  uint16_t bits_per_sample = 0;
  const uint8_t *data_ptr = NULL;
  size_t data_len = 0;
  size_t pos = 12u;
  while (pos <= len && len - pos >= 8u) {
    const uint8_t *cid = buf + pos;
    uint32_t csz = win32_rd_u32le(buf + pos + 4u);
    pos += 8u;
    if ((size_t)csz > len - pos) {
      csz = (uint32_t)(len - pos);
    }
    if (memcmp(cid, "fmt ", 4) == 0 && csz >= 16u) {
      fmt_tag = win32_rd_u16le(buf + pos);
      channels = win32_rd_u16le(buf + pos + 2u);
      sample_rate = win32_rd_u32le(buf + pos + 4u);
      bits_per_sample = win32_rd_u16le(buf + pos + 14u);
      if (fmt_tag == 0xFFFEu && csz >= 40u) {
        fmt_tag = win32_rd_u16le(buf + pos + 24u);
      }
      have_fmt = 1;
    } else if (memcmp(cid, "data", 4) == 0) {
      data_ptr = buf + pos;
      data_len = csz;
    }
    size_t step = (size_t)csz + (size_t)(csz & 1u);
    if (step > len - pos) {
      break;
    }
    pos += step;
  }
  if (!have_fmt || data_ptr == NULL || channels < 1u || channels > 32u ||
      sample_rate < 1000u || sample_rate > 384000u) {
    return -1;
  }
  uint32_t bps = bits_per_sample / 8u;
  if (bps == 0u || (fmt_tag != 1u && fmt_tag != 3u) ||
      (fmt_tag == 1u && bits_per_sample != 8u && bits_per_sample != 16u &&
       bits_per_sample != 24u && bits_per_sample != 32u) ||
      (fmt_tag == 3u && bits_per_sample != 32u && bits_per_sample != 64u)) {
    return -1;
  }
  size_t frame_bytes = (size_t)channels * (size_t)bps;
  size_t frames = data_len / frame_bytes;
  if (frames == 0u || frames > (size_t)INT32_MAX / (size_t)channels) {
    return -1;
  }
  size_t total = frames * (size_t)channels;
  float *dst = moonbit_make_float_array_raw((int32_t)total);
  if (fmt_tag == 1u && bits_per_sample == 8u) {
    for (size_t i = 0; i < total; i++) {
      dst[i] = ((float)data_ptr[i] - 128.0f) / 128.0f;
    }
  } else if (fmt_tag == 1u && bits_per_sample == 16u) {
    for (size_t i = 0; i < total; i++) {
      int16_t v = (int16_t)win32_rd_u16le(data_ptr + i * 2u);
      dst[i] = (float)v / 32768.0f;
    }
  } else if (fmt_tag == 1u && bits_per_sample == 24u) {
    for (size_t i = 0; i < total; i++) {
      const uint8_t *p = data_ptr + i * 3u;
      int32_t v = (int32_t)((uint32_t)p[0] | ((uint32_t)p[1] << 8) |
                            ((uint32_t)p[2] << 16));
      if (v & 0x800000) {
        v |= ~0xFFFFFF;
      }
      dst[i] = (float)v / 8388608.0f;
    }
  } else if (fmt_tag == 1u && bits_per_sample == 32u) {
    for (size_t i = 0; i < total; i++) {
      int32_t v = (int32_t)win32_rd_u32le(data_ptr + i * 4u);
      dst[i] = (float)((double)v / 2147483648.0);
    }
  } else if (fmt_tag == 3u && bits_per_sample == 32u) {
    for (size_t i = 0; i < total; i++) {
      uint32_t u = win32_rd_u32le(data_ptr + i * 4u);
      float f = 0.0f;
      memcpy(&f, &u, sizeof(float));
      dst[i] = f;
    }
  } else {
    for (size_t i = 0; i < total; i++) {
      uint64_t lo = win32_rd_u32le(data_ptr + i * 8u);
      uint64_t hi = win32_rd_u32le(data_ptr + i * 8u + 4u);
      uint64_t u = lo | (hi << 32);
      double d = 0.0;
      memcpy(&d, &u, sizeof(double));
      dst[i] = (float)d;
    }
  }
  *out_samples = dst;
  *out_rate = (int32_t)sample_rate;
  *out_ch = (int32_t)channels;
  *out_frames = (int32_t)frames;
  return 1;
}

#ifdef _WIN32
typedef void *(WINAPI *sh_create_mem_stream_fn)(const BYTE *, UINT);
typedef HRESULT(WINAPI *mf_startup_fn)(ULONG, DWORD);
typedef HRESULT(WINAPI *mf_shutdown_fn)(void);
typedef HRESULT(WINAPI *mf_create_bytestream_on_stream_fn)(void *, void **);
typedef HRESULT(WINAPI *mf_create_media_type_fn)(void **);
typedef HRESULT(WINAPI *mf_create_source_reader_from_bytestream_fn)(
    void *, void *, void **);

typedef struct {
  int ready;
  sh_create_mem_stream_fn sh_create_mem_stream;
  mf_startup_fn mf_startup;
  mf_shutdown_fn mf_shutdown;
  mf_create_bytestream_on_stream_fn mf_create_bs;
  mf_create_media_type_fn mf_create_mt;
  mf_create_source_reader_from_bytestream_fn mf_create_reader;
} mf_apis_t;

static mf_apis_t g_mf_apis;
static INIT_ONCE g_mf_once = INIT_ONCE_STATIC_INIT;

static BOOL CALLBACK mf_init_cb(PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  HMODULE shlwapi = LoadLibraryExW(L"shlwapi.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  HMODULE mfplat = LoadLibraryExW(L"mfplat.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  HMODULE mfrw = LoadLibraryExW(L"mfreadwrite.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  pcm_sym(shlwapi, "SHCreateMemStream", &g_mf_apis.sh_create_mem_stream,
          sizeof(g_mf_apis.sh_create_mem_stream));
  pcm_sym(mfplat, "MFStartup", &g_mf_apis.mf_startup, sizeof(g_mf_apis.mf_startup));
  pcm_sym(mfplat, "MFShutdown", &g_mf_apis.mf_shutdown, sizeof(g_mf_apis.mf_shutdown));
  pcm_sym(mfplat, "MFCreateMFByteStreamOnStream", &g_mf_apis.mf_create_bs,
          sizeof(g_mf_apis.mf_create_bs));
  pcm_sym(mfplat, "MFCreateMediaType", &g_mf_apis.mf_create_mt,
          sizeof(g_mf_apis.mf_create_mt));
  pcm_sym(mfrw, "MFCreateSourceReaderFromByteStream", &g_mf_apis.mf_create_reader,
          sizeof(g_mf_apis.mf_create_reader));
  if (g_mf_apis.sh_create_mem_stream && g_mf_apis.mf_startup &&
      g_mf_apis.mf_shutdown && g_mf_apis.mf_create_bs &&
      g_mf_apis.mf_create_mt && g_mf_apis.mf_create_reader) {
    g_mf_apis.ready = 1;
  }
  return TRUE;
}

static const GUID k_mf_mt_major_type = {
    0x48eba18eu, 0xf8c9u, 0x4687u, {0xbfu, 0x11u, 0x0au, 0x74u, 0xc9u, 0xf9u, 0x6au, 0x8fu}};
static const GUID k_mf_mt_subtype = {
    0xf7e34c9au, 0x42e8u, 0x4714u, {0xb7u, 0x4bu, 0xcbu, 0x29u, 0xd7u, 0x2cu, 0x35u, 0xe5u}};
static const GUID k_mf_mediatype_audio = {
    0x73647561u, 0x0000u, 0x0010u, {0x80u, 0x00u, 0x00u, 0xAAu, 0x00u, 0x38u, 0x9Bu, 0x71u}};
static const GUID k_mf_audio_pcm = {
    0x00000001u, 0x0000u, 0x0010u, {0x80u, 0x00u, 0x00u, 0xAAu, 0x00u, 0x38u, 0x9Bu, 0x71u}};
static const GUID k_mf_audio_float = {
    0x00000003u, 0x0000u, 0x0010u, {0x80u, 0x00u, 0x00u, 0xAAu, 0x00u, 0x38u, 0x9Bu, 0x71u}};
static const GUID k_mf_mt_audio_num_channels = {
    0x37e48bf5u, 0x645eu, 0x4c5bu, {0x89u, 0xdeu, 0xadu, 0xa9u, 0xe2u, 0x9bu, 0x69u, 0x6au}};
static const GUID k_mf_mt_audio_samples_per_sec = {
    0x5faeeae7u, 0x0290u, 0x4c31u, {0x9eu, 0x8au, 0xc5u, 0x34u, 0xf6u, 0x8du, 0x9du, 0xbau}};
static const GUID k_mf_mt_audio_bits_per_sample = {
    0xf2deb57fu, 0x40fau, 0x4764u, {0xaau, 0x33u, 0xedu, 0x4fu, 0x2du, 0x1fu, 0xf6u, 0x69u}};

typedef int32_t(WIN32_COM_CALL *mfa_get_u32_fn)(void *, const GUID *, uint32_t *);
typedef int32_t(WIN32_COM_CALL *mfa_set_u32_fn)(void *, const GUID *, uint32_t);
typedef int32_t(WIN32_COM_CALL *mfa_set_guid_fn)(void *, const GUID *, const GUID *);
typedef int32_t(WIN32_COM_CALL *mfsr_set_sel_fn)(void *, uint32_t, int32_t);
typedef int32_t(WIN32_COM_CALL *mfsr_get_mt_fn)(void *, uint32_t, void **);
typedef int32_t(WIN32_COM_CALL *mfsr_set_mt_fn)(void *, uint32_t, uint32_t *, void *);
typedef int32_t(WIN32_COM_CALL *mfsr_read_sample_fn)(
    void *, uint32_t, uint32_t, uint32_t *, uint32_t *, int64_t *, void **);
typedef int32_t(WIN32_COM_CALL *mf_sample_contig_fn)(void *, void **);
typedef int32_t(WIN32_COM_CALL *mf_buf_lock_fn)(void *, uint8_t **, uint32_t *, uint32_t *);
typedef int32_t(WIN32_COM_CALL *mf_buf_unlock_fn)(void *);
#endif

float *win32_pcm_decode_audio_bytes(
    moonbit_bytes_t data, int32_t offset, int32_t len, int32_t *out_meta) {
  int meta_ok = (out_meta != NULL && Moonbit_array_length(out_meta) >= 4);
  if (meta_ok) {
    out_meta[0] = (int32_t)0x80070057u; /* E_INVALIDARG */
    out_meta[1] = 0;
    out_meta[2] = 0;
    out_meta[3] = 0;
  }
  if (data == NULL || offset < 0 || len <= 0) {
    return moonbit_make_float_array_raw(0);
  }
  size_t total_len = (size_t)Moonbit_array_length(data);
  if ((size_t)offset > total_len || (size_t)len > total_len - (size_t)offset) {
    return moonbit_make_float_array_raw(0);
  }
  const uint8_t *ptr = (const uint8_t *)data + (size_t)offset;

  float *wav_samples = NULL;
  int32_t rate = 0, ch = 0, frames = 0;
  int wav_rc = win32_try_decode_wav(
      ptr, (size_t)len, &wav_samples, &rate, &ch, &frames);
  if (wav_rc == 1) {
    if (meta_ok) {
      out_meta[0] = 0;
      out_meta[1] = rate;
      out_meta[2] = ch;
      out_meta[3] = frames;
    }
    return wav_samples;
  }
  if (wav_rc == -1) {
    return moonbit_make_float_array_raw(0);
  }

#ifdef _WIN32
  pcm_ensure_win_apis();
  InitOnceExecuteOnce(&g_mf_once, mf_init_cb, NULL, NULL);
  if (!g_mf_apis.ready || g_pcm_win.co_init_ex == NULL) {
    if (meta_ok) {
      out_meta[0] = (int32_t)0x80004001u; /* E_NOTIMPL */
    }
    return moonbit_make_float_array_raw(0);
  }

  void *istream = g_mf_apis.sh_create_mem_stream(ptr, (UINT)len);
  if (istream == NULL) {
    if (meta_ok) {
      out_meta[0] = (int32_t)0x8007000Eu;
    }
    return moonbit_make_float_array_raw(0);
  }

  float *pcm = NULL;
  size_t pcm_len = 0;
  size_t pcm_cap = 0;
  uint32_t dec_rate = 0;
  uint32_t dec_ch = 0;
  int32_t hr = 0;

  int32_t tok = win32_gil_release();
  HRESULT co_hr = g_pcm_win.co_init_ex(NULL, 0x0u);
  int should_co_uninit = (co_hr == S_OK || co_hr == S_FALSE);
  int mf_started = 0;
  void *bs = NULL;
  void *reader = NULL;
  void *req_mt = NULL;
  void *cur_mt = NULL;

  hr = (int32_t)g_mf_apis.mf_startup(0x00020070u /* MF_VERSION */, 0);
  if (hr < 0) {
    goto mf_done;
  }
  mf_started = 1;

  hr = (int32_t)g_mf_apis.mf_create_bs(istream, &bs);
  if (hr < 0 || bs == NULL) {
    goto mf_done;
  }
  hr = (int32_t)g_mf_apis.mf_create_reader(bs, NULL, &reader);
  if (hr < 0 || reader == NULL) {
    goto mf_done;
  }
  void **sr_vt = *(void ***)reader;
  (void)((mfsr_set_sel_fn)sr_vt[4])(reader, 0xFFFFFFFEu, 0);
  hr = ((mfsr_set_sel_fn)sr_vt[4])(reader, 0xFFFFFFFDu, 1);
  if (hr < 0) {
    goto mf_done;
  }
  hr = (int32_t)g_mf_apis.mf_create_mt(&req_mt);
  if (hr < 0 || req_mt == NULL) {
    goto mf_done;
  }
  void **mt_vt = *(void ***)req_mt;
  (void)((mfa_set_guid_fn)mt_vt[24])(req_mt, &k_mf_mt_major_type, &k_mf_mediatype_audio);
  (void)((mfa_set_guid_fn)mt_vt[24])(req_mt, &k_mf_mt_subtype, &k_mf_audio_float);
  int is_float = 1;
  hr = ((mfsr_set_mt_fn)sr_vt[7])(reader, 0xFFFFFFFDu, NULL, req_mt);
  if (hr < 0) {
    is_float = 0;
    (void)((mfa_set_guid_fn)mt_vt[24])(req_mt, &k_mf_mt_subtype, &k_mf_audio_pcm);
    (void)((mfa_set_u32_fn)mt_vt[21])(req_mt, &k_mf_mt_audio_bits_per_sample, 16u);
    hr = ((mfsr_set_mt_fn)sr_vt[7])(reader, 0xFFFFFFFDu, NULL, req_mt);
    if (hr < 0) {
      goto mf_done;
    }
  }
  hr = ((mfsr_get_mt_fn)sr_vt[6])(reader, 0xFFFFFFFDu, &cur_mt);
  if (hr < 0 || cur_mt == NULL) {
    goto mf_done;
  }
  void **cur_vt = *(void ***)cur_mt;
  (void)((mfa_get_u32_fn)cur_vt[7])(cur_mt, &k_mf_mt_audio_samples_per_sec, &dec_rate);
  (void)((mfa_get_u32_fn)cur_vt[7])(cur_mt, &k_mf_mt_audio_num_channels, &dec_ch);
  if (dec_rate == 0u || dec_ch == 0u) {
    hr = (int32_t)0x80004005u;
    goto mf_done;
  }

  for (;;) {
    uint32_t sidx = 0;
    uint32_t sflags = 0;
    int64_t ts = 0;
    void *sample = NULL;
    hr = ((mfsr_read_sample_fn)sr_vt[9])(
        reader, 0xFFFFFFFDu, 0, &sidx, &sflags, &ts, &sample);
    if (hr < 0) {
      com_safe_release(&sample);
      break;
    }
    if ((sflags & 1u /* MF_SOURCE_READERF_ERROR */) != 0u) {
      com_safe_release(&sample);
      hr = (int32_t)0x80004005u;
      break;
    }
    if ((sflags & 0x10u /* MF_SOURCE_READERF_CURRENTMEDIATYPECHANGED */) != 0u) {
      void *new_mt = NULL;
      if (((mfsr_get_mt_fn)sr_vt[6])(reader, 0xFFFFFFFDu, &new_mt) >= 0 &&
          new_mt != NULL) {
        void **nvt = *(void ***)new_mt;
        uint32_t nr = 0u, nc = 0u;
        (void)((mfa_get_u32_fn)nvt[7])(new_mt, &k_mf_mt_audio_samples_per_sec, &nr);
        (void)((mfa_get_u32_fn)nvt[7])(new_mt, &k_mf_mt_audio_num_channels, &nc);
        if (nr > 0u && nc > 0u) {
          dec_rate = nr;
          dec_ch = nc;
        }
        com_safe_release(&cur_mt);
        cur_mt = new_mt;
      }
    }
    if ((sflags & 2u /* MF_SOURCE_READERF_ENDOFSTREAM */) != 0u) {
      com_safe_release(&sample);
      break;
    }
    if (sample != NULL) {
      void **smp_vt = *(void ***)sample;
      void *mbuf = NULL;
      if (((mf_sample_contig_fn)smp_vt[41])(sample, &mbuf) >= 0 && mbuf != NULL) {
        void **buf_vt = *(void ***)mbuf;
        uint8_t *bptr = NULL;
        uint32_t bmax = 0;
        uint32_t bcur = 0;
        if (((mf_buf_lock_fn)buf_vt[3])(mbuf, &bptr, &bmax, &bcur) >= 0) {
          if (bptr != NULL && bcur > 0u) {
            size_t nfloats = is_float ? (size_t)(bcur / 4u) : (size_t)(bcur / 2u);
            if (nfloats > 0u) {
              if (pcm_len + nfloats > (size_t)INT32_MAX) {
                ((mf_buf_unlock_fn)buf_vt[4])(mbuf);
                com_safe_release(&mbuf);
                com_safe_release(&sample);
                hr = (int32_t)0x8007000Eu;
                break;
              }
              if (pcm_len + nfloats > pcm_cap) {
                size_t next_cap = pcm_cap == 0u ? 16384u : pcm_cap * 2u;
                while (next_cap < pcm_len + nfloats) {
                  next_cap *= 2u;
                }
                float *grown = (float *)realloc(pcm, next_cap * sizeof(float));
                if (grown == NULL) {
                  ((mf_buf_unlock_fn)buf_vt[4])(mbuf);
                  com_safe_release(&mbuf);
                  com_safe_release(&sample);
                  hr = (int32_t)0x8007000Eu;
                  break;
                }
                pcm = grown;
                pcm_cap = next_cap;
              }
              if (is_float) {
                memcpy(pcm + pcm_len, bptr, nfloats * sizeof(float));
              } else {
                for (size_t i = 0; i < nfloats; i++) {
                  int16_t v = (int16_t)win32_rd_u16le(bptr + i * 2u);
                  pcm[pcm_len + i] = (float)v / 32768.0f;
                }
              }
              pcm_len += nfloats;
            }
          }
          ((mf_buf_unlock_fn)buf_vt[4])(mbuf);
        }
        com_safe_release(&mbuf);
      }
      com_safe_release(&sample);
    }
  }

mf_done:
  com_safe_release(&cur_mt);
  com_safe_release(&req_mt);
  com_safe_release(&reader);
  com_safe_release(&bs);
  com_safe_release(&istream);
  if (mf_started) {
    g_mf_apis.mf_shutdown();
  }
  if (should_co_uninit && g_pcm_win.co_uninit != NULL) {
    g_pcm_win.co_uninit();
  }
  win32_gil_restore(tok);

  if (hr < 0 || pcm == NULL || pcm_len == 0u || pcm_len > (size_t)INT32_MAX) {
    free(pcm);
    if (meta_ok) {
      out_meta[0] = hr < 0 ? hr : (int32_t)0x80004005u;
    }
    return moonbit_make_float_array_raw(0);
  }
  float *out = moonbit_make_float_array_raw((int32_t)pcm_len);
  memcpy(out, pcm, pcm_len * sizeof(float));
  free(pcm);
  if (meta_ok) {
    out_meta[0] = 0;
    out_meta[1] = (int32_t)dec_rate;
    out_meta[2] = (int32_t)dec_ch;
    out_meta[3] = (int32_t)(pcm_len / (size_t)dec_ch);
  }
  return out;
#else
  if (meta_ok) {
    out_meta[0] = (int32_t)0x80004001u; /* E_NOTIMPL off Windows for non-WAV */
  }
  return moonbit_make_float_array_raw(0);
#endif
}
