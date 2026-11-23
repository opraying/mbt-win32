/*
 * Native float32 interleaved PCM output stream for WASAPI shared-mode render
 * (plus deterministic software/mock ring buffer mode for host/unit testing).
 *
 * - On Windows (_WIN32): spawns a dedicated render thread that resolves
 *   ole32.dll (CoInitializeEx / CoUninitialize / CoCreateInstance) and
 *   avrt.dll (AvSetMmThreadCharacteristicsW / AvRevertMmThreadCharacteristics)
 *   lazily via LoadLibraryExW(..., LOAD_LIBRARY_SEARCH_SYSTEM32), initializes
 *   WASAPI IAudioClient in shared event-driven mode with AUTOCONVERTPCM +
 *   SRC_DEFAULT_QUALITY, and pumps interleaved float32 samples from an
 *   internal lock-protected ring buffer.
 * - Zero new static .lib dependencies; strict C11 (/std:c11 MSVC, -std=c11 Clang).
 */
#include <moonbit.h>
#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>

extern int32_t win32_gil_release(void);
extern void win32_gil_restore(int32_t token);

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
  uint32_t sample_rate;
  uint32_t channels;
  uint32_t buffer_ms;
  uint32_t ring_frames;
  uint32_t device_buffer_frames;
  int32_t is_mock;
  int32_t state;
  int32_t closed;
  int32_t counted_live;

  float *ring;
  uint32_t read_pos;
  uint32_t write_pos;
  uint32_t queued_frames;

  uint64_t frames_written;
  uint64_t frames_played;
  uint64_t clock_position;
  uint64_t clock_frequency;
  uint64_t qpc_position;
  uint64_t underruns;

#ifdef _WIN32
  CRITICAL_SECTION mu;
  HANDLE thread;
  HANDLE init_done_ev;
  HANDLE stop_ev;
  HANDLE ctrl_ev;
  HANDLE ctrl_done_ev;
  HANDLE buffer_ev;
  int32_t init_hr;
  int32_t pending_cmd;
  int32_t ctrl_hr;
#else
  pthread_mutex_t mu;
#endif
} pcm_stream_t;

static void pcm_lock(pcm_stream_t *s) {
#ifdef _WIN32
  EnterCriticalSection(&s->mu);
#else
  pthread_mutex_lock(&s->mu);
#endif
}

static void pcm_unlock(pcm_stream_t *s) {
#ifdef _WIN32
  LeaveCriticalSection(&s->mu);
#else
  pthread_mutex_unlock(&s->mu);
#endif
}

static uint32_t ring_write_locked(
    pcm_stream_t *s, const float *src, uint32_t frames) {
  if (frames == 0u || s->ring == NULL) {
    return 0u;
  }
  uint32_t free_frames = s->ring_frames - s->queued_frames;
  uint32_t take = frames < free_frames ? frames : free_frames;
  if (take == 0u) {
    return 0u;
  }
  uint32_t ch = s->channels;
  uint32_t first = s->ring_frames - s->write_pos;
  if (take <= first) {
    memcpy(
        s->ring + (size_t)s->write_pos * ch, src,
        (size_t)take * ch * sizeof(float));
    s->write_pos = (s->write_pos + take) % s->ring_frames;
  } else {
    memcpy(
        s->ring + (size_t)s->write_pos * ch, src,
        (size_t)first * ch * sizeof(float));
    uint32_t rem = take - first;
    memcpy(
        s->ring, src + (size_t)first * ch, (size_t)rem * ch * sizeof(float));
    s->write_pos = rem;
  }
  s->queued_frames += take;
  s->frames_written += take;
  return take;
}

