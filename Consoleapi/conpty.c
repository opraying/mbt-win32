/*
 * Windows ConPTY (CreatePseudoConsole / ResizePseudoConsole / ClosePseudoConsole)
 * native stub for opraying/win32/Consoleapi.
 *
 * - Passes COORD by value inside C so MoonBit sees flat scalar dimensions.
 * - Releases the MoonBit runtime GIL around blocking ReadFile / WriteFile and
 *   kernel ConPTY calls.
 * - Strictly C11 (/std:c11 on MSVC, -std=c11 on Clang); non-Windows hosts
 *   compile clean no-op stubs returning ERROR_NOT_SUPPORTED.
 */
#include "../Win32Runtime/win32_target.generated.h"
#include <moonbit.h>
#include <stdint.h>
#include <stddef.h>
#include <string.h>

extern int32_t win32_gil_release(void);
extern void win32_gil_restore(int32_t token);

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>

typedef struct {
  HPCON hpc;
  HANDLE in_write;
  HANDLE out_read;
  int32_t closed;
} win32_conpty_t;

static void win32_conpty_write_u32(uint8_t *dst4, uint32_t v) {
  if (dst4 != NULL) {
    memcpy(dst4, &v, sizeof(v));
  }
}

static void win32_conpty_write_i32(uint8_t *dst4, int32_t v) {
  if (dst4 != NULL) {
    memcpy(dst4, &v, sizeof(v));
  }
}

static void win32_conpty_close_handles(win32_conpty_t *st, int release_gil) {
  if (st == NULL || st->closed) {
    return;
  }
  st->closed = 1;
  HPCON hpc = st->hpc;
  HANDLE in_w = st->in_write;
  HANDLE out_r = st->out_read;
  st->hpc = NULL;
  st->in_write = INVALID_HANDLE_VALUE;
  st->out_read = INVALID_HANDLE_VALUE;
  int32_t tok = release_gil ? win32_gil_release() : 0;
  if (hpc != NULL) {
    ClosePseudoConsole(hpc);
  }
  if (in_w != INVALID_HANDLE_VALUE && in_w != NULL) {
    CloseHandle(in_w);
  }
  if (out_r != INVALID_HANDLE_VALUE && out_r != NULL) {
    CloseHandle(out_r);
  }
  if (release_gil) {
    win32_gil_restore(tok);
  }
}

static void win32_conpty_finalize(void *obj_p) {
  win32_conpty_close_handles((win32_conpty_t *)obj_p, 0);
}

MOONBIT_FFI_EXPORT
void *win32_conpty_create(int32_t cols, int32_t rows, moonbit_bytes_t out_hr_4b) {
  win32_conpty_t *st = (win32_conpty_t *)moonbit_make_external_object(
      win32_conpty_finalize, (uint32_t)sizeof(win32_conpty_t));
  st->hpc = NULL;
  st->in_write = INVALID_HANDLE_VALUE;
  st->out_read = INVALID_HANDLE_VALUE;
  st->closed = 1;

  if (cols <= 0 || rows <= 0 || cols > 32767 || rows > 32767) {
    win32_conpty_write_i32((uint8_t *)out_hr_4b, (int32_t)HRESULT_FROM_WIN32(ERROR_INVALID_PARAMETER));
    return st;
  }

  HANDLE pty_in_r = INVALID_HANDLE_VALUE;
  HANDLE pty_in_w = INVALID_HANDLE_VALUE;
  HANDLE pty_out_r = INVALID_HANDLE_VALUE;
  HANDLE pty_out_w = INVALID_HANDLE_VALUE;

  if (!CreatePipe(&pty_in_r, &pty_in_w, NULL, 0)) {
    DWORD err = GetLastError();
    win32_conpty_write_i32((uint8_t *)out_hr_4b, (int32_t)HRESULT_FROM_WIN32(err));
    return st;
  }
  if (!CreatePipe(&pty_out_r, &pty_out_w, NULL, 0)) {
    DWORD err = GetLastError();
    CloseHandle(pty_in_r);
    CloseHandle(pty_in_w);
    win32_conpty_write_i32((uint8_t *)out_hr_4b, (int32_t)HRESULT_FROM_WIN32(err));
    return st;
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
    win32_conpty_write_i32((uint8_t *)out_hr_4b, (int32_t)(hr == S_OK ? E_FAIL : hr));
    return st;
  }

  st->hpc = hpc;
  st->in_write = pty_in_w;
  st->out_read = pty_out_r;
  st->closed = 0;
  win32_conpty_write_i32((uint8_t *)out_hr_4b, (int32_t)S_OK);
  return st;
}

