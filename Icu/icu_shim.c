/*
 * Dynamic loader for Windows System32/icu.dll (Win10 1903+, build 18362+) with
 * split icuuc.dll / icuin.dll fallback on Win10 1703-1809.
 * Never links icuuc.lib statically so check-min-os.sh (floor 17763) and
 * cross-build (zig cc) stay 100% green.
 */
#include <moonbit.h>
#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>

static inline void icu_set_ec(int32_t *out_ec, int32_t val) {
  if (out_ec != NULL && Moonbit_array_length(out_ec) >= 1) {
    *out_ec = val;
  }
}

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>

#define ICU_UNAVAILABLE (-999)
#define ICU_ILLEGAL_ARGUMENT_ERROR 1
#define ICU_LAZY_MISSING ((void *)(uintptr_t)1)

static void *icu_resolve(void *volatile *slot, const char *name) {
  void *p = InterlockedCompareExchangePointer((PVOID volatile *)slot, NULL, NULL);
  if (p == NULL) {
    static const wchar_t *const dlls[] = {L"icu.dll", L"icuuc.dll", L"icuin.dll"};
    for (int i = 0; i < 3 && p == NULL; i++) {
      HMODULE h = GetModuleHandleW(dlls[i]);
      if (h == NULL) {
        h = LoadLibraryExW(dlls[i], NULL, LOAD_LIBRARY_SEARCH_SYSTEM32);
      }
      if (h != NULL) {
        p = (void *)GetProcAddress(h, name);
      }
    }
    if (p == NULL) {
      p = ICU_LAZY_MISSING;
    }
    InterlockedExchangePointer((PVOID volatile *)slot, p);
  }
  return p == ICU_LAZY_MISSING ? NULL : p;
}

static const char *icu_copy_cstr(
    const uint8_t *b, char *stack_buf, size_t stack_cap, char **heap_out) {
  *heap_out = NULL;
  if (b == NULL) {
    return "";
  }
  int32_t raw_len = (int32_t)Moonbit_array_length((moonbit_bytes_t)b);
  if (raw_len <= 0) {
    return "";
  }
  const uint8_t *nul = (const uint8_t *)memchr(b, 0, (size_t)raw_len);
  size_t len = (nul != NULL) ? (size_t)(nul - b) : (size_t)raw_len;
  if (len == 0) {
    return "";
  }
  if (len + 1u <= stack_cap) {
    memcpy(stack_buf, b, len);
    stack_buf[len] = '\0';
    return stack_buf;
  }
  char *copy = (char *)malloc(len + 1u);
  if (copy == NULL) {
    return NULL;
  }
  memcpy(copy, b, len);
  copy[len] = '\0';
  *heap_out = copy;
  return copy;
}

static int32_t icu_clamp_u16_cap(uint8_t *buf, int32_t cap_units) {
  if (cap_units <= 0 || buf == NULL) {
    return 0;
  }
  int32_t max_units = (int32_t)(Moonbit_array_length((moonbit_bytes_t)buf) / 2u);
  return cap_units > max_units ? max_units : cap_units;
}

typedef void *(*icu_ubrk_open_fn)(
    int32_t, const char *, const uint16_t *, int32_t, int32_t *);
typedef void (*icu_ubrk_close_fn)(void *);
typedef int32_t (*icu_ubrk_first_fn)(void *);
typedef int32_t (*icu_ubrk_next_fn)(void *);
typedef int32_t (*icu_ubrk_current_fn)(const void *);
typedef int32_t (*icu_ubrk_get_rule_status_fn)(void *);

typedef void *(*icu_unumf_open_skel_fn)(
    const uint16_t *, int32_t, const char *, int32_t *);
typedef void *(*icu_unumf_open_result_fn)(int32_t *);
typedef void (*icu_unumf_format_double_fn)(
    const void *, double, void *, int32_t *);
typedef void (*icu_unumf_format_int_fn)(
    const void *, int64_t, void *, int32_t *);
typedef int32_t (*icu_unumf_result_to_string_fn)(
    const void *, uint16_t *, int32_t, int32_t *);
typedef void (*icu_unumf_close_result_fn)(void *);
typedef void (*icu_unumf_close_fn)(void *);

