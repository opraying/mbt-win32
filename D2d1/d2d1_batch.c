/*
 * Zero-overhead batched 2D draw command-list executor for Direct2D
 * (`ID2D1RenderTarget` and `ID2D1DeviceContext`, which share vtable slots 0..55).
 *
 * Written in strict C11 (/std:c11 on MSVC, -std=c11 on Clang), zero extra .lib links.
 */
#include <moonbit.h>
#include <stdint.h>
#include <stddef.h>
#include <string.h>

#ifdef _WIN32
#define WIN32_COM_CALL __stdcall
#else
#define WIN32_COM_CALL
#endif

#include "../Win32Runtime/runtime.h"

enum {
  D2D1_BATCH_CMD_CLEAR = 1,
  D2D1_BATCH_CMD_SET_TRANSFORM = 2,
  D2D1_BATCH_CMD_RESET_TRANSFORM = 3,
  D2D1_BATCH_CMD_PUSH_CLIP = 4,
  D2D1_BATCH_CMD_POP_CLIP = 5,
  D2D1_BATCH_CMD_FILL_RECT = 6,
  D2D1_BATCH_CMD_STROKE_RECT = 7,
  D2D1_BATCH_CMD_FILL_ROUNDED_RECT = 8,
  D2D1_BATCH_CMD_STROKE_ROUNDED_RECT = 9,
  D2D1_BATCH_CMD_FILL_ELLIPSE = 10,
  D2D1_BATCH_CMD_STROKE_ELLIPSE = 11,
  D2D1_BATCH_CMD_DRAW_LINE = 12,
  D2D1_BATCH_CMD_DRAW_BITMAP = 13,
  D2D1_BATCH_CMD_DRAW_TEXT_LAYOUT = 14,
  D2D1_BATCH_CMD_PUSH_OPACITY_LAYER = 15,
  D2D1_BATCH_CMD_POP_LAYER = 16,
  D2D1_BATCH_CMD_FILL_GEOMETRY = 17,
  D2D1_BATCH_CMD_STROKE_GEOMETRY = 18
};

typedef struct {
  float x;
  float y;
} d2d_point_2f_t;

typedef struct {
  float left;
  float top;
  float right;
  float bottom;
} d2d_rect_f_t;

typedef struct {
  float r;
  float g;
  float b;
  float a;
} d2d_color_f_t;

typedef struct {
  d2d_rect_f_t rect;
  float radius_x;
  float radius_y;
} d2d_rounded_rect_t;

typedef struct {
  d2d_point_2f_t point;
  float radius_x;
  float radius_y;
} d2d_ellipse_t;

typedef struct {
  float m11;
  float m12;
  float m21;
  float m22;
  float dx;
  float dy;
} d2d_matrix_3x2_f_t;

typedef struct {
  d2d_rect_f_t content_bounds;
  void *geometric_mask;
  int32_t mask_antialias_mode;
  d2d_matrix_3x2_f_t mask_transform;
  float opacity;
  void *opacity_brush;
  int32_t layer_options;
  uint32_t _pad;
} d2d_layer_params_t;

static inline float read_f32_le(const uint8_t *p) {
  float v = 0.0f;
  memcpy(&v, p, sizeof(v));
  return v;
}

static inline int32_t read_i32_le(const uint8_t *p) {
  int32_t v = 0;
  memcpy(&v, p, sizeof(v));
  return v;
}

static inline uint64_t read_u64_le(const uint8_t *p) {
  uint64_t v = 0;
  memcpy(&v, p, sizeof(v));
  return v;
}

static inline void write_i32_out(moonbit_bytes_t out_hr_4b, int32_t hr) {
  if (out_hr_4b != NULL && Moonbit_array_length(out_hr_4b) >= 4) {
    memcpy(out_hr_4b, &hr, sizeof(hr));
  }
}