MOONBIT_FFI_EXPORT
int32_t win32_conpty_write(
    void *obj_p,
    moonbit_bytes_t data,
    int32_t off,
    int32_t len,
    moonbit_bytes_t out_err_4b) {
  win32_conpty_t *st = (win32_conpty_t *)obj_p;
  if (st == NULL || st->closed || st->in_write == INVALID_HANDLE_VALUE) {
    win32_conpty_write_u32((uint8_t *)out_err_4b, ERROR_INVALID_HANDLE);
    return -1;
  }
  if (data == NULL || len <= 0) {
    win32_conpty_write_u32((uint8_t *)out_err_4b, 0u);
    return 0;
  }
  int32_t total = (int32_t)Moonbit_array_length(data);
  if (off < 0 || off >= total) {
    win32_conpty_write_u32((uint8_t *)out_err_4b, ERROR_INVALID_PARAMETER);
    return -1;
  }
  if (len > total - off) {
    len = total - off;
  }
  HANDLE h = st->in_write;
  DWORD written = 0;
  moonbit_incref(data);
  int32_t tok = win32_gil_release();
  BOOL ok = WriteFile(h, (const uint8_t *)data + off, (DWORD)len, &written, NULL);
  DWORD err = ok ? 0u : GetLastError();
  win32_gil_restore(tok);
  moonbit_decref(data);
  if (!ok) {
    win32_conpty_write_u32((uint8_t *)out_err_4b, err);
    return -1;
  }
  win32_conpty_write_u32((uint8_t *)out_err_4b, 0u);
  return (int32_t)written;
}

MOONBIT_FFI_EXPORT
int32_t win32_conpty_read(
    void *obj_p,
    moonbit_bytes_t buf,
    int32_t cap,
    moonbit_bytes_t out_err_4b) {
  win32_conpty_t *st = (win32_conpty_t *)obj_p;
  if (st == NULL || st->closed || st->out_read == INVALID_HANDLE_VALUE) {
    win32_conpty_write_u32((uint8_t *)out_err_4b, ERROR_INVALID_HANDLE);
    return -1;
  }
  if (buf == NULL || cap <= 0) {
    win32_conpty_write_u32((uint8_t *)out_err_4b, 0u);
    return 0;
  }
  int32_t total = (int32_t)Moonbit_array_length(buf);
  if (cap > total) {
    cap = total;
  }
  if (cap <= 0) {
    win32_conpty_write_u32((uint8_t *)out_err_4b, 0u);
    return 0;
  }
  HANDLE h = st->out_read;
  DWORD nread = 0;
  moonbit_incref(buf);
  int32_t tok = win32_gil_release();
  BOOL ok = ReadFile(h, (uint8_t *)buf, (DWORD)cap, &nread, NULL);
  DWORD err = ok ? 0u : GetLastError();
  win32_gil_restore(tok);
  moonbit_decref(buf);
  if (!ok) {
    if (err == ERROR_BROKEN_PIPE) {
      win32_conpty_write_u32((uint8_t *)out_err_4b, 0u);
      return 0;
    }
    win32_conpty_write_u32((uint8_t *)out_err_4b, err);
    return -1;
  }
  win32_conpty_write_u32((uint8_t *)out_err_4b, 0u);
  return (int32_t)nread;
}

