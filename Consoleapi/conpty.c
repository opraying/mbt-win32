/*
 * Windows ConPTY (CreatePseudoConsole / ResizePseudoConsole / ClosePseudoConsole)
 * native stub for opraying/win32/Consoleapi.
 *
 * - Passes COORD by value inside C so MoonBit sees flat scalar dimensions.
 * - Releases the MoonBit runtime GIL around blocking ReadFile / WriteFile and
 *   kernel ConPTY calls.
 * - Refcounted heap `inner` + in-flight I/O synchronization + CancelIoEx prevent
 *   UAF when close() or GC finalization races with read/write/resize.
 * - Perceus finalizer NEVER calls blocking ClosePseudoConsole or releases the
 *   GIL; teardown is offloaded to `win32_bg_dispose_submit()`.
 * - Strictly C11 (/std:c11 on MSVC, -std=c11 on Clang); non-Windows hosts
 *   compile clean no-op stubs returning ERROR_NOT_SUPPORTED.
 */
#include "../Win32Runtime/win32_target.generated.h"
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

static void win32_conpty_write_u32(moonbit_bytes_t dst4, uint32_t v) {
  if (dst4 != NULL && Moonbit_array_length(dst4) >= 4) {
    memcpy(dst4, &v, sizeof(v));
  }
}

static void win32_conpty_write_i32(moonbit_bytes_t dst4, int32_t v) {
  if (dst4 != NULL && Moonbit_array_length(dst4) >= 4) {
    memcpy(dst4, &v, sizeof(v));
  }
}

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>

typedef struct {
  volatile LONG refs;
  CRITICAL_SECTION mu;
  CONDITION_VARIABLE io_cv;
  HPCON hpc;
  HANDLE in_write;
  HANDLE out_read;
  int32_t closed;
  int32_t inflight_io;
} win32_conpty_inner_t;

typedef struct {
  win32_conpty_inner_t *inner;
} win32_conpty_handle_t;

static void conpty_inner_retain(win32_conpty_inner_t *st) {
  if (st != NULL) {
    InterlockedIncrement(&st->refs);
  }
}

static void conpty_inner_release(win32_conpty_inner_t *st) {
  if (st == NULL) return;
  if (InterlockedDecrement(&st->refs) == 0) {
    if (st->hpc != NULL) {
      ClosePseudoConsole(st->hpc);
      st->hpc = NULL;
    }
    if (st->in_write != INVALID_HANDLE_VALUE && st->in_write != NULL) {
      CloseHandle(st->in_write);
      st->in_write = INVALID_HANDLE_VALUE;
    }
    if (st->out_read != INVALID_HANDLE_VALUE && st->out_read != NULL) {
      CloseHandle(st->out_read);
      st->out_read = INVALID_HANDLE_VALUE;
    }
    DeleteCriticalSection(&st->mu);
    free(st);
  }
}

static win32_conpty_inner_t *conpty_alloc_inner(void) {
  win32_conpty_inner_t *st =
      (win32_conpty_inner_t *)calloc(1, sizeof(win32_conpty_inner_t));
  if (st == NULL) return NULL;
  st->refs = 1;
  st->hpc = NULL;
  st->in_write = INVALID_HANDLE_VALUE;
  st->out_read = INVALID_HANDLE_VALUE;
  st->closed = 1;
  st->inflight_io = 0;
  InitializeCriticalSection(&st->mu);
  InitializeConditionVariable(&st->io_cv);
  return st;
}

/* Waits for in-flight I/O and closes OS handles WITHOUT holding the MoonBit GIL. */
static void conpty_close_handles_unlocked(win32_conpty_inner_t *st) {
  if (st == NULL) return;
  EnterCriticalSection(&st->mu);
  st->closed = 1;
  HANDLE in_w_cancel = st->in_write;
  HANDLE out_r_cancel = st->out_read;
  LeaveCriticalSection(&st->mu);

  if (in_w_cancel != INVALID_HANDLE_VALUE && in_w_cancel != NULL) {
    CancelIoEx(in_w_cancel, NULL);
  }
  if (out_r_cancel != INVALID_HANDLE_VALUE && out_r_cancel != NULL) {
    CancelIoEx(out_r_cancel, NULL);
  }

  EnterCriticalSection(&st->mu);
  while (st->inflight_io > 0) {
    SleepConditionVariableCS(&st->io_cv, &st->mu, INFINITE);
  }
  HPCON hpc = st->hpc;
  HANDLE in_w = st->in_write;
  HANDLE out_r = st->out_read;
  st->hpc = NULL;
  st->in_write = INVALID_HANDLE_VALUE;
  st->out_read = INVALID_HANDLE_VALUE;
  LeaveCriticalSection(&st->mu);

  if (hpc != NULL) {
    ClosePseudoConsole(hpc);
  }
  if (in_w != INVALID_HANDLE_VALUE && in_w != NULL) {
    CloseHandle(in_w);
  }
  if (out_r != INVALID_HANDLE_VALUE && out_r != NULL) {
    CloseHandle(out_r);
  }
}