static int32_t d2d1_cmd_payload_len(uint8_t op) {
  switch (op) {
  case D2D1_BATCH_CMD_CLEAR:
    return 16;
  case D2D1_BATCH_CMD_SET_TRANSFORM:
    return 24;
  case D2D1_BATCH_CMD_RESET_TRANSFORM:
    return 0;
  case D2D1_BATCH_CMD_PUSH_CLIP:
    return 20;
  case D2D1_BATCH_CMD_POP_CLIP:
    return 0;
  case D2D1_BATCH_CMD_FILL_RECT:
    return 32;
  case D2D1_BATCH_CMD_STROKE_RECT:
    return 36;
  case D2D1_BATCH_CMD_FILL_ROUNDED_RECT:
    return 40;
  case D2D1_BATCH_CMD_STROKE_ROUNDED_RECT:
    return 44;
  case D2D1_BATCH_CMD_FILL_ELLIPSE:
    return 32;
  case D2D1_BATCH_CMD_STROKE_ELLIPSE:
    return 36;
  case D2D1_BATCH_CMD_DRAW_LINE:
    return 36;
  case D2D1_BATCH_CMD_DRAW_BITMAP:
    return 48;
  case D2D1_BATCH_CMD_DRAW_TEXT_LAYOUT:
    return 36;
  case D2D1_BATCH_CMD_PUSH_OPACITY_LAYER:
    return 20;
  case D2D1_BATCH_CMD_POP_LAYER:
    return 0;
  case D2D1_BATCH_CMD_FILL_GEOMETRY:
    return 24;
  case D2D1_BATCH_CMD_STROKE_GEOMETRY:
    return 28;
  default:
    return -1;
  }
}

int32_t win32_d2d1_batch_validate(
    moonbit_bytes_t buf, int32_t len) {
  if (len < 0) {
    return -2;
  }
  if (len == 0) {
    return 0;
  }
  if (buf == NULL || len > (int32_t)Moonbit_array_length(buf)) {
    return -2;
  }
  const uint8_t *p = (const uint8_t *)buf;
  int32_t off = 0;
  int32_t count = 0;
  while (off < len) {
    uint8_t op = p[off];
    off += 1;
    int32_t plen = d2d1_cmd_payload_len(op);
    if (plen < 0) {
      return -1;
    }
    if (plen > len - off) {
      return -2;
    }
    off += plen;
    count += 1;
  }
  return count;
}

typedef uint32_t(WIN32_COM_CALL *d2d_release_fn)(void *self);
typedef int32_t(WIN32_COM_CALL *d2d_create_solid_brush_fn)(
    void *self, const d2d_color_f_t *color, const void *props, void **out);
typedef void(WIN32_COM_CALL *d2d_brush_set_color_fn)(
    void *self, const d2d_color_f_t *color);
typedef void(WIN32_COM_CALL *d2d_draw_line_fn)(
    void *self, d2d_point_2f_t p0, d2d_point_2f_t p1, void *brush,
    float stroke_width, void *stroke_style);
typedef void(WIN32_COM_CALL *d2d_draw_rect_fn)(
    void *self, const d2d_rect_f_t *rect, void *brush, float stroke_width,
    void *stroke_style);
typedef void(WIN32_COM_CALL *d2d_fill_rect_fn)(
    void *self, const d2d_rect_f_t *rect, void *brush);
typedef void(WIN32_COM_CALL *d2d_draw_rounded_rect_fn)(
    void *self, const d2d_rounded_rect_t *rr, void *brush, float stroke_width,
    void *stroke_style);
typedef void(WIN32_COM_CALL *d2d_fill_rounded_rect_fn)(
    void *self, const d2d_rounded_rect_t *rr, void *brush);
typedef void(WIN32_COM_CALL *d2d_draw_ellipse_fn)(
    void *self, const d2d_ellipse_t *e, void *brush, float stroke_width,
    void *stroke_style);
typedef void(WIN32_COM_CALL *d2d_fill_ellipse_fn)(
    void *self, const d2d_ellipse_t *e, void *brush);
typedef void(WIN32_COM_CALL *d2d_draw_geometry_fn)(
    void *self, void *geom, void *brush, float stroke_width,
    void *stroke_style);
typedef void(WIN32_COM_CALL *d2d_fill_geometry_fn)(
    void *self, void *geom, void *brush, void *opacity_brush);
typedef void(WIN32_COM_CALL *d2d_draw_bitmap_fn)(
    void *self, void *bitmap, const d2d_rect_f_t *dst_rect, float opacity,
    int32_t interp_mode, const d2d_rect_f_t *src_rect);
typedef void(WIN32_COM_CALL *d2d_draw_text_layout_fn)(
    void *self, d2d_point_2f_t origin, void *layout, void *brush,
    int32_t options);
typedef void(WIN32_COM_CALL *d2d_set_transform_fn)(
    void *self, const d2d_matrix_3x2_f_t *transform);
typedef void(WIN32_COM_CALL *d2d_push_layer_fn)(
    void *self, const d2d_layer_params_t *params, void *layer);
