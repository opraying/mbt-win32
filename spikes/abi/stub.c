#include <moonbit.h>
#include <string.h>
#include <stdint.h>

typedef struct { int32_t a; int32_t b; int32_t c; int32_t d; } FourI32;
typedef struct { double w; double h; } Size2D;
typedef struct { int32_t x; int32_t y; int32_t z; int32_t w; } Rect;

/* Win32-style: fill an out-struct through a pointer (GetSystemInfo pattern) */
void spike_fill_four(FourI32 *out) {
  out->a = 1; out->b = 2; out->c = 3; out->d = 4;
}

/* struct by value in and out (RECT-like) */
Rect spike_inflate(Rect r, int32_t d) {
  Rect o = { r.x - d, r.y - d, r.z + d, r.w + d };
  return o;
}

/* UTF-16 in, length out (LPCWSTR pattern) */
int32_t spike_wide_len(const uint16_t *p) {
  int32_t n = 0;
  if (!p) return 0;
  while (p[n]) n++;
  return n;
}
