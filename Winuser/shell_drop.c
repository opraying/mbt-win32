/*
 * Dynamic shell32.dll drag-and-drop helpers for Winuser::Window::on_file_drop.
 * Resolved via LoadLibraryExW(..., LOAD_LIBRARY_SEARCH_SYSTEM32) + GetProcAddress
 * so Winuser does not add a static shell32.lib link dependency.
 */
#include <moonbit.h>
#include <stdint.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>

typedef void(WINAPI *win32_drag_accept_files_fn)(HWND, BOOL);
typedef UINT(WINAPI *win32_drag_query_file_w_fn)(HANDLE, UINT, LPWSTR, UINT);
typedef BOOL(WINAPI *win32_drag_query_point_fn)(HANDLE, LPPOINT);
typedef void(WINAPI *win32_drag_finish_fn)(HANDLE);

static HMODULE win32_shell32_mod(void) {
  static HMODULE mod = NULL;
  if (mod == NULL) {
    mod = GetModuleHandleW(L"shell32.dll");
    if (mod == NULL) {
      mod = LoadLibraryExW(L"shell32.dll", NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
    }
  }
  return mod;
}

MOONBIT_FFI_EXPORT int32_t win32_winuser_drag_accept_files(
    uint64_t hwnd, int32_t accept) {
  static win32_drag_accept_files_fn fn = NULL;
  if (fn == NULL) {
    HMODULE m = win32_shell32_mod();
    if (m != NULL) {
      fn = (win32_drag_accept_files_fn)(void *)GetProcAddress(
          m, "DragAcceptFiles");
    }
  }
  if (fn == NULL) {
    return 0;
  }
  fn((HWND)(uintptr_t)hwnd, accept ? TRUE : FALSE);
  return 1;
}

MOONBIT_FFI_EXPORT uint32_t win32_winuser_drag_query_count(uint64_t hdrop) {
  static win32_drag_query_file_w_fn fn = NULL;
  if (fn == NULL) {
    HMODULE m = win32_shell32_mod();
    if (m != NULL) {
      fn = (win32_drag_query_file_w_fn)(void *)GetProcAddress(
          m, "DragQueryFileW");
    }
  }
  if (fn == NULL || hdrop == 0) {
    return 0u;
  }
  return (uint32_t)fn((HANDLE)(uintptr_t)hdrop, 0xFFFFFFFFu, NULL, 0u);
}

MOONBIT_FFI_EXPORT uint32_t win32_winuser_drag_query_file_len(
    uint64_t hdrop, uint32_t index) {
  static win32_drag_query_file_w_fn fn = NULL;
  if (fn == NULL) {
    HMODULE m = win32_shell32_mod();
    if (m != NULL) {
      fn = (win32_drag_query_file_w_fn)(void *)GetProcAddress(
          m, "DragQueryFileW");
    }
  }
  if (fn == NULL || hdrop == 0) {
    return 0u;
  }
  return (uint32_t)fn((HANDLE)(uintptr_t)hdrop, (UINT)index, NULL, 0u);
}

MOONBIT_FFI_EXPORT uint32_t win32_winuser_drag_query_file_copy(
    uint64_t hdrop, uint32_t index, moonbit_bytes_t buf, uint32_t cch) {
  static win32_drag_query_file_w_fn fn = NULL;
  if (fn == NULL) {
    HMODULE m = win32_shell32_mod();
    if (m != NULL) {
      fn = (win32_drag_query_file_w_fn)(void *)GetProcAddress(
          m, "DragQueryFileW");
    }
  }
  if (fn == NULL || hdrop == 0 || buf == NULL || cch == 0u) {
    return 0u;
  }
  return (uint32_t)fn(
      (HANDLE)(uintptr_t)hdrop, (UINT)index, (LPWSTR)(void *)buf, (UINT)cch);
}

MOONBIT_FFI_EXPORT int32_t win32_winuser_drag_query_point(
    uint64_t hdrop, moonbit_bytes_t out_xy) {
  static win32_drag_query_point_fn fn = NULL;
  POINT pt;
  if (out_xy == NULL) {
    return 0;
  }
  memset(out_xy, 0, 8);
  if (fn == NULL) {
    HMODULE m = win32_shell32_mod();
    if (m != NULL) {
      fn = (win32_drag_query_point_fn)(void *)GetProcAddress(
          m, "DragQueryPoint");
    }
  }
  if (fn == NULL || hdrop == 0) {
    return 0;
  }
  pt.x = 0;
  pt.y = 0;
  BOOL inside = fn((HANDLE)(uintptr_t)hdrop, &pt);
  int32_t xy[2];
  xy[0] = (int32_t)pt.x;
  xy[1] = (int32_t)pt.y;
  memcpy(out_xy, xy, 8);
  return inside ? 1 : 0;
}

MOONBIT_FFI_EXPORT void win32_winuser_drag_finish(uint64_t hdrop) {
  static win32_drag_finish_fn fn = NULL;
  if (fn == NULL) {
    HMODULE m = win32_shell32_mod();
    if (m != NULL) {
      fn = (win32_drag_finish_fn)(void *)GetProcAddress(m, "DragFinish");
    }
  }
  if (fn != NULL && hdrop != 0) {
    fn((HANDLE)(uintptr_t)hdrop);
  }
}
#else
MOONBIT_FFI_EXPORT int32_t win32_winuser_drag_accept_files(
    uint64_t hwnd, int32_t accept) {
  (void)hwnd;
  (void)accept;
  return 0;
}

MOONBIT_FFI_EXPORT uint32_t win32_winuser_drag_query_count(uint64_t hdrop) {
  (void)hdrop;
  return 0u;
}

MOONBIT_FFI_EXPORT uint32_t win32_winuser_drag_query_file_len(
    uint64_t hdrop, uint32_t index) {
  (void)hdrop;
  (void)index;
  return 0u;
}

MOONBIT_FFI_EXPORT uint32_t win32_winuser_drag_query_file_copy(
    uint64_t hdrop, uint32_t index, moonbit_bytes_t buf, uint32_t cch) {
  (void)hdrop;
  (void)index;
  (void)buf;
  (void)cch;
  return 0u;
}

MOONBIT_FFI_EXPORT int32_t win32_winuser_drag_query_point(
    uint64_t hdrop, moonbit_bytes_t out_xy) {
  (void)hdrop;
  if (out_xy != NULL) {
    int i;
    for (i = 0; i < 8; i++) {
      out_xy[i] = 0;
    }
  }
  return 0;
}

MOONBIT_FFI_EXPORT void win32_winuser_drag_finish(uint64_t hdrop) {
  (void)hdrop;
}
#endif