typedef void(WIN32_COM_CALL *d2d_pop_layer_fn)(void *self);
typedef void(WIN32_COM_CALL *d2d_push_clip_fn)(
    void *self, const d2d_rect_f_t *rect, int32_t aa_mode);
typedef void(WIN32_COM_CALL *d2d_pop_clip_fn)(void *self);
typedef void(WIN32_COM_CALL *d2d_clear_fn)(
    void *self, const d2d_color_f_t *color);

static int32_t d2d1_ensure_brush_color(
    void *target, void **vtbl, void **brush_ptr, int *owns_brush,
    int *has_cached_color, d2d_color_f_t *cached_color,
    const d2d_color_f_t *want) {
  if (*brush_ptr == NULL) {
    d2d_create_solid_brush_fn create_fn =
        (d2d_create_solid_brush_fn)vtbl[8];
    void *created = NULL;
    int32_t hr = create_fn(target, want, NULL, &created);
    if (hr < 0 || created == NULL) {
      return hr < 0 ? hr : (int32_t)0x80004003u;
    }
    *brush_ptr = created;
    *owns_brush = 1;
    *cached_color = *want;
    *has_cached_color = 1;
    return 0;
  }
  if (!*has_cached_color ||
      memcmp(cached_color, want, sizeof(d2d_color_f_t)) != 0) {
    void **bvtbl = *(void ***) (*brush_ptr);
    d2d_brush_set_color_fn set_color = (d2d_brush_set_color_fn)bvtbl[8];
    set_color(*brush_ptr, want);
    *cached_color = *want;
    *has_cached_color = 1;
  }
  return 0;
}