static uint32_t ring_read_locked(
    pcm_stream_t *s, float *dst, uint32_t max_frames) {
  if (max_frames == 0u || s->ring == NULL || s->queued_frames == 0u) {
    return 0u;
  }
  uint32_t take = max_frames < s->queued_frames ? max_frames : s->queued_frames;
  uint32_t ch = s->channels;
  uint32_t first = s->ring_frames - s->read_pos;
  if (take <= first) {
    memcpy(
        dst, s->ring + (size_t)s->read_pos * ch,
        (size_t)take * ch * sizeof(float));
    s->read_pos = (s->read_pos + take) % s->ring_frames;
  } else {
    memcpy(
        dst, s->ring + (size_t)s->read_pos * ch,
        (size_t)first * ch * sizeof(float));
    uint32_t rem = take - first;
    memcpy(
        dst + (size_t)first * ch, s->ring, (size_t)rem * ch * sizeof(float));
    s->read_pos = rem;
  }
  s->queued_frames -= take;
  return take;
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
    pcm_stream_t *s, void *client, void *render, void *clock_obj,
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
    uint32_t read_frames = 0;
    uint32_t flags = 0;
    pcm_lock(s);
    read_frames = ring_read_locked(s, (float *)(void *)dst, avail);
    if (read_frames == 0u) {
      flags = 2u; /* AUDCLNT_BUFFERFLAGS_SILENT */
      s->underruns += 1u;
    } else {
      if (read_frames < avail) {
        size_t rem_bytes = (size_t)(avail - read_frames) * s->channels * sizeof(float);
        memset(
            dst + (size_t)read_frames * s->channels * sizeof(float), 0,
            rem_bytes);
      }
      s->frames_played += read_frames;
    }
    pcm_unlock(s);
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
      pcm_lock(s);
      s->clock_position = pos;
      s->qpc_position = qpc;
      pcm_unlock(s);
    }
  }
  return 0;
}