typedef void *(*icu_udat_open_fn)(
    int32_t, int32_t, const char *, const uint16_t *, int32_t,
    const uint16_t *, int32_t, int32_t *);
typedef int32_t (*icu_udat_format_fn)(
    const void *, double, uint16_t *, int32_t, void *, int32_t *);
typedef void (*icu_udat_close_fn)(void *);

typedef void *(*icu_uplrules_open_type_fn)(const char *, int32_t, int32_t *);
typedef int32_t (*icu_uplrules_select_fn)(
    const void *, double, uint16_t *, int32_t, int32_t *);
typedef void (*icu_uplrules_close_fn)(void *);

typedef void *(*icu_ucol_open_fn)(const char *, int32_t *);
typedef int32_t (*icu_ucol_strcoll_fn)(
    const void *, const uint16_t *, int32_t, const uint16_t *, int32_t);
typedef void (*icu_ucol_close_fn)(void *);

static void *volatile s_ubrk_open = NULL;
static void *volatile s_ubrk_close = NULL;
static void *volatile s_ubrk_first = NULL;
static void *volatile s_ubrk_next = NULL;
static void *volatile s_ubrk_current = NULL;
static void *volatile s_ubrk_get_rule_status = NULL;

static void *volatile s_unumf_open_skel = NULL;
static void *volatile s_unumf_open_result = NULL;
static void *volatile s_unumf_format_double = NULL;
static void *volatile s_unumf_format_int = NULL;
static void *volatile s_unumf_result_to_string = NULL;
static void *volatile s_unumf_close_result = NULL;
static void *volatile s_unumf_close = NULL;

static void *volatile s_udat_open = NULL;
static void *volatile s_udat_format = NULL;
static void *volatile s_udat_close = NULL;

static void *volatile s_uplrules_open_type = NULL;
static void *volatile s_uplrules_select = NULL;
static void *volatile s_uplrules_close = NULL;

static void *volatile s_ucol_open = NULL;
static void *volatile s_ucol_strcoll = NULL;
static void *volatile s_ucol_close = NULL;

int32_t win32_icu_available(void) {
  return icu_resolve(&s_ubrk_open, "ubrk_open") != NULL ? 1 : 0;
}

uint64_t win32_icu_ubrk_open(
    int32_t type, const uint8_t *locale_cstr, uint64_t text_ptr,
    int32_t text_len, int32_t *out_ec) {
  icu_ubrk_open_fn fn = (icu_ubrk_open_fn)icu_resolve(&s_ubrk_open, "ubrk_open");
  if (fn == NULL) {
    icu_set_ec(out_ec, ICU_UNAVAILABLE);
    return 0;
  }
  char loc_stack[128];
  char *loc_heap = NULL;
  const char *loc = icu_copy_cstr(locale_cstr, loc_stack, sizeof(loc_stack), &loc_heap);
  if (loc == NULL) {
    icu_set_ec(out_ec, ICU_ILLEGAL_ARGUMENT_ERROR);
    return 0;
  }
  int32_t ec = 0;
  void *bi = fn(type, loc,
                (const uint16_t *)(uintptr_t)text_ptr, text_len, &ec);
  if (loc_heap != NULL) {
    free(loc_heap);
  }
  icu_set_ec(out_ec, ec);
  return (uint64_t)(uintptr_t)bi;
}

int32_t win32_icu_ubrk_first(uint64_t bi) {
  icu_ubrk_first_fn fn = (icu_ubrk_first_fn)icu_resolve(&s_ubrk_first, "ubrk_first");
  return (fn != NULL && bi != 0) ? fn((void *)(uintptr_t)bi) : -1;
}

int32_t win32_icu_ubrk_next(uint64_t bi) {
  icu_ubrk_next_fn fn = (icu_ubrk_next_fn)icu_resolve(&s_ubrk_next, "ubrk_next");
  return (fn != NULL && bi != 0) ? fn((void *)(uintptr_t)bi) : -1;
}

int32_t win32_icu_ubrk_current(uint64_t bi) {
  icu_ubrk_current_fn fn = (icu_ubrk_current_fn)icu_resolve(&s_ubrk_current, "ubrk_current");
  return (fn != NULL && bi != 0) ? fn((const void *)(uintptr_t)bi) : -1;
}

