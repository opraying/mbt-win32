/*
 * Multi-monitor enumeration, MONITORINFOEXW, and lazy shcore.dll
 * GetDpiForMonitor helpers for Winuser.
 *
 * Written in strict C11 (/std:c11 on MSVC, -std=c11 on Clang), zero extra .lib links.
 */
#include <moonbit.h>
#include <stdint.h>
#include <stddef.h>
#include <string.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>

typedef HRESULT(WINAPI *win32_get_dpi_for_monitor_fn)(
    HMONITOR hmonitor, int dpi_type, UINT *dpi_x, UINT *dpi_y);

static win32_get_dpi_for_monitor_fn win32_resolve_get_dpi_for_monitor(void) {
  static win32_get_dpi_for_monitor_fn fn = NULL;
  static int32_t tried = 0;
  if (!tried) {
    HMODULE mod = GetModuleHandleW(L"shcore.dll");
    if (mod == NULL) {
      mod = LoadLibraryExW(
          L"shcore.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
    }
    if (mod != NULL) {
      fn = (win32_get_dpi_for_monitor_fn)(void *)GetProcAddress(
          mod, "GetDpiForMonitor");
    }
    tried = 1;
  }
  return fn;
}

typedef struct {
  uint8_t *out;
  int32_t max_count;
  int32_t total;
} enum_mon_ctx_t;

static BOOL CALLBACK win32_enum_monitors_cb(
    HMONITOR hmon, HDC hdc, LPRECT lprect, LPARAM lparam) {
  (void)hdc;
  (void)lprect;
  enum_mon_ctx_t *ctx = (enum_mon_ctx_t *)(uintptr_t)lparam;
  if (ctx->out != NULL && ctx->total < ctx->max_count) {
    uint64_t val = (uint64_t)(uintptr_t)hmon;
    memcpy(ctx->out + (size_t)ctx->total * 8u, &val, sizeof(val));
  }
  ctx->total += 1;
  return TRUE;
}

MOONBIT_FFI_EXPORT int32_t win32_winuser_enum_display_monitors(
    moonbit_bytes_t out_handles, int32_t max_count) {
  enum_mon_ctx_t ctx;
  ctx.out = (max_count > 0 && out_handles != NULL) ? (uint8_t *)out_handles : NULL;
  ctx.max_count = max_count;
  ctx.total = 0;
  if (!EnumDisplayMonitors(
          NULL, NULL, win32_enum_monitors_cb, (LPARAM)(uintptr_t)&ctx)) {
    return -1;
  }
  return ctx.total;
}

MOONBIT_FFI_EXPORT int32_t win32_winuser_get_monitor_info_ex(
    uint64_t hmonitor, moonbit_bytes_t out_meta_36b,
    moonbit_bytes_t out_name_64b) {
  if (hmonitor == 0 || out_meta_36b == NULL || out_name_64b == NULL) {
    return 0;
  }
  MONITORINFOEXW mi;
  memset(&mi, 0, sizeof(mi));
  mi.cbSize = (DWORD)sizeof(mi);
  if (!GetMonitorInfoW((HMONITOR)(uintptr_t)hmonitor, (LPMONITORINFO)&mi)) {
    return 0;
  }
  int32_t meta[9];
  meta[0] = (int32_t)mi.rcMonitor.left;
  meta[1] = (int32_t)mi.rcMonitor.top;
  meta[2] = (int32_t)mi.rcMonitor.right;
  meta[3] = (int32_t)mi.rcMonitor.bottom;
  meta[4] = (int32_t)mi.rcWork.left;
  meta[5] = (int32_t)mi.rcWork.top;
  meta[6] = (int32_t)mi.rcWork.right;
  meta[7] = (int32_t)mi.rcWork.bottom;
  meta[8] = (int32_t)mi.dwFlags;
  memcpy(out_meta_36b, meta, sizeof(meta));
  memcpy(out_name_64b, mi.szDevice, 64u);
  return 1;
}

MOONBIT_FFI_EXPORT int32_t win32_winuser_get_dpi_for_monitor(
    uint64_t hmonitor, int32_t dpi_type, moonbit_bytes_t out_dpi_8b) {
  uint32_t fallback[2] = {96u, 96u};
  if (out_dpi_8b != NULL) {
    memcpy(out_dpi_8b, fallback, sizeof(fallback));
  }
  if (hmonitor == 0 || out_dpi_8b == NULL) {
    return 0;
  }
  win32_get_dpi_for_monitor_fn fn = win32_resolve_get_dpi_for_monitor();
  if (fn == NULL) {
    return 0;
  }
  UINT dx = 96u;
  UINT dy = 96u;
  HRESULT hr = fn((HMONITOR)(uintptr_t)hmonitor, (int)dpi_type, &dx, &dy);
  if (FAILED(hr)) {
    return 0;
  }
  uint32_t dpis[2] = {(uint32_t)dx, (uint32_t)dy};
  memcpy(out_dpi_8b, dpis, sizeof(dpis));
  return 1;
}

MOONBIT_FFI_EXPORT uint64_t win32_winuser_monitor_from_point(
    int32_t x, int32_t y, uint32_t flags) {
  POINT pt;
  pt.x = (LONG)x;
  pt.y = (LONG)y;
  return (uint64_t)(uintptr_t)MonitorFromPoint(pt, (DWORD)flags);
}

MOONBIT_FFI_EXPORT uint64_t win32_winuser_monitor_from_rect(
    int32_t left, int32_t top, int32_t right, int32_t bottom, uint32_t flags) {
  RECT rc;
  rc.left = (LONG)left;
  rc.top = (LONG)top;
  rc.right = (LONG)right;
  rc.bottom = (LONG)bottom;
  return (uint64_t)(uintptr_t)MonitorFromRect(&rc, (DWORD)flags);
}

#else

MOONBIT_FFI_EXPORT int32_t win32_winuser_enum_display_monitors(
    moonbit_bytes_t out_handles, int32_t max_count) {
  (void)out_handles;
  (void)max_count;
  return 0;
}

MOONBIT_FFI_EXPORT int32_t win32_winuser_get_monitor_info_ex(
    uint64_t hmonitor, moonbit_bytes_t out_meta_36b,
    moonbit_bytes_t out_name_64b) {
  (void)hmonitor;
  (void)out_meta_36b;
  (void)out_name_64b;
  return 0;
}

MOONBIT_FFI_EXPORT int32_t win32_winuser_get_dpi_for_monitor(
    uint64_t hmonitor, int32_t dpi_type, moonbit_bytes_t out_dpi_8b) {
  (void)hmonitor;
  (void)dpi_type;
  if (out_dpi_8b != NULL) {
    uint32_t dpis[2] = {96u, 96u};
    memcpy(out_dpi_8b, dpis, sizeof(dpis));
  }
  return 0;
}

MOONBIT_FFI_EXPORT uint64_t win32_winuser_monitor_from_point(
    int32_t x, int32_t y, uint32_t flags) {
  (void)x;
  (void)y;
  (void)flags;
  return 0;
}

MOONBIT_FFI_EXPORT uint64_t win32_winuser_monitor_from_rect(
    int32_t left, int32_t top, int32_t right, int32_t bottom, uint32_t flags) {
  (void)left;
  (void)top;
  (void)right;
  (void)bottom;
  (void)flags;
  return 0;
}

#endif