static void conpty_bg_dispose_cb(void *ctx) {
  win32_conpty_inner_t *st = (win32_conpty_inner_t *)ctx;
  if (st == NULL) return;
  conpty_close_handles_unlocked(st);
  conpty_inner_release(st);
}

static void win32_conpty_finalize(void *obj_p) {
  win32_conpty_handle_t *h = (win32_conpty_handle_t *)obj_p;
  if (h == NULL) return;
  win32_conpty_inner_t *st = h->inner;
  h->inner = NULL;
  if (st == NULL) return;

  EnterCriticalSection(&st->mu);
  st->closed = 1;
  int has_resources =
      (st->hpc != NULL) ||
      (st->in_write != INVALID_HANDLE_VALUE && st->in_write != NULL) ||
      (st->out_read != INVALID_HANDLE_VALUE && st->out_read != NULL) ||
      (st->inflight_io > 0);
  LeaveCriticalSection(&st->mu);

  if (has_resources) {
    /* Offload CancelIoEx + wait + ClosePseudoConsole to background dispose worker. */
    win32_bg_dispose_submit(st, conpty_bg_dispose_cb);
    return;
  }
  conpty_inner_release(st);
}

void *win32_conpty_create(int32_t cols, int32_t rows, moonbit_bytes_t out_hr_4b) {
  win32_bg_dispose_init();
  win32_conpty_handle_t *h = (win32_conpty_handle_t *)moonbit_make_external_object(
      win32_conpty_finalize, (uint32_t)sizeof(win32_conpty_handle_t));
  h->inner = NULL;

  if (cols <= 0 || rows <= 0 || cols > 32767 || rows > 32767) {
    win32_conpty_write_i32(out_hr_4b, (int32_t)HRESULT_FROM_WIN32(ERROR_INVALID_PARAMETER));
    return h;
  }

  win32_conpty_inner_t *st = conpty_alloc_inner();
  if (st == NULL) {
    win32_conpty_write_i32(out_hr_4b, (int32_t)E_OUTOFMEMORY);
    return h;
  }

  HANDLE pty_in_r = INVALID_HANDLE_VALUE;
  HANDLE pty_in_w = INVALID_HANDLE_VALUE;
  HANDLE pty_out_r = INVALID_HANDLE_VALUE;
  HANDLE pty_out_w = INVALID_HANDLE_VALUE;

  if (!CreatePipe(&pty_in_r, &pty_in_w, NULL, 0)) {
    DWORD err = GetLastError();
    conpty_inner_release(st);
    win32_conpty_write_i32(out_hr_4b, (int32_t)HRESULT_FROM_WIN32(err));
    return h;
  }
  if (!CreatePipe(&pty_out_r, &pty_out_w, NULL, 0)) {
    DWORD err = GetLastError();
    CloseHandle(pty_in_r);
    CloseHandle(pty_in_w);
    conpty_inner_release(st);
    win32_conpty_write_i32(out_hr_4b, (int32_t)HRESULT_FROM_WIN32(err));
    return h;
  }

  COORD sz;
  sz.X = (SHORT)cols;
  sz.Y = (SHORT)rows;
  HPCON hpc = NULL;

  int32_t tok = win32_gil_release();
  HRESULT hr = CreatePseudoConsole(sz, pty_in_r, pty_out_w, 0, &hpc);
  CloseHandle(pty_in_r);
  CloseHandle(pty_out_w);
  win32_gil_restore(tok);

  if (FAILED(hr) || hpc == NULL) {
    CloseHandle(pty_in_w);
    CloseHandle(pty_out_r);
    conpty_inner_release(st);
    win32_conpty_write_i32(out_hr_4b, (int32_t)(hr == S_OK ? E_FAIL : hr));
    return h;
  }

  st->hpc = hpc;
  st->in_write = pty_in_w;
  st->out_read = pty_out_r;
  st->closed = 0;
  h->inner = st;
  win32_conpty_write_i32(out_hr_4b, (int32_t)S_OK);
  return h;
}

