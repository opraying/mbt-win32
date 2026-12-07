/* Thin WinUI 3 DesktopWindowXamlSource::Initialize(WindowId) and get_SiteBridge helpers. */
#include <moonbit.h>
#include <stdint.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>

typedef struct {
  uint64_t Value;
} WinUiWindowId;

int32_t win32_winui3_xaml_source_initialize(uint64_t src_raw, uint64_t parent_hwnd) {
  void *src = (void *)(uintptr_t)src_raw;
  if (!src) return (int32_t)E_POINTER;
  /* IDesktopWindowXamlSource::Initialize is WinMD-verified vtable slot 17 */
  WinUiWindowId wid = { parent_hwnd };
  typedef HRESULT (STDMETHODCALLTYPE *pfn_init)(void *, WinUiWindowId);
  return (int32_t)((pfn_init)(*(void ***)src)[17])(src, wid);
}

int32_t win32_winui3_xaml_source_site_bridge(uint64_t src_raw, uint64_t *out_bridge) {
  void *src = (void *)(uintptr_t)src_raw;
  if (!src || !out_bridge) return (int32_t)E_POINTER;
  *out_bridge = 0;
  /* IDesktopWindowXamlSource::get_SiteBridge is WinMD-verified vtable slot 11 */
  void *bridge = NULL;
  typedef HRESULT (STDMETHODCALLTYPE *pfn_get)(void *, void **);
  HRESULT hr = ((pfn_get)(*(void ***)src)[11])(src, &bridge);
  if (SUCCEEDED(hr) && bridge) {
    *out_bridge = (uint64_t)(uintptr_t)bridge;
  }
  return (int32_t)hr;
}
#else
int32_t win32_winui3_xaml_source_initialize(uint64_t src_raw, uint64_t parent_hwnd) {
  (void)src_raw; (void)parent_hwnd;
  return -2147467263;
}
int32_t win32_winui3_xaml_source_site_bridge(uint64_t src_raw, uint64_t *out_bridge) {
  (void)src_raw;
  if (out_bridge) *out_bridge = 0;
  return -2147467263;
}
#endif
