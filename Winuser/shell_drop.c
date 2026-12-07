/*
 * Dynamic shell32.dll drag-and-drop helpers for Winuser::Window::on_file_drop.
 * Resolved via LoadLibraryExW(..., LOAD_LIBRARY_SEARCH_SYSTEM32) + GetProcAddress
 * so Winuser does not add a static shell32.lib link dependency.
 */
#include <moonbit.h>
#include <stdint.h>
#include <string.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>

typedef void(WINAPI *win32_drag_accept_files_fn)(HWND, BOOL);
typedef UINT(WINAPI *win32_drag_query_file_w_fn)(HANDLE, UINT, LPWSTR, UINT);
typedef BOOL(WINAPI *win32_drag_query_point_fn)(HANDLE, LPPOINT);
typedef void(WINAPI *win32_drag_finish_fn)(HANDLE);

typedef struct {
  win32_drag_accept_files_fn drag_accept_files;
  win32_drag_query_file_w_fn drag_query_file_w;
  win32_drag_query_point_fn drag_query_point;
  win32_drag_finish_fn drag_finish;
} win32_shell32_api_t;

static INIT_ONCE g_shell32_once = INIT_ONCE_STATIC_INIT;
static win32_shell32_api_t g_shell32;

static BOOL CALLBACK win32_shell32_init_cb(
    PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once;
  (void)param;
  (void)ctx;
  HMODULE mod = GetModuleHandleW(L"shell32.dll");
  if (mod == NULL) {
    mod = LoadLibraryExW(L"shell32.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
  }
  if (mod != NULL) {
    FARPROC p;
    p = GetProcAddress(mod, "DragAcceptFiles");
    if (p != NULL) memcpy(&g_shell32.drag_accept_files, &p, sizeof(p));
    p = GetProcAddress(mod, "DragQueryFileW");
    if (p != NULL) memcpy(&g_shell32.drag_query_file_w, &p, sizeof(p));
    p = GetProcAddress(mod, "DragQueryPoint");
    if (p != NULL) memcpy(&g_shell32.drag_query_point, &p, sizeof(p));
    p = GetProcAddress(mod, "DragFinish");
    if (p != NULL) memcpy(&g_shell32.drag_finish, &p, sizeof(p));
  }
  return TRUE;
}

static void win32_shell32_ensure(void) {
  InitOnceExecuteOnce(&g_shell32_once, win32_shell32_init_cb, NULL, NULL);
}

int32_t win32_winuser_drag_accept_files(
    uint64_t hwnd, int32_t accept) {
  win32_shell32_ensure();
  if (g_shell32.drag_accept_files == NULL) {
    return 0;
  }
  g_shell32.drag_accept_files((HWND)(uintptr_t)hwnd, accept ? TRUE : FALSE);
  return 1;
}

uint32_t win32_winuser_drag_query_count(uint64_t hdrop) {
  win32_shell32_ensure();
  if (g_shell32.drag_query_file_w == NULL || hdrop == 0) {
    return 0u;
  }
  return (uint32_t)g_shell32.drag_query_file_w(
      (HANDLE)(uintptr_t)hdrop, 0xFFFFFFFFu, NULL, 0u);
}

uint32_t win32_winuser_drag_query_file_len(
    uint64_t hdrop, uint32_t index) {
  win32_shell32_ensure();
  if (g_shell32.drag_query_file_w == NULL || hdrop == 0) {
    return 0u;
  }
  return (uint32_t)g_shell32.drag_query_file_w(
      (HANDLE)(uintptr_t)hdrop, (UINT)index, NULL, 0u);
}

uint32_t win32_winuser_drag_query_file_copy(
    uint64_t hdrop, uint32_t index, moonbit_bytes_t buf, uint32_t cch) {
  win32_shell32_ensure();
  if (g_shell32.drag_query_file_w == NULL || hdrop == 0 || buf == NULL || cch == 0u) {
    return 0u;
  }
  uint32_t max_cch = (uint32_t)(Moonbit_array_length(buf) / 2u);
  if (max_cch == 0u) {
    return 0u;
  }
  uint32_t eff_cch = cch < max_cch ? cch : max_cch;
  return (uint32_t)g_shell32.drag_query_file_w(
      (HANDLE)(uintptr_t)hdrop, (UINT)index, (LPWSTR)(void *)buf, (UINT)eff_cch);
}

int32_t win32_winuser_drag_query_point(
    uint64_t hdrop, moonbit_bytes_t out_xy) {
  POINT pt;
  if (out_xy == NULL || Moonbit_array_length(out_xy) < 8) {
    return 0;
  }
  memset(out_xy, 0, 8);
  win32_shell32_ensure();
  if (g_shell32.drag_query_point == NULL || hdrop == 0) {
    return 0;
  }
  pt.x = 0;
  pt.y = 0;
  BOOL inside = g_shell32.drag_query_point((HANDLE)(uintptr_t)hdrop, &pt);
  int32_t xy[2];
  xy[0] = (int32_t)pt.x;
  xy[1] = (int32_t)pt.y;
  memcpy(out_xy, xy, 8);
  return inside ? 1 : 0;
}

void win32_winuser_drag_finish(uint64_t hdrop) {
  win32_shell32_ensure();
  if (g_shell32.drag_finish != NULL && hdrop != 0) {
    g_shell32.drag_finish((HANDLE)(uintptr_t)hdrop);
  }
}
#else
int32_t win32_winuser_drag_accept_files(
    uint64_t hwnd, int32_t accept) {
  (void)hwnd;
  (void)accept;
  return 0;
}

uint32_t win32_winuser_drag_query_count(uint64_t hdrop) {
  (void)hdrop;
  return 0u;
}

uint32_t win32_winuser_drag_query_file_len(
    uint64_t hdrop, uint32_t index) {
  (void)hdrop;
  (void)index;
  return 0u;
}

uint32_t win32_winuser_drag_query_file_copy(
    uint64_t hdrop, uint32_t index, moonbit_bytes_t buf, uint32_t cch) {
  (void)hdrop;
  (void)index;
  (void)buf;
  (void)cch;
  return 0u;
}

int32_t win32_winuser_drag_query_point(
    uint64_t hdrop, moonbit_bytes_t out_xy) {
  (void)hdrop;
  if (out_xy != NULL && Moonbit_array_length(out_xy) >= 8) {
    memset(out_xy, 0, 8);
  }
  return 0;
}

void win32_winuser_drag_finish(uint64_t hdrop) {
  (void)hdrop;
}
#endif