int32_t win32_conpty_write(
    void *obj_p,
    moonbit_bytes_t data,
    int32_t off,
    int32_t len,
    moonbit_bytes_t out_err_4b) {
  win32_conpty_handle_t *hobj = (win32_conpty_handle_t *)obj_p;
  win32_conpty_inner_t *st = hobj != NULL ? hobj->inner : NULL;
  if (st == NULL) {
    win32_conpty_write_u32(out_err_4b, ERROR_INVALID_HANDLE);
    return -1;
  }
  if (data == NULL || len <= 0) {
    EnterCriticalSection(&st->mu);
    int32_t closed = st->closed || st->in_write == INVALID_HANDLE_VALUE;
    LeaveCriticalSection(&st->mu);
    if (closed) {
      win32_conpty_write_u32(out_err_4b, ERROR_INVALID_HANDLE);
      return -1;
    }
    win32_conpty_write_u32(out_err_4b, 0u);
    return 0;
  }
  int32_t total = (int32_t)Moonbit_array_length(data);
  if (off < 0 || off >= total) {
    win32_conpty_write_u32(out_err_4b, ERROR_INVALID_PARAMETER);
    return -1;
  }
  if (len > total - off) {
    len = total - off;
  }

  EnterCriticalSection(&st->mu);
  if (st->closed || st->in_write == INVALID_HANDLE_VALUE) {
    LeaveCriticalSection(&st->mu);
    win32_conpty_write_u32(out_err_4b, ERROR_INVALID_HANDLE);
    return -1;
  }
  HANDLE h = st->in_write;
  st->inflight_io += 1;
  conpty_inner_retain(st);
  LeaveCriticalSection(&st->mu);

  DWORD written = 0;
  moonbit_incref(data);
  int32_t tok = win32_gil_release();
  BOOL ok = WriteFile(h, (const uint8_t *)data + off, (DWORD)len, &written, NULL);
  DWORD err = ok ? 0u : GetLastError();
  win32_gil_restore(tok);
  moonbit_decref(data);

  EnterCriticalSection(&st->mu);
  st->inflight_io -= 1;
  if (st->inflight_io == 0) {
    WakeAllConditionVariable(&st->io_cv);
  }
  LeaveCriticalSection(&st->mu);
  conpty_inner_release(st);

  if (!ok) {
    win32_conpty_write_u32(out_err_4b, err);
    return -1;
  }
  win32_conpty_write_u32(out_err_4b, 0u);
  return (int32_t)written;
}

int32_t win32_conpty_read(
    void *obj_p,
    moonbit_bytes_t buf,
    int32_t cap,
    moonbit_bytes_t out_err_4b) {
  win32_conpty_handle_t *hobj = (win32_conpty_handle_t *)obj_p;
  win32_conpty_inner_t *st = hobj != NULL ? hobj->inner : NULL;
  if (st == NULL) {
    win32_conpty_write_u32(out_err_4b, ERROR_INVALID_HANDLE);
    return -1;
  }
  if (buf == NULL || cap <= 0) {
    EnterCriticalSection(&st->mu);
    int32_t closed = st->closed || st->out_read == INVALID_HANDLE_VALUE;
    LeaveCriticalSection(&st->mu);
    if (closed) {
      win32_conpty_write_u32(out_err_4b, ERROR_INVALID_HANDLE);
      return -1;
    }
    win32_conpty_write_u32(out_err_4b, 0u);
    return 0;
  }
  int32_t total = (int32_t)Moonbit_array_length(buf);
  if (cap > total) {
    cap = total;
  }
  if (cap <= 0) {
    win32_conpty_write_u32(out_err_4b, 0u);
    return 0;
  }

  EnterCriticalSection(&st->mu);
  if (st->closed || st->out_read == INVALID_HANDLE_VALUE) {
    LeaveCriticalSection(&st->mu);
    win32_conpty_write_u32(out_err_4b, ERROR_INVALID_HANDLE);
    return -1;
  }
  HANDLE h = st->out_read;
  st->inflight_io += 1;
  conpty_inner_retain(st);
  LeaveCriticalSection(&st->mu);

  DWORD nread = 0;
  moonbit_incref(buf);
  int32_t tok = win32_gil_release();
  BOOL ok = ReadFile(h, (uint8_t *)buf, (DWORD)cap, &nread, NULL);
  DWORD err = ok ? 0u : GetLastError();
  win32_gil_restore(tok);
  moonbit_decref(buf);

  EnterCriticalSection(&st->mu);
  st->inflight_io -= 1;
  if (st->inflight_io == 0) {
    WakeAllConditionVariable(&st->io_cv);
  }
  LeaveCriticalSection(&st->mu);
  conpty_inner_release(st);

  if (!ok) {
    if (err == ERROR_BROKEN_PIPE) {
      win32_conpty_write_u32(out_err_4b, 0u);
      return 0;
    }
    win32_conpty_write_u32(out_err_4b, err);
    return -1;
  }
  win32_conpty_write_u32(out_err_4b, 0u);
  return (int32_t)nread;
}