static int32_t d2d1_replay_internal(
    void *target, const uint8_t *p, int32_t len, void *shared_brush,
    int32_t *out_hr) {
  void **vtbl = *(void ***)target;
  void *brush = shared_brush;
  int owns_brush = 0;
  int has_cached_color = 0;
  d2d_color_f_t cached_color = {0.0f, 0.0f, 0.0f, 0.0f};
  int32_t executed = 0;
  int32_t off = 0;
  int32_t hr = 0;

#define D2D1_NEED(n)                                                           \
  do {                                                                         \
    if (len - off < (n)) {                                                     \
      hr = (int32_t)0x80070057u;                                               \
      goto done;                                                               \
    }                                                                          \
  } while (0)

  while (off < len) {
    uint8_t op = p[off++];
    switch (op) {
    case D2D1_BATCH_CMD_CLEAR: {
      D2D1_NEED(16);
      d2d_color_f_t c = {
          read_f32_le(p + off),
          read_f32_le(p + off + 4),
          read_f32_le(p + off + 8),
          read_f32_le(p + off + 12),
      };
      ((d2d_clear_fn)vtbl[47])(target, &c);
      off += 16;
      break;
    }
    case D2D1_BATCH_CMD_SET_TRANSFORM: {
      D2D1_NEED(24);
      d2d_matrix_3x2_f_t m = {
          read_f32_le(p + off),
          read_f32_le(p + off + 4),
          read_f32_le(p + off + 8),
          read_f32_le(p + off + 12),
          read_f32_le(p + off + 16),
          read_f32_le(p + off + 20),
      };
      ((d2d_set_transform_fn)vtbl[30])(target, &m);
      off += 24;
      break;
    }
    case D2D1_BATCH_CMD_RESET_TRANSFORM: {
      d2d_matrix_3x2_f_t m = {1.0f, 0.0f, 0.0f, 1.0f, 0.0f, 0.0f};
      ((d2d_set_transform_fn)vtbl[30])(target, &m);
      break;
    }
    case D2D1_BATCH_CMD_PUSH_CLIP: {
      D2D1_NEED(20);
      d2d_rect_f_t r = {
          read_f32_le(p + off),
          read_f32_le(p + off + 4),
          read_f32_le(p + off + 8),
          read_f32_le(p + off + 12),
      };
      int32_t aa = read_i32_le(p + off + 16);
      ((d2d_push_clip_fn)vtbl[45])(target, &r, aa);
      off += 20;
      break;
    }
    case D2D1_BATCH_CMD_POP_CLIP: {
      ((d2d_pop_clip_fn)vtbl[46])(target);
      break;
    }
    case D2D1_BATCH_CMD_FILL_RECT: {
      D2D1_NEED(32);
      d2d_rect_f_t r = {
          read_f32_le(p + off),
          read_f32_le(p + off + 4),
          read_f32_le(p + off + 8),
          read_f32_le(p + off + 12),
      };
      d2d_color_f_t c = {
          read_f32_le(p + off + 16),
          read_f32_le(p + off + 20),
          read_f32_le(p + off + 24),
          read_f32_le(p + off + 28),
      };
      hr = d2d1_ensure_brush_color(
          target, vtbl, &brush, &owns_brush, &has_cached_color, &cached_color,
          &c);
      if (hr < 0) {
        goto done;
      }
      ((d2d_fill_rect_fn)vtbl[17])(target, &r, brush);
      off += 32;
      break;
    }
    case D2D1_BATCH_CMD_STROKE_RECT: {
      D2D1_NEED(36);
      d2d_rect_f_t r = {
          read_f32_le(p + off),
          read_f32_le(p + off + 4),
          read_f32_le(p + off + 8),
          read_f32_le(p + off + 12),
      };
      d2d_color_f_t c = {
          read_f32_le(p + off + 16),
          read_f32_le(p + off + 20),
          read_f32_le(p + off + 24),
          read_f32_le(p + off + 28),
      };
      float sw = read_f32_le(p + off + 32);
      hr = d2d1_ensure_brush_color(
          target, vtbl, &brush, &owns_brush, &has_cached_color, &cached_color,
          &c);
      if (hr < 0) {
        goto done;
      }
      ((d2d_draw_rect_fn)vtbl[16])(target, &r, brush, sw, NULL);
      off += 36;
      break;
    }
    case D2D1_BATCH_CMD_FILL_ROUNDED_RECT: {
      D2D1_NEED(40);
      d2d_rounded_rect_t rr = {
          {
              read_f32_le(p + off),
              read_f32_le(p + off + 4),
              read_f32_le(p + off + 8),
              read_f32_le(p + off + 12),
          },
          read_f32_le(p + off + 16),
          read_f32_le(p + off + 20),
      };
      d2d_color_f_t c = {
          read_f32_le(p + off + 24),
          read_f32_le(p + off + 28),
          read_f32_le(p + off + 32),
          read_f32_le(p + off + 36),
      };
      hr = d2d1_ensure_brush_color(
          target, vtbl, &brush, &owns_brush, &has_cached_color, &cached_color,
          &c);
      if (hr < 0) {
        goto done;
      }
      ((d2d_fill_rounded_rect_fn)vtbl[19])(target, &rr, brush);
      off += 40;
      break;
    }
    case D2D1_BATCH_CMD_STROKE_ROUNDED_RECT: {
      D2D1_NEED(44);
      d2d_rounded_rect_t rr = {
          {
              read_f32_le(p + off),
              read_f32_le(p + off + 4),
              read_f32_le(p + off + 8),
              read_f32_le(p + off + 12),
          },
          read_f32_le(p + off + 16),
          read_f32_le(p + off + 20),
      };
      d2d_color_f_t c = {
          read_f32_le(p + off + 24),
          read_f32_le(p + off + 28),
          read_f32_le(p + off + 32),
          read_f32_le(p + off + 36),
      };
      float sw = read_f32_le(p + off + 40);
      hr = d2d1_ensure_brush_color(
          target, vtbl, &brush, &owns_brush, &has_cached_color, &cached_color,
          &c);
      if (hr < 0) {
        goto done;
      }
      ((d2d_draw_rounded_rect_fn)vtbl[18])(target, &rr, brush, sw, NULL);
      off += 44;
      break;
    }
    case D2D1_BATCH_CMD_FILL_ELLIPSE: {
      D2D1_NEED(32);
      d2d_ellipse_t el = {
          {read_f32_le(p + off), read_f32_le(p + off + 4)},
          read_f32_le(p + off + 8),
          read_f32_le(p + off + 12),
      };
      d2d_color_f_t c = {
          read_f32_le(p + off + 16),
          read_f32_le(p + off + 20),
          read_f32_le(p + off + 24),
          read_f32_le(p + off + 28),
      };
      hr = d2d1_ensure_brush_color(
          target, vtbl, &brush, &owns_brush, &has_cached_color, &cached_color,
          &c);
      if (hr < 0) {
        goto done;
      }
      ((d2d_fill_ellipse_fn)vtbl[21])(target, &el, brush);
      off += 32;
      break;
    }
    case D2D1_BATCH_CMD_STROKE_ELLIPSE: {
      D2D1_NEED(36);
      d2d_ellipse_t el = {
          {read_f32_le(p + off), read_f32_le(p + off + 4)},
          read_f32_le(p + off + 8),
          read_f32_le(p + off + 12),
      };
      d2d_color_f_t c = {
          read_f32_le(p + off + 16),
          read_f32_le(p + off + 20),
          read_f32_le(p + off + 24),
          read_f32_le(p + off + 28),
      };
      float sw = read_f32_le(p + off + 32);
      hr = d2d1_ensure_brush_color(
          target, vtbl, &brush, &owns_brush, &has_cached_color, &cached_color,
          &c);
      if (hr < 0) {
        goto done;
      }
      ((d2d_draw_ellipse_fn)vtbl[20])(target, &el, brush, sw, NULL);
      off += 36;
      break;
    }
    case D2D1_BATCH_CMD_DRAW_LINE: {
      D2D1_NEED(36);
      d2d_point_2f_t p0 = {read_f32_le(p + off), read_f32_le(p + off + 4)};
      d2d_point_2f_t p1 = {read_f32_le(p + off + 8), read_f32_le(p + off + 12)};
      d2d_color_f_t c = {
          read_f32_le(p + off + 16),
          read_f32_le(p + off + 20),
          read_f32_le(p + off + 24),
          read_f32_le(p + off + 28),
      };
      float sw = read_f32_le(p + off + 32);
      hr = d2d1_ensure_brush_color(
          target, vtbl, &brush, &owns_brush, &has_cached_color, &cached_color,
          &c);
      if (hr < 0) {
        goto done;
      }
      ((d2d_draw_line_fn)vtbl[15])(target, p0, p1, brush, sw, NULL);
      off += 36;
      break;
    }
    case D2D1_BATCH_CMD_DRAW_BITMAP: {
      D2D1_NEED(48);
      uint64_t bmp = read_u64_le(p + off);
      d2d_rect_f_t dst = {
          read_f32_le(p + off + 8),
          read_f32_le(p + off + 12),
          read_f32_le(p + off + 16),
          read_f32_le(p + off + 20),
      };
      d2d_rect_f_t src = {
          read_f32_le(p + off + 24),
          read_f32_le(p + off + 28),
          read_f32_le(p + off + 32),
          read_f32_le(p + off + 36),
      };
      float opacity = read_f32_le(p + off + 40);
      int32_t interp = read_i32_le(p + off + 44);
      const d2d_rect_f_t *src_ptr =
          (src.right > src.left && src.bottom > src.top) ? &src : NULL;
      if (bmp != 0) {
        ((d2d_draw_bitmap_fn)vtbl[26])(
            target, (void *)(uintptr_t)bmp, &dst, opacity, interp, src_ptr);
      }
      off += 48;
      break;
    }
    case D2D1_BATCH_CMD_DRAW_TEXT_LAYOUT: {
      D2D1_NEED(36);
      uint64_t layout = read_u64_le(p + off);
      d2d_point_2f_t origin = {
          read_f32_le(p + off + 8),
          read_f32_le(p + off + 12),
      };
      d2d_color_f_t c = {
          read_f32_le(p + off + 16),
          read_f32_le(p + off + 20),
          read_f32_le(p + off + 24),
          read_f32_le(p + off + 28),
      };
      int32_t options = read_i32_le(p + off + 32);
      hr = d2d1_ensure_brush_color(
          target, vtbl, &brush, &owns_brush, &has_cached_color, &cached_color,
          &c);
      if (hr < 0) {
        goto done;
      }
      if (layout != 0) {
        ((d2d_draw_text_layout_fn)vtbl[28])(
            target, origin, (void *)(uintptr_t)layout, brush, options);
      }
      off += 36;
      break;
    }
    case D2D1_BATCH_CMD_PUSH_OPACITY_LAYER: {
      D2D1_NEED(20);
      d2d_layer_params_t params;
      memset(&params, 0, sizeof(params));
      params.content_bounds.left = read_f32_le(p + off);
      params.content_bounds.top = read_f32_le(p + off + 4);
      params.content_bounds.right = read_f32_le(p + off + 8);
      params.content_bounds.bottom = read_f32_le(p + off + 12);
      params.mask_transform.m11 = 1.0f;
      params.mask_transform.m22 = 1.0f;
      params.opacity = read_f32_le(p + off + 16);
      ((d2d_push_layer_fn)vtbl[40])(target, &params, NULL);
      off += 20;
      break;
    }
    case D2D1_BATCH_CMD_POP_LAYER: {
      ((d2d_pop_layer_fn)vtbl[41])(target);
      break;
    }
    case D2D1_BATCH_CMD_FILL_GEOMETRY: {
      D2D1_NEED(24);
      uint64_t geom = read_u64_le(p + off);
      d2d_color_f_t c = {
          read_f32_le(p + off + 8),
          read_f32_le(p + off + 12),
          read_f32_le(p + off + 16),
          read_f32_le(p + off + 20),
      };
      hr = d2d1_ensure_brush_color(
          target, vtbl, &brush, &owns_brush, &has_cached_color, &cached_color,
          &c);
      if (hr < 0) {
        goto done;
      }
      if (geom != 0) {
        ((d2d_fill_geometry_fn)vtbl[23])(
            target, (void *)(uintptr_t)geom, brush, NULL);
      }
      off += 24;
      break;
    }
    case D2D1_BATCH_CMD_STROKE_GEOMETRY: {
      D2D1_NEED(28);
      uint64_t geom = read_u64_le(p + off);
      d2d_color_f_t c = {
          read_f32_le(p + off + 8),
          read_f32_le(p + off + 12),
          read_f32_le(p + off + 16),
          read_f32_le(p + off + 20),
      };
      float sw = read_f32_le(p + off + 24);
      hr = d2d1_ensure_brush_color(
          target, vtbl, &brush, &owns_brush, &has_cached_color, &cached_color,
          &c);
      if (hr < 0) {
        goto done;
      }
      if (geom != 0) {
        ((d2d_draw_geometry_fn)vtbl[22])(
            target, (void *)(uintptr_t)geom, brush, sw, NULL);
      }
      off += 28;
      break;
    }
    default:
      hr = (int32_t)0x80070057u; /* E_INVALIDARG */
      goto done;
    }
    executed += 1;
  }

#undef D2D1_NEED

done:
  if (owns_brush && brush != NULL) {
    void **bvtbl = *(void ***)brush;
    ((d2d_release_fn)bvtbl[2])(brush);
  }
  *out_hr = hr;
  return hr < 0 ? -4 : executed;
}