MOONBIT_FFI_EXPORT
int32_t win32_conpty_resize(void *obj_p, int32_t cols, int32_t rows) {
  win32_conpty_t *st = (win32_conpty_t *)obj_p;
  if (st == NULL || st->closed || st->hpc == NULL) {
    return (int32_t)HRESULT_FROM_WIN32(ERROR_INVALID_HANDLE);
  }
  if (cols <= 0 || rows <= 0 || cols > 32767 || rows > 32767) {
    return (int32_t)HRESULT_FROM_WIN32(ERROR_INVALID_PARAMETER);
  }
  COORD sz;
  sz.X = (SHORT)cols;
  sz.Y = (SHORT)rows;
  int32_t tok = win32_gil_release();
  HRESULT hr = ResizePseudoConsole(st->hpc, sz);
  win32_gil_restore(tok);
  return (int32_t)hr;
}

MOONBIT_FFI_EXPORT
int64_t win32_conpty_hpcon(void *obj_p) {
  win32_conpty_t *st = (win32_conpty_t *)obj_p;
  if (st == NULL || st->closed || st->hpc == NULL) {
    return 0;
  }
  return (int64_t)(intptr_t)st->hpc;
}

MOONBIT_FFI_EXPORT
void win32_conpty_close(void *obj_p) {
  win32_conpty_close_handles((win32_conpty_t *)obj_p, 1);
}

#else

typedef struct {
  int32_t closed;
} win32_conpty_t;

static void win32_conpty_finalize(void *obj_p) {
  (void)obj_p;
}

MOONBIT_FFI_EXPORT
void *win32_conpty_create(int32_t cols, int32_t rows, moonbit_bytes_t out_hr_4b) {
  (void)cols;
  (void)rows;
  win32_conpty_t *st = (win32_conpty_t *)moonbit_make_external_object(
      win32_conpty_finalize, (uint32_t)sizeof(win32_conpty_t));
  st->closed = 1;
  if (out_hr_4b != NULL) {
    uint32_t hr = 0x80070032u; /* HRESULT_FROM_WIN32(ERROR_NOT_SUPPORTED) */
    memcpy((uint8_t *)out_hr_4b, &hr, sizeof(hr));
  }
  return st;
}

MOONBIT_FFI_EXPORT
int32_t win32_conpty_write(
    void *obj_p,
    moonbit_bytes_t data,
    int32_t off,
    int32_t len,
    moonbit_bytes_t out_err_4b) {
  (void)obj_p;
  (void)data;
  (void)off;
  (void)len;
  if (out_err_4b != NULL) {
    uint32_t err = 50u; /* ERROR_NOT_SUPPORTED */
    memcpy((uint8_t *)out_err_4b, &err, sizeof(err));
  }
  return -1;
}

MOONBIT_FFI_EXPORT
int32_t win32_conpty_read(
    void *obj_p,
    moonbit_bytes_t buf,
    int32_t cap,
    moonbit_bytes_t out_err_4b) {
  (void)obj_p;
  (void)buf;
  (void)cap;
  if (out_err_4b != NULL) {
    uint32_t err = 50u; /* ERROR_NOT_SUPPORTED */
    memcpy((uint8_t *)out_err_4b, &err, sizeof(err));
  }
  return -1;
}

MOONBIT_FFI_EXPORT
int32_t win32_conpty_resize(void *obj_p, int32_t cols, int32_t rows) {
  (void)obj_p;
  (void)cols;
  (void)rows;
  return (int32_t)0x80070032u;
}

MOONBIT_FFI_EXPORT
int64_t win32_conpty_hpcon(void *obj_p) {
  (void)obj_p;
  return 0;
}

MOONBIT_FFI_EXPORT
void win32_conpty_close(void *obj_p) {
  win32_conpty_t *st = (win32_conpty_t *)obj_p;
  if (st != NULL) {
    st->closed = 1;
  }
}

#endif
