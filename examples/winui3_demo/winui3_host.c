/* Demo-only window placement + auto-exit timer helper for automated capture. */
#include <moonbit.h>
#include <stdint.h>
#include <stdio.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>

void winui3_demo_place_and_record(
    uint64_t hwnd_u64, int32_t x, int32_t y, int32_t w, int32_t h,
    const uint8_t *rect_path, int32_t rect_path_len) {
  HWND hwnd = (HWND)(uintptr_t)hwnd_u64;
  if (!hwnd) return;
  SetWindowPos(hwnd, HWND_TOPMOST, x, y, w, h, SWP_SHOWWINDOW);
  ShowWindow(hwnd, SW_SHOW);
  SetForegroundWindow(hwnd);
  UpdateWindow(hwnd);
  if (rect_path && rect_path_len > 0) {
    char path[512];
    int n = rect_path_len < 511 ? rect_path_len : 511;
    for (int i = 0; i < n; i++) path[i] = (char)rect_path[i];
    path[n] = 0;
    RECT r;
    if (GetWindowRect(hwnd, &r)) {
      FILE *f = fopen(path, "w");
      if (f) { fprintf(f, "%ld %ld %ld %ld\n", r.left, r.top, r.right, r.bottom); fclose(f); }
    }
  }
}

static uint64_t g_quit_app_raw = 0;
static VOID CALLBACK quit_timer_cb(HWND h, UINT m, UINT_PTR id, DWORD t) {
  (void)h; (void)m; (void)id; (void)t;
  if (g_quit_app_raw) {
    typedef HRESULT (STDMETHODCALLTYPE *pfn_exit)(void *);
    void *app = (void *)(uintptr_t)g_quit_app_raw;
    ((pfn_exit)(*(void ***)app)[17])(app);
  }
  PostQuitMessage(0);
}

void winui3_demo_schedule_exit(uint64_t app_com_raw, int32_t ms) {
  g_quit_app_raw = app_com_raw;
  SetTimer(NULL, 0, (UINT)(ms > 0 ? ms : 3000), quit_timer_cb);
}
#else
void winui3_demo_place_and_record(
    uint64_t hwnd_u64, int32_t x, int32_t y, int32_t w, int32_t h,
    const uint8_t *rect_path, int32_t rect_path_len) {
  (void)hwnd_u64; (void)x; (void)y; (void)w; (void)h; (void)rect_path; (void)rect_path_len;
}
void winui3_demo_schedule_exit(uint64_t app_com_raw, int32_t ms) {
  (void)app_com_raw; (void)ms;
}
#endif