int32_t win32_d2d1_batch_execute(
    uint64_t target_raw, moonbit_bytes_t buf, int32_t len,
    uint64_t shared_brush_raw, moonbit_bytes_t out_hr_4b) {
  if (out_hr_4b != NULL && Moonbit_array_length(out_hr_4b) < 4) {
    return -2;
  }
  int32_t valid = win32_d2d1_batch_validate(buf, len);
  if (valid < 0) {
    write_i32_out(out_hr_4b, (int32_t)0x80070057u); /* E_INVALIDARG */
    return valid;
  }
  if (target_raw == 0) {
    write_i32_out(out_hr_4b, (int32_t)0x80004003u); /* E_POINTER */
    return -3;
  }
  if (len == 0) {
    write_i32_out(out_hr_4b, 0);
    return 0;
  }
  int32_t hr = 0;
  moonbit_incref(buf);
  int32_t tok = win32_gil_leaf_release();
  int32_t executed = d2d1_replay_internal(
      (void *)(uintptr_t)target_raw, (const uint8_t *)buf, len,
      (void *)(uintptr_t)shared_brush_raw, &hr);
  win32_gil_restore(tok);
  moonbit_decref(buf);
  write_i32_out(out_hr_4b, hr);
  return executed;
}

/* ----------------------------------------------------------------------------
 * In-process COM vtable self-test (runs on both macOS and Windows 11).
 * ------------------------------------------------------------------------- */
