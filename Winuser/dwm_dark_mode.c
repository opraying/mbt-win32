/*
 * Dynamic dwmapi.dll dark-mode titlebar helper for Winuser::Window::set_immersive_dark_mode.
 * Resolved via GetModuleHandleW / LoadLibraryExW(..., LOAD_LIBRARY_SEARCH_SYSTEM32) +
 * GetProcAddress so Winuser does not add a static dwmapi.lib link dependency.
 */
#include <moonbit.h>
#include <stdint.h>
#include <string.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>

typedef HRESULT(WINAPI *win32_dwm_set_window_attribute_fn)(
    HWND, DWORD, LPCVOID, DWORD);

static INIT_ONCE g_dwm_attr_once = INIT_ONCE_STATIC_INIT;
static win32_dwm_set_window_attribute_fn g_dwm_set_attr_fn = NULL;

static BOOL CALLBACK win32_dwm_attr_init_cb(
    PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  HMODULE mod = GetModuleHandleW(L"dwmapi.dll");
  if (mod == NULL) {
    mod = LoadLibraryExW(L"dwmapi.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  }
  if (mod != NULL) {
    FARPROC p = GetProcAddress(mod, "DwmSetWindowAttribute");
    if (p != NULL) {
      memcpy(&g_dwm_set_attr_fn, &p, sizeof(g_dwm_set_attr_fn));
    }
  }
  return TRUE;
}

static win32_dwm_set_window_attribute_fn win32_dwm_set_attr_fn(void) {
  InitOnceExecuteOnce(&g_dwm_attr_once, win32_dwm_attr_init_cb, NULL, NULL);
  return g_dwm_set_attr_fn;
}

int32_t win32_winuser_set_immersive_dark_mode(
    uint64_t hwnd, int32_t enabled) {
  if (hwnd == 0) {
    return 0;
  }
  win32_dwm_set_window_attribute_fn fn = win32_dwm_set_attr_fn();
  if (fn == NULL) {
    return 0;
  }
  BOOL val = enabled ? TRUE : FALSE;
  /* DWMWA_USE_IMMERSIVE_DARK_MODE = 20 (Win10 20H1+/Win11), fallback 19 (1809..1909). */
  HRESULT hr = fn((HWND)(uintptr_t)hwnd, 20u, &val, (DWORD)sizeof(val));
  if (FAILED(hr)) {
    hr = fn((HWND)(uintptr_t)hwnd, 19u, &val, (DWORD)sizeof(val));
  }
  return SUCCEEDED(hr) ? 1 : 0;
}
#else
int32_t win32_winuser_set_immersive_dark_mode(
    uint64_t hwnd, int32_t enabled) {
  (void)hwnd;
  (void)enabled;
  return 0;
}
#endif