int32_t win32_icu_ubrk_get_rule_status(uint64_t bi) {
  icu_ubrk_get_rule_status_fn fn = (icu_ubrk_get_rule_status_fn)icu_resolve(
      &s_ubrk_get_rule_status, "ubrk_getRuleStatus");
  return (fn != NULL && bi != 0) ? fn((void *)(uintptr_t)bi) : 0;
}

void win32_icu_ubrk_close(uint64_t bi) {
  icu_ubrk_close_fn fn = (icu_ubrk_close_fn)icu_resolve(&s_ubrk_close, "ubrk_close");
  if (fn != NULL && bi != 0) {
    fn((void *)(uintptr_t)bi);
  }
}

uint64_t win32_icu_unumf_open_skel(
    moonbit_string_t skel, const uint8_t *locale_cstr, int32_t *out_ec) {
  icu_unumf_open_skel_fn fn = (icu_unumf_open_skel_fn)icu_resolve(
      &s_unumf_open_skel, "unumf_openForSkeletonAndLocale");
  if (fn == NULL) {
    icu_set_ec(out_ec, ICU_UNAVAILABLE);
    return 0;
  }
  char loc_stack[128];
  char *loc_heap = NULL;
  const char *loc = icu_copy_cstr(locale_cstr, loc_stack, sizeof(loc_stack), &loc_heap);
  if (loc == NULL) {
    icu_set_ec(out_ec, ICU_ILLEGAL_ARGUMENT_ERROR);
    return 0;
  }
  int32_t ec = 0;
  int32_t slen = skel ? (int32_t)Moonbit_array_length(skel) : 0;
  void *fmt = fn((const uint16_t *)skel, slen, loc, &ec);
  if (loc_heap != NULL) {
    free(loc_heap);
  }
  icu_set_ec(out_ec, ec);
  return (uint64_t)(uintptr_t)fmt;
}

uint64_t win32_icu_unumf_open_result(int32_t *out_ec) {
  icu_unumf_open_result_fn fn = (icu_unumf_open_result_fn)icu_resolve(
      &s_unumf_open_result, "unumf_openResult");
  if (fn == NULL) {
    icu_set_ec(out_ec, ICU_UNAVAILABLE);
    return 0;
  }
  int32_t ec = 0;
  void *res = fn(&ec);
  icu_set_ec(out_ec, ec);
  return (uint64_t)(uintptr_t)res;
}

void win32_icu_unumf_format_double(
    uint64_t fmt, double value, uint64_t res, int32_t *out_ec) {
  icu_unumf_format_double_fn fn = (icu_unumf_format_double_fn)icu_resolve(
      &s_unumf_format_double, "unumf_formatDouble");
  if (fn == NULL || fmt == 0 || res == 0) {
    icu_set_ec(out_ec, ICU_UNAVAILABLE);
    return;
  }
  int32_t ec = 0;
  fn((const void *)(uintptr_t)fmt, value, (void *)(uintptr_t)res, &ec);
  icu_set_ec(out_ec, ec);
}

void win32_icu_unumf_format_int(
    uint64_t fmt, int64_t value, uint64_t res, int32_t *out_ec) {
  icu_unumf_format_int_fn fn = (icu_unumf_format_int_fn)icu_resolve(
      &s_unumf_format_int, "unumf_formatInt");
  if (fn == NULL || fmt == 0 || res == 0) {
    icu_set_ec(out_ec, ICU_UNAVAILABLE);
    return;
  }
  int32_t ec = 0;
  fn((const void *)(uintptr_t)fmt, value, (void *)(uintptr_t)res, &ec);
  icu_set_ec(out_ec, ec);
}