typedef struct {
  void **vtbl;
  int32_t ref_count;
  int32_t set_color_calls;
  d2d_color_f_t last_color;
} d2d1_mock_brush_t;

typedef struct {
  void **vtbl;
  int32_t dispatched;
  int32_t created_brushes;
  int32_t released_brushes;
  int32_t set_color_calls;
  int32_t clips_balanced;
  int32_t layers_balanced;
  float last_opacity;
  d2d_color_f_t last_clear;
  d2d1_mock_brush_t brush;
} d2d1_mock_rt_t;

static d2d1_mock_rt_t *g_mock_rt = NULL;

static uint32_t WIN32_COM_CALL mock_brush_release(void *self) {
  d2d1_mock_brush_t *b = (d2d1_mock_brush_t *)self;
  b->ref_count -= 1;
  if (g_mock_rt != NULL) {
    g_mock_rt->released_brushes += 1;
  }
  return (uint32_t)b->ref_count;
}

static void WIN32_COM_CALL mock_brush_set_color(
    void *self, const d2d_color_f_t *c) {
  d2d1_mock_brush_t *b = (d2d1_mock_brush_t *)self;
  b->set_color_calls += 1;
  b->last_color = *c;
  if (g_mock_rt != NULL) {
    g_mock_rt->set_color_calls += 1;
  }
}