static DWORD WINAPI pcm_render_thread_proc(LPVOID param) {
  pcm_stream_t *s = (pcm_stream_t *)param;
  pcm_ensure_win_apis();
  if (g_pcm_win.co_init_ex == NULL || g_pcm_win.co_create == NULL) {
    s->init_hr = (int32_t)0x80004005u; /* E_FAIL */
    SetEvent(s->init_done_ev);
    return 1u;
  }

  HRESULT co_hr = g_pcm_win.co_init_ex(NULL, 0x0u /* COINIT_MULTITHREADED */);
  int should_co_uninit = (co_hr == S_OK || co_hr == S_FALSE);
  if (FAILED(co_hr) && co_hr != (HRESULT)0x80010106L /* RPC_E_CHANGED_MODE */) {
    s->init_hr = (int32_t)co_hr;
    SetEvent(s->init_done_ev);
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

  pcm_lock(s);
  s->device_buffer_frames = dev_frames;
  s->clock_frequency = clk_freq;
  pcm_unlock(s);

  if (g_pcm_win.avrt_set != NULL) {
    DWORD task_idx = 0;
    avrt_handle = g_pcm_win.avrt_set(L"Pro Audio", &task_idx);
  }

  s->init_hr = 0;
  SetEvent(s->init_done_ev);

  HANDLE wait_handles[3] = {s->stop_ev, s->ctrl_ev, s->buffer_ev};
  for (;;) {
    DWORD w = WaitForMultipleObjects(3u, wait_handles, FALSE, 50u);
    if (w == WAIT_OBJECT_0) {
      break;
    }
    if (w == WAIT_OBJECT_0 + 1u) {
      pcm_lock(s);
      int32_t cmd = s->pending_cmd;
      s->pending_cmd = PCM_CMD_NONE;
      int32_t cur_state = s->state;
      pcm_unlock(s);

      int32_t cmd_hr = 0;
      if (cmd == PCM_CMD_START || cmd == PCM_CMD_RESUME) {
        if (cur_state != PCM_STATE_RUNNING) {
          /* Pre-fill buffer before Start so WASAPI begins cleanly without glitching. */
          cmd_hr = wasapi_pump_period(s, client, render, clock_obj, dev_frames);
          if (cmd_hr >= 0) {
            cmd_hr = ((ac_start_stop_fn)ac_vt[10])(client);
            if (cmd_hr >= 0) {
              pcm_lock(s);
              s->state = PCM_STATE_RUNNING;
              pcm_unlock(s);
            }
          }
        }
      } else if (cmd == PCM_CMD_SUSPEND) {
        if (cur_state == PCM_STATE_RUNNING) {
          cmd_hr = ((ac_start_stop_fn)ac_vt[11])(client);
          if (cmd_hr >= 0) {
            pcm_lock(s);
            s->state = PCM_STATE_SUSPENDED;
            pcm_unlock(s);
          }
        }
      }
      s->ctrl_hr = cmd_hr;
      SetEvent(s->ctrl_done_ev);
      continue;
    }

    pcm_lock(s);
    int32_t running = (s->state == PCM_STATE_RUNNING);
    pcm_unlock(s);
    if (running) {
      ignore_unused_hr:
      (void)wasapi_pump_period(s, client, render, clock_obj, dev_frames);
    }
  }
  goto cleanup;

init_fail:
  s->init_hr = hr < 0 ? hr : (int32_t)0x80004005u;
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
  return 0u;
}

static int32_t pcm_send_ctrl_win(pcm_stream_t *s, int32_t cmd) {
  pcm_lock(s);
  if (s->closed) {
    pcm_unlock(s);
    return (int32_t)0x88890001u; /* AUDCLNT_E_NOT_INITIALIZED */
  }
  s->pending_cmd = cmd;
  pcm_unlock(s);

  ResetEvent(s->ctrl_done_ev);
  SetEvent(s->ctrl_ev);
  int32_t tok = win32_gil_release();
  DWORD w = WaitForSingleObject(s->ctrl_done_ev, 5000u);
  win32_gil_restore(tok);
  if (w != WAIT_OBJECT_0) {
    return (int32_t)0x800705B4u; /* ERROR_TIMEOUT as HRESULT */
  }
  return s->ctrl_hr;
}

#endif

static void pcm_stream_close_internal(pcm_stream_t *s) {
  if (s == NULL) {
    return;
  }
  pcm_lock(s);
  if (s->closed) {
    pcm_unlock(s);
    return;
  }
  s->closed = 1;
  s->state = PCM_STATE_CLOSED;
  pcm_unlock(s);

#ifdef _WIN32
  if (s->thread != NULL) {
    if (s->stop_ev != NULL) {
      SetEvent(s->stop_ev);
    }
    int32_t tok = win32_gil_release();
    WaitForSingleObject(s->thread, INFINITE);
    win32_gil_restore(tok);
    CloseHandle(s->thread);
    s->thread = NULL;
  }
  if (s->init_done_ev != NULL) {
    CloseHandle(s->init_done_ev);
    s->init_done_ev = NULL;
  }
  if (s->stop_ev != NULL) {
    CloseHandle(s->stop_ev);
    s->stop_ev = NULL;
  }
  if (s->ctrl_ev != NULL) {
    CloseHandle(s->ctrl_ev);
    s->ctrl_ev = NULL;
  }
  if (s->ctrl_done_ev != NULL) {
    CloseHandle(s->ctrl_done_ev);
    s->ctrl_done_ev = NULL;
  }
  if (s->buffer_ev != NULL) {
    CloseHandle(s->buffer_ev);
    s->buffer_ev = NULL;
  }
#endif

  if (s->ring != NULL) {
    free(s->ring);
    s->ring = NULL;
  }
  if (s->counted_live) {
    s->counted_live = 0;
    pcm_dec_live();
  }
}

static void pcm_stream_finalize(void *obj) {
  pcm_stream_t *s = (pcm_stream_t *)obj;
  pcm_stream_close_internal(s);
#ifdef _WIN32
  DeleteCriticalSection(&s->mu);
#else
  pthread_mutex_destroy(&s->mu);
#endif
}

static pcm_stream_t *pcm_alloc_stream(
    uint32_t sample_rate, uint32_t channels, uint32_t buffer_ms,
    uint32_t ring_frames, int32_t is_mock) {
  pcm_stream_t *s = (pcm_stream_t *)moonbit_make_external_object(
      pcm_stream_finalize, sizeof(pcm_stream_t));
  if (s == NULL) {
    return NULL;
  }
  memset(s, 0, sizeof(*s));
  s->sample_rate = sample_rate;
  s->channels = channels;
  s->buffer_ms = buffer_ms;
  s->ring_frames = ring_frames;
  s->is_mock = is_mock;
  s->state = PCM_STATE_CREATED;
  s->clock_frequency = (uint64_t)sample_rate;
#ifdef _WIN32
  InitializeCriticalSection(&s->mu);
#else
  pthread_mutex_init(&s->mu, NULL);
#endif
  s->ring = (float *)calloc((size_t)ring_frames * channels, sizeof(float));
  if (s->ring == NULL) {
    s->closed = 1;
    s->state = PCM_STATE_CLOSED;
    return NULL;
  }
  s->counted_live = 1;
  pcm_inc_live();
  return s;
}

MOONBIT_FFI_EXPORT void *win32_pcm_open_mock(
    uint32_t sample_rate, uint32_t channels, uint32_t ring_frames) {
  if (sample_rate == 0u || channels == 0u || channels > 8u || ring_frames == 0u) {
    return NULL;
  }
  pcm_stream_t *s = pcm_alloc_stream(sample_rate, channels, 40u, ring_frames, 1);
  if (s != NULL) {
    s->device_buffer_frames = ring_frames;
  }
  return s;
}

MOONBIT_FFI_EXPORT void *win32_pcm_open(
    uint32_t sample_rate, uint32_t channels, uint32_t buffer_ms,
    uint32_t ring_frames, moonbit_bytes_t out_hr_4b) {
  int32_t hr = 0;
  if (sample_rate < 8000u || sample_rate > 384000u || channels == 0u ||
      channels > 8u) {
    hr = (int32_t)0x80070057u; /* E_INVALIDARG */
    if (out_hr_4b != NULL) {
      memcpy(out_hr_4b, &hr, sizeof(hr));
    }
    return NULL;
  }
#ifdef _WIN32
  uint32_t eff_buf_ms = buffer_ms < 10u ? 10u : buffer_ms;
  uint32_t eff_ring = ring_frames;
  if (eff_ring == 0u) {
    uint64_t calc = ((uint64_t)sample_rate * (uint64_t)(eff_buf_ms * 4u)) / 1000u;
    eff_ring = calc < 2048u ? 2048u : (uint32_t)calc;
  }
  pcm_stream_t *s = pcm_alloc_stream(
      sample_rate, channels, eff_buf_ms, eff_ring, 0);
  if (s == NULL) {
    hr = (int32_t)0x8007000Eu; /* E_OUTOFMEMORY */
    if (out_hr_4b != NULL) {
      memcpy(out_hr_4b, &hr, sizeof(hr));
    }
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
    pcm_stream_close_internal(s);
    if (out_hr_4b != NULL) {
      memcpy(out_hr_4b, &hr, sizeof(hr));
    }
    return NULL;
  }
  s->thread = CreateThread(NULL, 0, pcm_render_thread_proc, s, 0, NULL);
  if (s->thread == NULL) {
    hr = (int32_t)0x8007000Eu;
    pcm_stream_close_internal(s);
    if (out_hr_4b != NULL) {
      memcpy(out_hr_4b, &hr, sizeof(hr));
    }
    return NULL;
  }
  int32_t tok = win32_gil_release();
  WaitForSingleObject(s->init_done_ev, INFINITE);
  win32_gil_restore(tok);
  hr = s->init_hr;
  if (out_hr_4b != NULL) {
    memcpy(out_hr_4b, &hr, sizeof(hr));
  }
  if (hr < 0) {
    pcm_stream_close_internal(s);
    return NULL;
  }
  return s;
#else
  (void)buffer_ms;
  (void)ring_frames;
  hr = (int32_t)0x80004001u; /* E_NOTIMPL */
  if (out_hr_4b != NULL) {
    memcpy(out_hr_4b, &hr, sizeof(hr));
  }
  return NULL;
#endif
}

MOONBIT_FFI_EXPORT int32_t win32_pcm_push_f32(
    void *obj, const float *samples, int32_t frame_offset, int32_t frame_count) {
  pcm_stream_t *s = (pcm_stream_t *)obj;
  if (s == NULL || samples == NULL || frame_offset < 0 || frame_count < 0) {
    return -1;
  }
  if (frame_count == 0) {
    return 0;
  }
  pcm_lock(s);
  if (s->closed) {
    pcm_unlock(s);
    return -2;
  }
  uint32_t wrote = ring_write_locked(
      s, samples + (size_t)frame_offset * s->channels, (uint32_t)frame_count);
  pcm_unlock(s);
  return (int32_t)wrote;
}

MOONBIT_FFI_EXPORT int32_t win32_pcm_push_f32_bytes(
    void *obj, moonbit_bytes_t buf, int32_t byte_len) {
  pcm_stream_t *s = (pcm_stream_t *)obj;
  if (s == NULL || buf == NULL || byte_len < 0) {
    return -1;
  }
  uint32_t frame_bytes = s->channels * (uint32_t)sizeof(float);
  if (frame_bytes == 0u) {
    return -1;
  }
  uint32_t frames = (uint32_t)byte_len / frame_bytes;
  if (frames == 0u) {
    return 0;
  }
  pcm_lock(s);
  if (s->closed) {
    pcm_unlock(s);
    return -2;
  }
  /* Copy via small stack chunk so unaligned MoonBit Bytes is always safe. */
  float chunk[256];
  uint32_t max_chunk_frames = 256u / s->channels;
  uint32_t total_wrote = 0u;
  const uint8_t *p = (const uint8_t *)buf;
  while (total_wrote < frames) {
    uint32_t free_frames = s->ring_frames - s->queued_frames;
    if (free_frames == 0u) {
      break;
    }
    uint32_t want = frames - total_wrote;
    if (want > max_chunk_frames) {
      want = max_chunk_frames;
    }
    if (want > free_frames) {
      want = free_frames;
    }
    memcpy(chunk, p + (size_t)total_wrote * frame_bytes, (size_t)want * frame_bytes);
    total_wrote += ring_write_locked(s, chunk, want);
  }
  pcm_unlock(s);
  return (int32_t)total_wrote;
}

MOONBIT_FFI_EXPORT int32_t win32_pcm_start(void *obj) {
  pcm_stream_t *s = (pcm_stream_t *)obj;
  if (s == NULL) {
    return (int32_t)0x80004003u;
  }
  if (s->is_mock) {
    pcm_lock(s);
    if (s->closed) {
      pcm_unlock(s);
      return (int32_t)0x88890001u;
    }
    s->state = PCM_STATE_RUNNING;
    pcm_unlock(s);
    return 0;
  }
#ifdef _WIN32
  return pcm_send_ctrl_win(s, PCM_CMD_START);
#else
  return (int32_t)0x80004001u;
#endif
}

MOONBIT_FFI_EXPORT int32_t win32_pcm_suspend(void *obj) {
  pcm_stream_t *s = (pcm_stream_t *)obj;
  if (s == NULL) {
    return (int32_t)0x80004003u;
  }
  if (s->is_mock) {
    pcm_lock(s);
    if (s->closed) {
      pcm_unlock(s);
      return (int32_t)0x88890001u;
    }
    s->state = PCM_STATE_SUSPENDED;
    pcm_unlock(s);
    return 0;
  }
#ifdef _WIN32
  return pcm_send_ctrl_win(s, PCM_CMD_SUSPEND);
#else
  return (int32_t)0x80004001u;
#endif
}

MOONBIT_FFI_EXPORT int32_t win32_pcm_resume(void *obj) {
  pcm_stream_t *s = (pcm_stream_t *)obj;
  if (s == NULL) {
    return (int32_t)0x80004003u;
  }
  if (s->is_mock) {
    pcm_lock(s);
    if (s->closed) {
      pcm_unlock(s);
      return (int32_t)0x88890001u;
    }
    s->state = PCM_STATE_RUNNING;
    pcm_unlock(s);
    return 0;
  }
#ifdef _WIN32
  return pcm_send_ctrl_win(s, PCM_CMD_RESUME);
#else
  return (int32_t)0x80004001u;
#endif
}

MOONBIT_FFI_EXPORT void win32_pcm_close(void *obj) {
  pcm_stream_close_internal((pcm_stream_t *)obj);
}

MOONBIT_FFI_EXPORT int32_t win32_pcm_state(void *obj) {
  pcm_stream_t *s = (pcm_stream_t *)obj;
  if (s == NULL) {
    return PCM_STATE_CLOSED;
  }
  pcm_lock(s);
  int32_t st = s->state;
  pcm_unlock(s);
  return st;
}

MOONBIT_FFI_EXPORT void win32_pcm_clear_buffer(void *obj) {
  pcm_stream_t *s = (pcm_stream_t *)obj;
  if (s == NULL) {
    return;
  }
  pcm_lock(s);
  s->read_pos = 0u;
  s->write_pos = 0u;
  s->queued_frames = 0u;
  pcm_unlock(s);
}

MOONBIT_FFI_EXPORT int32_t win32_pcm_query_clock(
    void *obj, moonbit_bytes_t out_64b) {
  pcm_stream_t *s = (pcm_stream_t *)obj;
  if (s == NULL || out_64b == NULL) {
    return (int32_t)0x80004003u;
  }
  pcm_clock_snapshot_t snap;
  pcm_lock(s);
  snap.frames_written = s->frames_written;
  snap.frames_played = s->frames_played;
  snap.clock_position = s->clock_position;
  snap.clock_frequency = s->clock_frequency;
  snap.qpc_position = s->qpc_position;
  snap.queued_frames = s->queued_frames;
  snap.buffer_frames = s->device_buffer_frames;
  snap.sample_rate = s->sample_rate;
  snap.channels = s->channels;
  snap.underruns = s->underruns;
  pcm_unlock(s);
  memcpy(out_64b, &snap, sizeof(snap));
  return 0;
}

MOONBIT_FFI_EXPORT int32_t win32_pcm_drain_mock_bytes(
    void *obj, int32_t max_frames, moonbit_bytes_t out_buf) {
  pcm_stream_t *s = (pcm_stream_t *)obj;
  if (s == NULL || !s->is_mock || max_frames < 0) {
    return -1;
  }
  if (max_frames == 0 || out_buf == NULL) {
    return 0;
  }
  pcm_lock(s);
  if (s->closed || s->state != PCM_STATE_RUNNING) {
    pcm_unlock(s);
    return 0;
  }
  uint32_t frame_bytes = s->channels * (uint32_t)sizeof(float);
  float stack[256];
  uint32_t max_chunk = 256u / s->channels;
  uint32_t total = 0u;
  uint8_t *dst = (uint8_t *)out_buf;
  while (total < (uint32_t)max_frames && s->queued_frames > 0u) {
    uint32_t want = (uint32_t)max_frames - total;
    if (want > max_chunk) {
      want = max_chunk;
    }
    uint32_t got = ring_read_locked(s, stack, want);
    if (got == 0u) {
      break;
    }
    memcpy(dst + (size_t)total * frame_bytes, stack, (size_t)got * frame_bytes);
    total += got;
  }
  s->frames_played += total;
  s->clock_position += total;
  if (total == 0u) {
    s->underruns += 1u;
  }
  pcm_unlock(s);
  return (int32_t)total;
}

MOONBIT_FFI_EXPORT int64_t win32_pcm_live_streams(void) {
  return pcm_load_live();
}

MOONBIT_FFI_EXPORT int32_t win32_pcm_is_null(void *obj) {
  return obj == NULL ? 1 : 0;
}
