#include <moonbit.h>
#include <stdint.h>
#include <stdlib.h>

typedef struct { int32_t x; int32_t y; int32_t z; int32_t w; } RECT;

/* returns struct by value, the risky ABI */
MOONBIT_FFI_EXPORT
RECT spike_make_rect(int32_t x, int32_t y, int32_t z, int32_t w) {
  RECT r = { x, y, z, w };
  return r;
}

/* flatten: expose the returned struct as 4 scalars, the objc2 emit_struct approach */
MOONBIT_FFI_EXPORT
int32_t spike_rect_field(int32_t which) {
  RECT r = spike_make_rect(11, 22, 33, 44);
  return which == 0 ? r.x : which == 1 ? r.y : which == 2 ? r.z : r.w;
}
