/* Thin WinUI 3 DesktopSiteBridge::MoveAndResize helper (Windows.Graphics.RectInt32). */
#include <moonbit.h>
#include <stdint.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>

typedef struct {
  int32_t X;
  int32_t Y;
  int32_t Width;
  int32_t Height;
} WinUiRectInt32;

int32_t win32_winui3_site_bridge_move_and_resize(
    uint64_t bridge_raw, int32_t x, int32_t y, int32_t w, int32_t h) {
  void *bridge = (void *)(uintptr_t)bridge_raw;
  if (!bridge) return (int32_t)E_POINTER;
  /* IDesktopSiteBridge::MoveAndResize is WinMD-verified vtable slot 13 */
  WinUiRectInt32 rc = { x, y, w, h };
  typedef HRESULT (STDMETHODCALLTYPE *pfn_move)(void *, WinUiRectInt32);
  return (int32_t)((pfn_move)(*(void ***)bridge)[13])(bridge, rc);
}
#else
int32_t win32_winui3_site_bridge_move_and_resize(
    uint64_t bridge_raw, int32_t x, int32_t y, int32_t w, int32_t h) {
  (void)bridge_raw; (void)x; (void)y; (void)w; (void)h;
  return -2147467263; /* E_NOTIMPL */
}
#endif