int32_t win32_conpty_resize(void *obj_p, int32_t cols, int32_t rows) {
  win32_conpty_handle_t *hobj = (win32_conpty_handle_t *)obj_p;
  win32_conpty_inner_t *st = hobj != NULL ? hobj->inner : NULL;
  if (st == NULL) {
    return (int32_t)HRESULT_FROM_WIN32(ERROR_INVALID_HANDLE);
  }
  if (cols <= 0 || rows <= 0 || cols > 32767 || rows > 32767) {
    return (int32_t)HRESULT_FROM_WIN32(ERROR_INVALID_PARAMETER);
  }
  EnterCriticalSection(&st->mu);
  if (st->closed || st->hpc == NULL) {
    LeaveCriticalSection(&st->mu);
    return (int32_t)HRESULT_FROM_WIN32(ERROR_INVALID_HANDLE);
  }
  HPCON hpc = st->hpc;
  st->inflight_io += 1;
  conpty_inner_retain(st);
  LeaveCriticalSection(&st->mu);

  COORD sz;
  sz.X = (SHORT)cols;
  sz.Y = (SHORT)rows;
  int32_t tok = win32_gil_release();
  HRESULT hr = ResizePseudoConsole(hpc, sz);
  win32_gil_restore(tok);

  EnterCriticalSection(&st->mu);
  st->inflight_io -= 1;
  if (st->inflight_io == 0) {
    WakeAllConditionVariable(&st->io_cv);
  }
  LeaveCriticalSection(&st->mu);
  conpty_inner_release(st);
  return (int32_t)hr;
}

int64_t win32_conpty_hpcon(void *obj_p) {
  win32_conpty_handle_t *hobj = (win32_conpty_handle_t *)obj_p;
  win32_conpty_inner_t *st = hobj != NULL ? hobj->inner : NULL;
  if (st == NULL) return 0;
  EnterCriticalSection(&st->mu);
  HPCON hpc = (!st->closed) ? st->hpc : NULL;
  LeaveCriticalSection(&st->mu);
  return (int64_t)(intptr_t)hpc;
}

void win32_conpty_close(void *obj_p) {
  win32_conpty_handle_t *hobj = (win32_conpty_handle_t *)obj_p;
  win32_conpty_inner_t *st = hobj != NULL ? hobj->inner : NULL;
  if (st == NULL) return;
  conpty_inner_retain(st);
  int32_t tok = win32_gil_release();
  conpty_close_handles_unlocked(st);
  win32_gil_restore(tok);
  conpty_inner_release(st);
}

#else

typedef struct {
  int32_t closed;
  int32_t _pad; /* Keep sizeof % 8 == 0 for moonbit_make_external_object trailing finalize ptr. */
} win32_conpty_t;
_Static_assert(sizeof(win32_conpty_t) % 8 == 0, "win32_conpty_t must be 8-byte aligned");

static void win32_conpty_finalize(void *obj_p) {
  (void)obj_p;
}

void *win32_conpty_create(int32_t cols, int32_t rows, moonbit_bytes_t out_hr_4b) {
  (void)cols;
  (void)rows;
  win32_conpty_t *st = (win32_conpty_t *)moonbit_make_external_object(
      win32_conpty_finalize, (uint32_t)sizeof(win32_conpty_t));
  st->closed = 1;
  win32_conpty_write_i32(out_hr_4b, (int32_t)0x80070032u); /* ERROR_NOT_SUPPORTED */
  return st;
}

int32_t win32_conpty_write(
    void *obj_p,
    moonbit_bytes_t data,
    int32_t off,
    int32_t len,
    moonbit_bytes_t out_err_4b) {
  (void)obj_p;
  if (data != NULL && len > 0) {
    int32_t total = (int32_t)Moonbit_array_length(data);
    if (off < 0 || off >= total) {
      win32_conpty_write_u32(out_err_4b, 87u); /* ERROR_INVALID_PARAMETER */
      return -1;
    }
  }
  win32_conpty_write_u32(out_err_4b, 50u); /* ERROR_NOT_SUPPORTED */
  return -1;
}

int32_t win32_conpty_read(
    void *obj_p,
    moonbit_bytes_t buf,
    int32_t cap,
    moonbit_bytes_t out_err_4b) {
  (void)obj_p;
  (void)buf;
  (void)cap;
  win32_conpty_write_u32(out_err_4b, 50u); /* ERROR_NOT_SUPPORTED */
  return -1;
}

int32_t win32_conpty_resize(void *obj_p, int32_t cols, int32_t rows) {
  (void)obj_p;
  (void)cols;
  (void)rows;
  return (int32_t)0x80070032u;
}

int64_t win32_conpty_hpcon(void *obj_p) {
  (void)obj_p;
  return 0;
}

void win32_conpty_close(void *obj_p) {
  win32_conpty_t *st = (win32_conpty_t *)obj_p;
  if (st != NULL) {
    st->closed = 1;
  }
}

#endif