int32_t win32_icu_unumf_result_to_string(
    uint64_t res, uint8_t *buf, int32_t cap_units, int32_t *out_ec) {
  icu_unumf_result_to_string_fn fn = (icu_unumf_result_to_string_fn)icu_resolve(
      &s_unumf_result_to_string, "unumf_resultToString");
  if (fn == NULL || res == 0) {
    icu_set_ec(out_ec, ICU_UNAVAILABLE);
    return 0;
  }
  if (cap_units < 0) {
    icu_set_ec(out_ec, ICU_ILLEGAL_ARGUMENT_ERROR);
    return 0;
  }
  int32_t eff_cap = icu_clamp_u16_cap(buf, cap_units);
  uint16_t *dst = eff_cap > 0 ? (uint16_t *)buf : NULL;
  int32_t ec = 0;
  int32_t n = fn((const void *)(uintptr_t)res, dst, eff_cap, &ec);
  icu_set_ec(out_ec, ec);
  return n;
}

void win32_icu_unumf_close_result(uint64_t res) {
  icu_unumf_close_result_fn fn = (icu_unumf_close_result_fn)icu_resolve(
      &s_unumf_close_result, "unumf_closeResult");
  if (fn != NULL && res != 0) {
    fn((void *)(uintptr_t)res);
  }
}

void win32_icu_unumf_close(uint64_t fmt) {
  icu_unumf_close_fn fn = (icu_unumf_close_fn)icu_resolve(
      &s_unumf_close, "unumf_close");
  if (fn != NULL && fmt != 0) {
    fn((void *)(uintptr_t)fmt);
  }
}

uint64_t win32_icu_udat_open(
    int32_t time_style, int32_t date_style, const uint8_t *locale_cstr,
    moonbit_string_t tz, moonbit_string_t pattern, int32_t *out_ec) {
  icu_udat_open_fn fn = (icu_udat_open_fn)icu_resolve(&s_udat_open, "udat_open");
  if (fn == NULL) {
    icu_set_ec(out_ec, ICU_UNAVAILABLE);
    return 0;
  }
  char loc_stack[128];
  char *loc_heap = NULL;
  const char *loc = icu_copy_cstr(locale_cstr, loc_stack, sizeof(loc_stack), &loc_heap);
  if (loc == NULL) {
    icu_set_ec(out_ec, ICU_ILLEGAL_ARGUMENT_ERROR);
    return 0;
  }
  int32_t ec = 0;
  int32_t tz_len = tz ? (int32_t)Moonbit_array_length(tz) : 0;
  int32_t pat_len = pattern ? (int32_t)Moonbit_array_length(pattern) : 0;
  const uint16_t *tz_ptr = tz_len > 0 ? (const uint16_t *)tz : NULL;
  const uint16_t *pat_ptr = pat_len > 0 ? (const uint16_t *)pattern : NULL;
  void *fmt = fn(time_style, date_style, loc,
                 tz_ptr, tz_len, pat_ptr, pat_len, &ec);
  if (loc_heap != NULL) {
    free(loc_heap);
  }
  icu_set_ec(out_ec, ec);
  return (uint64_t)(uintptr_t)fmt;
}

int32_t win32_icu_udat_format(
    uint64_t fmt, double date_ms, uint8_t *buf, int32_t cap_units,
    int32_t *out_ec) {
  icu_udat_format_fn fn = (icu_udat_format_fn)icu_resolve(
      &s_udat_format, "udat_format");
  if (fn == NULL || fmt == 0) {
    icu_set_ec(out_ec, ICU_UNAVAILABLE);
    return 0;
  }
  if (cap_units < 0) {
    icu_set_ec(out_ec, ICU_ILLEGAL_ARGUMENT_ERROR);
    return 0;
  }
  int32_t eff_cap = icu_clamp_u16_cap(buf, cap_units);
  uint16_t *dst = eff_cap > 0 ? (uint16_t *)buf : NULL;
  int32_t ec = 0;
  int32_t n = fn((const void *)(uintptr_t)fmt, date_ms, dst,
                 eff_cap, NULL, &ec);
  icu_set_ec(out_ec, ec);
  return n;
}

void win32_icu_udat_close(uint64_t fmt) {
  icu_udat_close_fn fn = (icu_udat_close_fn)icu_resolve(
      &s_udat_close, "udat_close");
  if (fn != NULL && fmt != 0) {
    fn((void *)(uintptr_t)fmt);
  }
}