static void *g_mock_brush_vtbl[10] = {
    NULL, NULL, (void *)mock_brush_release, NULL, NULL,
    NULL, NULL, NULL, (void *)mock_brush_set_color, NULL};

static int32_t WIN32_COM_CALL mock_rt_create_brush(
    void *self, const d2d_color_f_t *c, const void *props, void **out) {
  (void)props;
  d2d1_mock_rt_t *rt = (d2d1_mock_rt_t *)self;
  rt->brush.vtbl = g_mock_brush_vtbl;
  rt->brush.ref_count = 1;
  rt->brush.set_color_calls = 0;
  rt->brush.last_color = *c;
  rt->created_brushes += 1;
  *out = &rt->brush;
  return 0;
}

static void WIN32_COM_CALL mock_rt_draw_line(
    void *self, d2d_point_2f_t p0, d2d_point_2f_t p1, void *brush,
    float sw, void *style) {
  (void)p0;
  (void)p1;
  (void)brush;
  (void)sw;
  (void)style;
  ((d2d1_mock_rt_t *)self)->dispatched += 1;
}

static void WIN32_COM_CALL mock_rt_draw_rect(
    void *self, const d2d_rect_f_t *r, void *brush, float sw, void *style) {
  (void)r;
  (void)brush;
  (void)sw;
  (void)style;
  ((d2d1_mock_rt_t *)self)->dispatched += 1;
}

static void WIN32_COM_CALL mock_rt_fill_rect(
    void *self, const d2d_rect_f_t *r, void *brush) {
  (void)r;
  (void)brush;
  ((d2d1_mock_rt_t *)self)->dispatched += 1;
}

static void WIN32_COM_CALL mock_rt_draw_rr(
    void *self, const d2d_rounded_rect_t *rr, void *brush, float sw,
    void *style) {
  (void)rr;
  (void)brush;
  (void)sw;
  (void)style;
  ((d2d1_mock_rt_t *)self)->dispatched += 1;
}

static void WIN32_COM_CALL mock_rt_fill_rr(
    void *self, const d2d_rounded_rect_t *rr, void *brush) {
  (void)rr;
  (void)brush;
  ((d2d1_mock_rt_t *)self)->dispatched += 1;
}

static void WIN32_COM_CALL mock_rt_draw_ellipse(
    void *self, const d2d_ellipse_t *el, void *brush, float sw, void *style) {
  (void)el;
  (void)brush;
  (void)sw;
  (void)style;
  ((d2d1_mock_rt_t *)self)->dispatched += 1;
}

static void WIN32_COM_CALL mock_rt_fill_ellipse(
    void *self, const d2d_ellipse_t *el, void *brush) {
  (void)el;
  (void)brush;
  ((d2d1_mock_rt_t *)self)->dispatched += 1;
}

static void WIN32_COM_CALL mock_rt_draw_geom(
    void *self, void *geom, void *brush, float sw, void *style) {
  (void)geom;
  (void)brush;
  (void)sw;
  (void)style;
  ((d2d1_mock_rt_t *)self)->dispatched += 1;
}

static void WIN32_COM_CALL mock_rt_fill_geom(
    void *self, void *geom, void *brush, void *ob) {
  (void)geom;
  (void)brush;
  (void)ob;
  ((d2d1_mock_rt_t *)self)->dispatched += 1;
}

static void WIN32_COM_CALL mock_rt_draw_bitmap(
    void *self, void *bmp, const d2d_rect_f_t *dst, float op, int32_t interp,
    const d2d_rect_f_t *src) {
  (void)bmp;
  (void)dst;
  (void)op;
  (void)interp;
  (void)src;
  ((d2d1_mock_rt_t *)self)->dispatched += 1;
}

static void WIN32_COM_CALL mock_rt_draw_text_layout(
    void *self, d2d_point_2f_t origin, void *layout, void *brush, int32_t opt) {
  (void)origin;
  (void)layout;
  (void)brush;
  (void)opt;
  ((d2d1_mock_rt_t *)self)->dispatched += 1;
}

