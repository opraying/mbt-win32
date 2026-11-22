/*
 * Dynamic dwmapi.dll dark-mode titlebar helper for Winuser::Window::set_immersive_dark_mode.
 * Resolved via GetModuleHandleW / LoadLibraryExW(..., LOAD_LIBRARY_SEARCH_SYSTEM32) +
 * GetProcAddress so Winuser does not add a static dwmapi.lib link dependency.
 */
#include <moonbit.h>
#include <stdint.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>

typedef HRESULT(WINAPI *win32_dwm_set_window_attribute_fn)(
    HWND, DWORD, LPCVOID, DWORD);

static win32_dwm_set_window_attribute_fn win32_dwm_set_attr_fn(void) {
  static win32_dwm_set_window_attribute_fn fn = NULL;
  if (fn == NULL) {
    HMODULE mod = GetModuleHandleW(L"dwmapi.dll");
    if (mod == NULL) {
      mod = LoadLibraryExW(L"dwmapi.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
    }
    if (mod != NULL) {
      fn = (win32_dwm_set_window_attribute_fn)(void *)GetProcAddress(
          mod, "DwmSetWindowAttribute");
    }
  }
  return fn;
}

MOONBIT_FFI_EXPORT int32_t win32_winuser_set_immersive_dark_mode(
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
MOONBIT_FFI_EXPORT int32_t win32_winuser_set_immersive_dark_mode(
    uint64_t hwnd, int32_t enabled) {
  (void)hwnd;
  (void)enabled;
  return 0;
}
#endif