uint64_t win32_icu_uplrules_open_type(
    const uint8_t *locale_cstr, int32_t plural_type, int32_t *out_ec) {
  icu_uplrules_open_type_fn fn = (icu_uplrules_open_type_fn)icu_resolve(
      &s_uplrules_open_type, "uplrules_openForType");
  if (fn == NULL) {
    icu_set_ec(out_ec, ICU_UNAVAILABLE);
    return 0;
  }
  char loc_stack[128];
  char *loc_heap = NULL;
  const char *loc = icu_copy_cstr(locale_cstr, loc_stack, sizeof(loc_stack), &loc_heap);
  if (loc == NULL) {
    icu_set_ec(out_ec, ICU_ILLEGAL_ARGUMENT_ERROR);
    return 0;
  }
  int32_t ec = 0;
  void *r = fn(loc, plural_type, &ec);
  if (loc_heap != NULL) {
    free(loc_heap);
  }
  icu_set_ec(out_ec, ec);
  return (uint64_t)(uintptr_t)r;
}

int32_t win32_icu_uplrules_select(
    uint64_t rules, double num, uint8_t *buf, int32_t cap_units,
    int32_t *out_ec) {
  icu_uplrules_select_fn fn = (icu_uplrules_select_fn)icu_resolve(
      &s_uplrules_select, "uplrules_select");
  if (fn == NULL || rules == 0) {
    icu_set_ec(out_ec, ICU_UNAVAILABLE);
    return 0;
  }
  if (cap_units < 0) {
    icu_set_ec(out_ec, ICU_ILLEGAL_ARGUMENT_ERROR);
    return 0;
  }
  int32_t eff_cap = icu_clamp_u16_cap(buf, cap_units);
  uint16_t *dst = eff_cap > 0 ? (uint16_t *)buf : NULL;
  int32_t ec = 0;
  int32_t n = fn((const void *)(uintptr_t)rules, num, dst,
                 eff_cap, &ec);
  icu_set_ec(out_ec, ec);
  return n;
}

void win32_icu_uplrules_close(uint64_t rules) {
  icu_uplrules_close_fn fn = (icu_uplrules_close_fn)icu_resolve(
      &s_uplrules_close, "uplrules_close");
  if (fn != NULL && rules != 0) {
    fn((void *)(uintptr_t)rules);
  }
}

uint64_t win32_icu_ucol_open(const uint8_t *locale_cstr, int32_t *out_ec) {
  icu_ucol_open_fn fn = (icu_ucol_open_fn)icu_resolve(&s_ucol_open, "ucol_open");
  if (fn == NULL) {
    icu_set_ec(out_ec, ICU_UNAVAILABLE);
    return 0;
  }
  char loc_stack[128];
  char *loc_heap = NULL;
  const char *loc = icu_copy_cstr(locale_cstr, loc_stack, sizeof(loc_stack), &loc_heap);
  if (loc == NULL) {
    icu_set_ec(out_ec, ICU_ILLEGAL_ARGUMENT_ERROR);
    return 0;
  }
  int32_t ec = 0;
  void *coll = fn(loc, &ec);
  if (loc_heap != NULL) {
    free(loc_heap);
  }
  icu_set_ec(out_ec, ec);
  return (uint64_t)(uintptr_t)coll;
}

int32_t win32_icu_ucol_strcoll(
    uint64_t coll, moonbit_string_t a, moonbit_string_t b) {
  icu_ucol_strcoll_fn fn = (icu_ucol_strcoll_fn)icu_resolve(
      &s_ucol_strcoll, "ucol_strcoll");
  if (fn == NULL || coll == 0) {
    return 0;
  }
  int32_t alen = a ? (int32_t)Moonbit_array_length(a) : 0;
  int32_t blen = b ? (int32_t)Moonbit_array_length(b) : 0;
  return fn((const void *)(uintptr_t)coll,
            (const uint16_t *)a, alen, (const uint16_t *)b, blen);
}

void win32_icu_ucol_close(uint64_t coll) {
  icu_ucol_close_fn fn = (icu_ucol_close_fn)icu_resolve(&s_ucol_close, "ucol_close");
  if (fn != NULL && coll != 0) {
    fn((void *)(uintptr_t)coll);
  }
}

#else

#define ICU_UNAVAILABLE (-999)

