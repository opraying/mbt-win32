/*
 * Monotonic microsecond clock for WIN32_GEN_TIMING (kept out of winmd_ir.c).
 */
#include <moonbit.h>
#include <stdint.h>

#ifdef _WIN32
#include <windows.h>

MOONBIT_FFI_EXPORT
int64_t win32_now_us(void) {
  static LARGE_INTEGER freq = {0};
  LARGE_INTEGER c;
  if (freq.QuadPart == 0) {
    QueryPerformanceFrequency(&freq);
  }
  QueryPerformanceCounter(&c);
  if (freq.QuadPart == 0) return 0;
  return (int64_t)((c.QuadPart * 1000000LL) / freq.QuadPart);
}
#else
#include <time.h>

MOONBIT_FFI_EXPORT
int64_t win32_now_us(void) {
  struct timespec ts;
  if (clock_gettime(CLOCK_MONOTONIC, &ts) != 0) return 0;
  return (int64_t)ts.tv_sec * 1000000LL + (int64_t)ts.tv_nsec / 1000LL;
}
#endif