static void WIN32_COM_CALL mock_rt_set_transform(
    void *self, const d2d_matrix_3x2_f_t *m) {
  (void)m;
  ((d2d1_mock_rt_t *)self)->dispatched += 1;
}

static void WIN32_COM_CALL mock_rt_push_layer(
    void *self, const d2d_layer_params_t *lp, void *layer) {
  (void)layer;
  d2d1_mock_rt_t *rt = (d2d1_mock_rt_t *)self;
  rt->dispatched += 1;
  rt->layers_balanced += 1;
  rt->last_opacity = lp->opacity;
}

static void WIN32_COM_CALL mock_rt_pop_layer(void *self) {
  d2d1_mock_rt_t *rt = (d2d1_mock_rt_t *)self;
  rt->dispatched += 1;
  rt->layers_balanced -= 1;
}

static void WIN32_COM_CALL mock_rt_push_clip(
    void *self, const d2d_rect_f_t *r, int32_t aa) {
  (void)r;
  (void)aa;
  d2d1_mock_rt_t *rt = (d2d1_mock_rt_t *)self;
  rt->dispatched += 1;
  rt->clips_balanced += 1;
}

static void WIN32_COM_CALL mock_rt_pop_clip(void *self) {
  d2d1_mock_rt_t *rt = (d2d1_mock_rt_t *)self;
  rt->dispatched += 1;
  rt->clips_balanced -= 1;
}

static void WIN32_COM_CALL mock_rt_clear(void *self, const d2d_color_f_t *c) {
  d2d1_mock_rt_t *rt = (d2d1_mock_rt_t *)self;
  rt->dispatched += 1;
  rt->last_clear = *c;
}

int32_t win32_d2d1_batch_self_test(
    moonbit_bytes_t buf, int32_t len, moonbit_bytes_t out_stats_16b) {
  void *vtbl[50];
  memset(vtbl, 0, sizeof(vtbl));
  vtbl[8] = (void *)mock_rt_create_brush;
  vtbl[15] = (void *)mock_rt_draw_line;
  vtbl[16] = (void *)mock_rt_draw_rect;
  vtbl[17] = (void *)mock_rt_fill_rect;
  vtbl[18] = (void *)mock_rt_draw_rr;
  vtbl[19] = (void *)mock_rt_fill_rr;
  vtbl[20] = (void *)mock_rt_draw_ellipse;
  vtbl[21] = (void *)mock_rt_fill_ellipse;
  vtbl[22] = (void *)mock_rt_draw_geom;
  vtbl[23] = (void *)mock_rt_fill_geom;
  vtbl[26] = (void *)mock_rt_draw_bitmap;
  vtbl[28] = (void *)mock_rt_draw_text_layout;
  vtbl[30] = (void *)mock_rt_set_transform;
  vtbl[40] = (void *)mock_rt_push_layer;
  vtbl[41] = (void *)mock_rt_pop_layer;
  vtbl[45] = (void *)mock_rt_push_clip;
  vtbl[46] = (void *)mock_rt_pop_clip;
  vtbl[47] = (void *)mock_rt_clear;

  if (out_stats_16b != NULL && Moonbit_array_length(out_stats_16b) < 16) {
    return -2;
  }

  int32_t valid = win32_d2d1_batch_validate(buf, len);
  if (valid < 0) {
    return valid;
  }

  d2d1_mock_rt_t rt;
  memset(&rt, 0, sizeof(rt));
  rt.vtbl = vtbl;
  g_mock_rt = &rt;

  int32_t hr = 0;
  int32_t exec_cnt =
      d2d1_replay_internal(&rt, (const uint8_t *)buf, len, NULL, &hr);
  g_mock_rt = NULL;

  if (out_stats_16b != NULL && Moonbit_array_length(out_stats_16b) >= 16) {
    int32_t stats[4] = {
        rt.dispatched, rt.set_color_calls, rt.created_brushes,
        rt.released_brushes};
    memcpy(out_stats_16b, stats, sizeof(stats));
  }
  if (hr < 0 || exec_cnt != valid || rt.dispatched != valid) {
    return -10;
  }
  if (rt.created_brushes != rt.released_brushes) {
    return -11;
  }
  if (rt.clips_balanced != 0 || rt.layers_balanced != 0) {
    return -12;
  }
  return rt.dispatched;
}