int32_t win32_icu_available(void) { return 0; }
uint64_t win32_icu_ubrk_open(
    int32_t type, const uint8_t *locale_cstr, uint64_t text_ptr,
    int32_t text_len, int32_t *out_ec) {
  (void)type; (void)locale_cstr; (void)text_ptr; (void)text_len;
  icu_set_ec(out_ec, ICU_UNAVAILABLE);
  return 0;
}
int32_t win32_icu_ubrk_first(uint64_t bi) { (void)bi; return -1; }
int32_t win32_icu_ubrk_next(uint64_t bi) { (void)bi; return -1; }
int32_t win32_icu_ubrk_current(uint64_t bi) { (void)bi; return -1; }
int32_t win32_icu_ubrk_get_rule_status(uint64_t bi) { (void)bi; return 0; }
void win32_icu_ubrk_close(uint64_t bi) { (void)bi; }

uint64_t win32_icu_unumf_open_skel(
    moonbit_string_t skel, const uint8_t *locale_cstr, int32_t *out_ec) {
  (void)skel; (void)locale_cstr;
  icu_set_ec(out_ec, ICU_UNAVAILABLE);
  return 0;
}
uint64_t win32_icu_unumf_open_result(int32_t *out_ec) {
  icu_set_ec(out_ec, ICU_UNAVAILABLE);
  return 0;
}
void win32_icu_unumf_format_double(
    uint64_t fmt, double value, uint64_t res, int32_t *out_ec) {
  (void)fmt; (void)value; (void)res;
  icu_set_ec(out_ec, ICU_UNAVAILABLE);
}
void win32_icu_unumf_format_int(
    uint64_t fmt, int64_t value, uint64_t res, int32_t *out_ec) {
  (void)fmt; (void)value; (void)res;
  icu_set_ec(out_ec, ICU_UNAVAILABLE);
}
int32_t win32_icu_unumf_result_to_string(
    uint64_t res, uint8_t *buf, int32_t cap_units, int32_t *out_ec) {
  (void)res; (void)buf; (void)cap_units;
  icu_set_ec(out_ec, ICU_UNAVAILABLE);
  return 0;
}
void win32_icu_unumf_close_result(uint64_t res) { (void)res; }
void win32_icu_unumf_close(uint64_t fmt) { (void)fmt; }

uint64_t win32_icu_udat_open(
    int32_t time_style, int32_t date_style, const uint8_t *locale_cstr,
    moonbit_string_t tz, moonbit_string_t pattern, int32_t *out_ec) {
  (void)time_style; (void)date_style; (void)locale_cstr; (void)tz; (void)pattern;
  icu_set_ec(out_ec, ICU_UNAVAILABLE);
  return 0;
}
int32_t win32_icu_udat_format(
    uint64_t fmt, double date_ms, uint8_t *buf, int32_t cap_units,
    int32_t *out_ec) {
  (void)fmt; (void)date_ms; (void)buf; (void)cap_units;
  icu_set_ec(out_ec, ICU_UNAVAILABLE);
  return 0;
}
void win32_icu_udat_close(uint64_t fmt) { (void)fmt; }

uint64_t win32_icu_uplrules_open_type(
    const uint8_t *locale_cstr, int32_t plural_type, int32_t *out_ec) {
  (void)locale_cstr; (void)plural_type;
  icu_set_ec(out_ec, ICU_UNAVAILABLE);
  return 0;
}
int32_t win32_icu_uplrules_select(
    uint64_t rules, double num, uint8_t *buf, int32_t cap_units,
    int32_t *out_ec) {
  (void)rules; (void)num; (void)buf; (void)cap_units;
  icu_set_ec(out_ec, ICU_UNAVAILABLE);
  return 0;
}
void win32_icu_uplrules_close(uint64_t rules) { (void)rules; }

uint64_t win32_icu_ucol_open(
    const uint8_t *locale_cstr, int32_t *out_ec) {
  (void)locale_cstr;
  icu_set_ec(out_ec, ICU_UNAVAILABLE);
  return 0;
}
int32_t win32_icu_ucol_strcoll(
    uint64_t coll, moonbit_string_t a, moonbit_string_t b) {
  (void)coll; (void)a; (void)b;
  return 0;
}
void win32_icu_ucol_close(uint64_t coll) { (void)coll; }

#endif
