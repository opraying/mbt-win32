/*
 * Win32Tools native helpers — FS + Windows.Win32.winmd → JSON IR.
 * Style mirrors Objc2Tools/clang_ir.c: C extracts, MoonBit emits.
 */
#include <moonbit.h>
#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>

#ifdef _WIN32
#include <direct.h>
#define opendir_SKIP 1
#else
#include <dirent.h>
#include <unistd.h>
#endif

/* ---------- string bridge (from objc2 clang_ir.c) ---------- */

static char *mbt_string_to_utf8(moonbit_string_t s, size_t *len_out) {
  int32_t n = s ? (int32_t)Moonbit_array_length(s) : 0;
  size_t cap = (size_t)n * 3u + 1u;
  char *out = (char *)malloc(cap);
  size_t o = 0;
  int32_t i;
  if (!out) return NULL;
  for (i = 0; i < n; i++) {
    uint32_t cp = s[i];
    if (cp >= 0xD800u && cp <= 0xDBFFu && i + 1 < n) {
      uint32_t lo = s[i + 1];
      if (lo >= 0xDC00u && lo <= 0xDFFFu) {
        cp = 0x10000u + ((cp - 0xD800u) << 10) + (lo - 0xDC00u);
        i++;
      }
    }
    if (cp < 0x80u) out[o++] = (char)cp;
    else if (cp < 0x800u) {
      out[o++] = (char)(0xC0u | (cp >> 6));
      out[o++] = (char)(0x80u | (cp & 0x3Fu));
    } else if (cp < 0x10000u) {
      out[o++] = (char)(0xE0u | (cp >> 12));
      out[o++] = (char)(0x80u | ((cp >> 6) & 0x3Fu));
      out[o++] = (char)(0x80u | (cp & 0x3Fu));
    } else {
      out[o++] = (char)(0xF0u | (cp >> 18));
      out[o++] = (char)(0x80u | ((cp >> 12) & 0x3Fu));
      out[o++] = (char)(0x80u | ((cp >> 6) & 0x3Fu));
      out[o++] = (char)(0x80u | (cp & 0x3Fu));
    }
  }
  out[o] = 0;
  if (len_out) *len_out = o;
  return out;
}

static moonbit_string_t utf8_to_mbt_string(const char *s, size_t n) {
  int32_t units = 0;
  size_t i = 0;
  moonbit_string_t out;
  int32_t j = 0;
  while (i < n) {
    unsigned char c = (unsigned char)s[i];
    if (c < 0x80) { units++; i++; }
    else if ((c & 0xE0) == 0xC0) { units++; i += 2; }
    else if ((c & 0xF0) == 0xE0) { units++; i += 3; }
    else if ((c & 0xF8) == 0xF0) { units += 2; i += 4; }
    else { units++; i++; }
  }
  out = moonbit_make_string_raw(units);
  i = 0;
  while (i < n && j < units) {
    unsigned char c = (unsigned char)s[i];
    uint32_t cp;
    if (c < 0x80) { cp = c; i++; }
    else if ((c & 0xE0) == 0xC0 && i + 1 < n) {
      cp = ((uint32_t)(c & 0x1F) << 6) | ((unsigned char)s[i + 1] & 0x3Fu);
      i += 2;
    } else if ((c & 0xF0) == 0xE0 && i + 2 < n) {
      cp = ((uint32_t)(c & 0x0F) << 12) |
           ((uint32_t)((unsigned char)s[i + 1] & 0x3F) << 6) |
           ((unsigned char)s[i + 2] & 0x3Fu);
      i += 3;
    } else if ((c & 0xF8) == 0xF0 && i + 3 < n) {
      cp = ((uint32_t)(c & 0x07) << 18) |
           ((uint32_t)((unsigned char)s[i + 1] & 0x3F) << 12) |
           ((uint32_t)((unsigned char)s[i + 2] & 0x3F) << 6) |
           ((unsigned char)s[i + 3] & 0x3Fu);
      i += 4;
      if (cp >= 0x10000u) {
        cp -= 0x10000u;
        out[j++] = (uint16_t)(0xD800u + (cp >> 10));
        out[j++] = (uint16_t)(0xDC00u + (cp & 0x3FFu));
        continue;
      }
    } else { cp = 0xFF; i++; }
    out[j++] = (uint16_t)cp;
  }
  return out;
}

static char *read_file(const char *path, size_t *n_out) {
  FILE *f = fopen(path, "rb");
  long n;
  char *buf;
  if (!f) return NULL;
  if (fseek(f, 0, SEEK_END) != 0) { fclose(f); return NULL; }
  n = ftell(f);
  if (n < 0) { fclose(f); return NULL; }
  rewind(f);
  buf = (char *)malloc((size_t)n + 1);
  if (!buf) { fclose(f); return NULL; }
  if (fread(buf, 1, (size_t)n, f) != (size_t)n) { free(buf); fclose(f); return NULL; }
  fclose(f);
  buf[n] = 0;
  if (n_out) *n_out = (size_t)n;
  return buf;
}

/* ---------- FS exports ---------- */

MOONBIT_FFI_EXPORT
moonbit_string_t win32_read_utf8_file(moonbit_string_t path) {
  char *fname = mbt_string_to_utf8(path, NULL);
  size_t n = 0;
  char *buf;
  moonbit_string_t result;
  if (!fname) return utf8_to_mbt_string("", 0);
  buf = read_file(fname, &n);
  free(fname);
  if (!buf) return utf8_to_mbt_string("", 0);
  result = utf8_to_mbt_string(buf, n);
  free(buf);
  return result;
}

MOONBIT_FFI_EXPORT
int32_t win32_write_utf8_file(moonbit_string_t path, moonbit_string_t contents) {
  char *fname = mbt_string_to_utf8(path, NULL);
  size_t n = 0;
  char *data = mbt_string_to_utf8(contents, &n);
  FILE *f;
  if (!fname || !data) { free(fname); free(data); return 1; }
  {
    size_t cur_n = 0;
    char *cur = read_file(fname, &cur_n);
    if (cur) {
      int same = (cur_n == n && (n == 0 || memcmp(cur, data, n) == 0));
      free(cur);
      if (same) { free(fname); free(data); return 0; }
    }
  }
  f = fopen(fname, "wb");
  if (!f) { free(fname); free(data); return 2; }
  if (n && fwrite(data, 1, n, f) != n) { fclose(f); free(fname); free(data); return 3; }
  fclose(f); free(fname); free(data);
  return 0;
}

MOONBIT_FFI_EXPORT
int32_t win32_mkdir_p(moonbit_string_t path) {
  char *fname = mbt_string_to_utf8(path, NULL);
  char *buf, *p;
  if (!fname || !fname[0]) { free(fname); return 1; }
  buf = strdup(fname); free(fname);
  if (!buf) return 2;
  for (p = buf + 1; *p; p++) {
    if (*p == '/' || *p == '\\') {
      char save = *p; *p = 0;
#ifdef _WIN32
      _mkdir(buf);
#else
      mkdir(buf, 0755);
#endif
      *p = save;
    }
  }
#ifdef _WIN32
  _mkdir(buf);
#else
  mkdir(buf, 0755);
#endif
  free(buf);
  return 0;
}

MOONBIT_FFI_EXPORT
int32_t win32_symlink_or_copy(moonbit_string_t link_path, moonbit_string_t target_rel) {
  char *lp = mbt_string_to_utf8(link_path, NULL);
  char *tp = mbt_string_to_utf8(target_rel, NULL);
  int rc = 0;
  if (!lp || !tp) { free(lp); free(tp); return 1; }
#ifdef _WIN32
  {
    char resolved[4096];
    char *slash = strrchr(lp, '\\');
    char *slash2 = strrchr(lp, '/');
    if (slash2 && (!slash || slash2 > slash)) slash = slash2;
    if (!slash) rc = 6;
    else {
      size_t dlen = (size_t)(slash - lp);
      size_t n = 0; char *data;
      if (dlen + 1 + strlen(tp) >= sizeof(resolved)) rc = 2;
      else {
        memcpy(resolved, lp, dlen);
        resolved[dlen] = '/';
        memcpy(resolved + dlen + 1, tp, strlen(tp) + 1);
        data = read_file(resolved, &n);
        if (!data) data = read_file(tp, &n);
        if (!data) rc = 3;
        else {
          FILE *out = fopen(lp, "wb");
          if (!out) rc = 4;
          else {
            if (n && fwrite(data, 1, n, out) != n) rc = 5;
            fclose(out);
          }
          free(data);
        }
      }
    }
  }
#else
  unlink(lp);
  if (symlink(tp, lp) != 0) rc = 4;
#endif
  free(lp); free(tp);
  return rc;
}

MOONBIT_FFI_EXPORT
int32_t win32_file_exists(moonbit_string_t path) {
  char *fname = mbt_string_to_utf8(path, NULL);
  struct stat st;
  int32_t ok;
  if (!fname || !fname[0]) { free(fname); return 0; }
  ok = (stat(fname, &st) == 0 && S_ISREG(st.st_mode)) ? 1 : 0;
  free(fname);
  return ok;
}

#ifndef _WIN32
static int cmp_cstr(const void *a, const void *b) {
  return strcmp(*(char *const *)a, *(char *const *)b);
}

static int skip_dir(const char *name) {
  return name[0] == '.' || strcmp(name, "generated") == 0 ||
         strcmp(name, "metadata") == 0 || strcmp(name, "scripts") == 0 ||
         strcmp(name, "examples") == 0 || strcmp(name, "spikes") == 0 ||
         strcmp(name, "_build") == 0 || strcmp(name, "_cache") == 0 ||
         strcmp(name, "Win32Tools") == 0 || strcmp(name, "Win32Runtime") == 0;
}
#endif

MOONBIT_FFI_EXPORT
moonbit_string_t win32_list_translation_configs(void) {
#ifdef _WIN32
  /* Minimal: return Sysinfoapi if present. Expand later with FindFirstFile. */
  struct stat st;
  if (stat("Sysinfoapi/translation-config.toml", &st) == 0)
    return utf8_to_mbt_string("Sysinfoapi/translation-config.toml", 34);
  return utf8_to_mbt_string("", 0);
#else
  DIR *d = opendir(".");
  char *paths[512];
  int n = 0, i;
  struct dirent *ent;
  size_t total = 0;
  char *buf; size_t o = 0;
  if (!d) return utf8_to_mbt_string("", 0);
  while ((ent = readdir(d)) != NULL) {
    char cfg[512];
    struct stat st;
    if (skip_dir(ent->d_name)) continue;
    if (snprintf(cfg, sizeof cfg, "%s/translation-config.toml", ent->d_name) >= (int)sizeof cfg)
      continue;
    if (stat(cfg, &st) != 0 || !S_ISREG(st.st_mode) || n >= 512) continue;
    paths[n] = strdup(cfg);
    if (paths[n]) { total += strlen(paths[n]) + 1; n++; }
  }
  closedir(d);
  qsort(paths, (size_t)n, sizeof(char *), cmp_cstr);
  buf = (char *)malloc(total + 1);
  if (!buf) {
    for (i = 0; i < n; i++) free(paths[i]);
    return utf8_to_mbt_string("", 0);
  }
  for (i = 0; i < n; i++) {
    size_t L = strlen(paths[i]);
    if (i) buf[o++] = '\n';
    memcpy(buf + o, paths[i], L); o += L;
    free(paths[i]);
  }
  buf[o] = 0;
  {
    moonbit_string_t r = utf8_to_mbt_string(buf, o);
    free(buf);
    return r;
  }
#endif
}

/* ---------- winmd reader ---------- */

typedef struct {
  const uint8_t *data;
  size_t len;
} Bytes;

typedef struct {
  Bytes file;
  const uint8_t *strings; uint32_t strings_sz;
  const uint8_t *blob; uint32_t blob_sz;
  uint8_t heap_sizes;
  uint64_t valid;
  uint32_t rows[64];
  const uint8_t *tdata[64];
  uint32_t rsz[64];
} Winmd;

enum {
  T_Module=0, T_TypeRef=1, T_TypeDef=2, T_Field=4, T_MethodDef=6, T_Param=8,
  T_InterfaceImpl=9, T_MemberRef=10, T_Constant=11, T_CustomAttribute=12,
  T_ClassLayout=15, T_FieldLayout=16, T_ModuleRef=26, T_ImplMap=28,
  T_Assembly=32, T_AssemblyRef=35, T_NestedClass=41
};

static uint32_t ru16(const uint8_t *p) { return p[0] | ((uint32_t)p[1] << 8); }
static uint32_t ru32(const uint8_t *p) {
  return p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
}
static int has_t(const Winmd *w, int t) { return (w->valid >> t) & 1ull; }
static uint32_t rows(const Winmd *w, int t) { return has_t(w, t) ? w->rows[t] : 0; }
static uint32_t ssz(const Winmd *w) { return (w->heap_sizes & 1) ? 4u : 2u; }
static uint32_t gsz(const Winmd *w) { return (w->heap_sizes & 2) ? 4u : 2u; }
static uint32_t bsz(const Winmd *w) { return (w->heap_sizes & 4) ? 4u : 2u; }
static uint32_t ridx(const uint8_t *p, uint32_t sz) { return sz == 4 ? ru32(p) : ru16(p); }
static uint32_t coded_sz(uint32_t max_rows, int tag_bits) {
  return ((max_rows << tag_bits) < (1u << 16)) ? 2u : 4u;
}
static uint32_t max3(uint32_t a, uint32_t b, uint32_t c) {
  uint32_t m = a > b ? a : b; return m > c ? m : c;
}
static uint32_t max2(uint32_t a, uint32_t b) { return a > b ? a : b; }

static const uint8_t *rva_ptr(const Bytes *file, uint32_t rva) {
  uint32_t e_lfanew, nsec, opt, i;
  const uint8_t *coff, *sec;
  if (file->len < 0x40) return NULL;
  e_lfanew = ru32(file->data + 0x3c);
  if ((size_t)e_lfanew + 24 >= file->len) return NULL;
  coff = file->data + e_lfanew;
  if (memcmp(coff, "PE\0\0", 4) != 0) return NULL;
  nsec = ru16(coff + 6);
  opt = ru16(coff + 20);
  sec = coff + 24 + opt;
  for (i = 0; i < nsec; i++) {
    const uint8_t *s = sec + (size_t)i * 40;
    uint32_t va = ru32(s + 12), vsz = ru32(s + 8), raw = ru32(s + 20), rsz = ru32(s + 16);
    uint32_t span = vsz > rsz ? vsz : rsz;
    if (rva >= va && rva < va + span) {
      uint32_t off = raw + (rva - va);
      if (off >= file->len) return NULL;
      return file->data + off;
    }
  }
  return NULL;
}

static int winmd_open(Bytes file, Winmd *w) {
  uint32_t e_lfanew, opt, magic, dd, cli_rva, meta_rva, ver_len, i, present;
  uint16_t nstreams;
  const uint8_t *coff, *opt_hdr, *cli, *meta, *p, *t, *rc, *cur;
  memset(w, 0, sizeof(*w));
  w->file = file;
  if (file.len < 0x40) return -1;
  e_lfanew = ru32(file.data + 0x3c);
  coff = file.data + e_lfanew;
  opt = ru16(coff + 20);
  opt_hdr = coff + 24;
  magic = ru16(opt_hdr);
  dd = (magic == 0x20b) ? 112u : 96u;
  cli_rva = ru32(opt_hdr + dd + 14 * 8);
  cli = rva_ptr(&file, cli_rva);
  if (!cli) return -1;
  meta_rva = ru32(cli + 8);
  meta = rva_ptr(&file, meta_rva);
  if (!meta || ru32(meta) != 0x424A5342) return -1;
  ver_len = ru32(meta + 12);
  p = meta + 16 + ver_len + 2;
  nstreams = (uint16_t)ru16(p); p += 2;
  for (i = 0; i < nstreams; i++) {
    uint32_t off = ru32(p), sz = ru32(p + 4);
    const char *name = (const char *)(p + 8);
    size_t nlen = (strlen(name) + 1 + 3) & ~(size_t)3;
    if (strcmp(name, "#~") == 0 || strcmp(name, "#-") == 0) {
      t = meta + off; /* stash below */
      w->valid = 0; /* placeholder */
      /* store tables base temporarily in tdata[63] */
      w->tdata[63] = meta + off;
      w->rows[63] = sz;
    } else if (strcmp(name, "#Strings") == 0) {
      w->strings = meta + off; w->strings_sz = sz;
    } else if (strcmp(name, "#Blob") == 0) {
      w->blob = meta + off; w->blob_sz = sz;
    }
    p += 8 + nlen;
  }
  if (!w->tdata[63] || !w->strings || !w->blob) return -1;
  t = w->tdata[63];
  w->heap_sizes = t[6];
  w->valid = (uint64_t)ru32(t + 8) | ((uint64_t)ru32(t + 12) << 32);
  rc = t + 24;
  present = 0;
  for (i = 0; i < 64; i++) {
    if ((w->valid >> i) & 1ull) {
      w->rows[i] = ru32(rc + (size_t)present * 4);
      present++;
    }
  }
  /* coded index sizes for this winmd */
  {
    uint32_t typedef_or_ref = coded_sz(max3(rows(w, T_TypeDef), rows(w, T_TypeRef), 0), 2);
    uint32_t resolution_scope = coded_sz(
        max3(max2(rows(w, T_Module), rows(w, T_ModuleRef)), rows(w, T_AssemblyRef), rows(w, T_TypeRef)), 2);
    uint32_t member_forwarded = coded_sz(max2(rows(w, T_Field), rows(w, T_MethodDef)), 1);
    uint32_t has_constant = coded_sz(max3(rows(w, T_Field), rows(w, T_Param), 0), 2);
    uint32_t member_ref_parent = coded_sz(
        max3(max2(rows(w, T_TypeDef), rows(w, T_TypeRef)),
             max2(rows(w, T_ModuleRef), rows(w, T_MethodDef)), 0), 3);
    /* HasCustomAttribute: 5 tag bits — take max among present candidates */
    uint32_t hca_max = max3(rows(w, T_MethodDef), rows(w, T_Field), rows(w, T_TypeRef));
    hca_max = max3(hca_max, rows(w, T_TypeDef), rows(w, T_Param));
    hca_max = max3(hca_max, rows(w, T_Module), rows(w, T_ModuleRef));
    hca_max = max3(hca_max, rows(w, T_Assembly), rows(w, T_AssemblyRef));
    hca_max = max3(hca_max, rows(w, T_InterfaceImpl), rows(w, T_MemberRef));
    hca_max = max2(hca_max, rows(w, T_Constant));
    {
      uint32_t has_ca = coded_sz(hca_max, 5);
      uint32_t ca_type = coded_sz(max2(rows(w, T_MethodDef), rows(w, T_MemberRef)), 3);
      uint32_t S = ssz(w), B = bsz(w), G = gsz(w);

      w->rsz[T_Module] = 2 + S + G + G + G;
      w->rsz[T_TypeRef] = resolution_scope + S + S;
      w->rsz[T_TypeDef] = 4 + S + S + typedef_or_ref +
                          coded_sz(rows(w, T_Field), 0) + coded_sz(rows(w, T_MethodDef), 0);
      /* simple indexes into Field/Method lists use 2/4 based on row count alone */
      w->rsz[T_TypeDef] = 4 + S + S + typedef_or_ref +
                          (rows(w, T_Field) < (1u << 16) ? 2u : 4u) +
                          (rows(w, T_MethodDef) < (1u << 16) ? 2u : 4u);
      w->rsz[T_Field] = 2 + S + B;
      w->rsz[T_MethodDef] = 4 + 2 + 2 + S + B +
                            (rows(w, T_Param) < (1u << 16) ? 2u : 4u);
      w->rsz[T_Param] = 2 + 2 + S;
      w->rsz[T_InterfaceImpl] = (rows(w, T_TypeDef) < (1u << 16) ? 2u : 4u) + typedef_or_ref;
      w->rsz[T_MemberRef] = member_ref_parent + S + B;
      w->rsz[T_Constant] = 1 + 1 + has_constant + B;
      w->rsz[T_CustomAttribute] = has_ca + ca_type + B;
      w->rsz[T_ClassLayout] = 2 + 4 + (rows(w, T_TypeDef) < (1u << 16) ? 2u : 4u);
      w->rsz[T_FieldLayout] = 4 + (rows(w, T_Field) < (1u << 16) ? 2u : 4u);
      w->rsz[T_ModuleRef] = S;
      w->rsz[T_ImplMap] = 2 + member_forwarded + S +
                          (rows(w, T_ModuleRef) < (1u << 16) ? 2u : 4u);
      w->rsz[T_Assembly] = 4 + 2 + 2 + 2 + 2 + 4 + B + S + S;
      w->rsz[T_AssemblyRef] = 2 + 2 + 2 + 2 + 4 + B + S + S + B;
      w->rsz[T_NestedClass] = (rows(w, T_TypeDef) < (1u << 16) ? 2u : 4u) * 2;
    }
  }
  cur = rc + (size_t)present * 4;
  for (i = 0; i < 64; i++) {
    if (!has_t(w, i)) continue;
    if (w->rsz[i] == 0) return -2; /* unknown present table */
    w->tdata[i] = cur;
    cur += (size_t)w->rsz[i] * w->rows[i];
  }
  return 0;
}

static const char *str_at(const Winmd *w, uint32_t idx) {
  if (!idx || idx >= w->strings_sz) return "";
  return (const char *)(w->strings + idx);
}

static const uint8_t *blob_at(const Winmd *w, uint32_t idx, uint32_t *len) {
  const uint8_t *p;
  if (idx >= w->blob_sz) { *len = 0; return NULL; }
  p = w->blob + idx;
  if ((p[0] & 0x80) == 0) { *len = p[0]; return p + 1; }
  if ((p[0] & 0x40) == 0) { *len = ((p[0] & 0x3f) << 8) | p[1]; return p + 2; }
  *len = ((p[0] & 0x1f) << 24) | (p[1] << 16) | (p[2] << 8) | p[3];
  return p + 4;
}

typedef struct { char *data; size_t len, cap; } Buf;
static void bputc(Buf *b, char c) {
  if (b->len + 2 > b->cap) {
    size_t nc = b->cap ? b->cap * 2 : 4096;
    char *n = (char *)realloc(b->data, nc);
    if (!n) return;
    b->data = n; b->cap = nc;
  }
  b->data[b->len++] = c; b->data[b->len] = 0;
}
static void bputs(Buf *b, const char *s) { while (*s) bputc(b, *s++); }
static void bputj(Buf *b, const char *s) {
  bputc(b, '"');
  for (; *s; s++) {
    if (*s == '\\' || *s == '"') bputc(b, '\\');
    bputc(b, *s);
  }
  bputc(b, '"');
}

static int dec_u(const uint8_t **pp, const uint8_t *end, uint32_t *o) {
  uint8_t x;
  if (*pp >= end) return -1;
  x = **pp;
  if ((x & 0x80) == 0) { *o = x; (*pp)++; return 0; }
  if ((x & 0x40) == 0) {
    if (*pp + 2 > end) return -1;
    *o = ((x & 0x3f) << 8) | (*pp)[1]; *pp += 2; return 0;
  }
  if (*pp + 4 > end) return -1;
  *o = ((x & 0x1f) << 24) | ((*pp)[1] << 16) | ((*pp)[2] << 8) | (*pp)[3];
  *pp += 4; return 0;
}

static const char *et_name(uint8_t et) {
  switch (et) {
    case 1: return "void"; case 2: return "bool";
    case 4: return "i1"; case 5: return "u1"; case 6: return "i2"; case 7: return "u2";
    case 8: return "i4"; case 9: return "u4"; case 10: return "i8"; case 11: return "u8";
    case 12: return "r4"; case 13: return "r8"; case 24: return "isize"; case 25: return "usize";
    default: return NULL;
  }
}

/* Param.Sequence is 1-based for method args; 0 is the return value slot. */
static const char *param_name_seq(const Winmd *w, uint32_t param_start,
                                  uint32_t param_end, uint32_t seq) {
  uint32_t S = ssz(w), pi;
  for (pi = param_start; pi < param_end; pi++) {
    const uint8_t *prow;
    uint32_t sequence, nidx;
    if (pi < 1 || pi > rows(w, T_Param)) continue;
    prow = w->tdata[T_Param] + (size_t)(pi - 1) * w->rsz[T_Param];
    sequence = ru16(prow + 2);
    nidx = ridx(prow + 4, S);
    if (sequence == seq) return str_at(w, nidx);
  }
  return "";
}

/* Filter index, or -1 if not wanted. nf==0 means accept all names. */
static int wanted_idx(const char *name, char **filt, int nf) {
  int i;
  if (nf == 0) return 0;
  for (i = 0; i < nf; i++) if (strcmp(name, filt[i]) == 0) return i;
  return -1;
}

static const char *moduleref_dll(const Winmd *w, uint32_t scope, uint32_t S) {
  if (scope >= 1 && scope <= rows(w, T_ModuleRef)) {
    const uint8_t *mr =
        w->tdata[T_ModuleRef] + (size_t)(scope - 1) * w->rsz[T_ModuleRef];
    return str_at(w, ridx(mr, S));
  }
  return "";
}

/* Prefer ImplMap (non-empty dll). If both/neither have dll, keep first. */
typedef struct {
  int32_t row; /* 0-based MethodDef index; -1 = unset */
  uint8_t has_dll;
} MethodBest;

static void consider_method(MethodBest *best, int32_t row, int has_dll) {
  if (best->row < 0) {
    best->row = row;
    best->has_dll = has_dll ? 1u : 0u;
    return;
  }
  if (!best->has_dll && has_dll) {
    best->row = row;
    best->has_dll = 1u;
  }
}

/* ClassLayout / field-layout → struct_sizes (shared by JSON + WIR2).
 * Win32 winmd usually stores ClassSize=0; we then estimate x64 size from
 * sequential/explicit field signatures (primitives, pointers, nested valuetypes).
 * Whitelist always kept; remaining filled by ascending size up to CAP.
 * Skip anonymous / oversized / COM I* pointer shells. */
#define STRUCT_SIZES_CAP 256u
#define STRUCT_SIZE_MAX 4096u
#define STRUCT_PTR_WIDTH 8u /* x64 and arm64 both use 8-byte pointers */

#define WINMD_ARCH_X86 1u
#define WINMD_ARCH_X64 2u
#define WINMD_ARCH_ARM64 4u

static int arch_matches(uint32_t item_arch, uint32_t want_arch) {
  if (item_arch == 0u || want_arch == 0u) return 1;
  return (item_arch & want_arch) != 0u;
}

typedef struct {
  const char *name;
  uint32_t size;
} StructSizeEnt;

typedef struct {
  const Winmd *w;
  uint32_t *pack_of;         /* 1-based TypeDef → packing (0 = default 8) */
  int32_t *memo;             /* 1-based: 0 unset, -1 fail, -2 in-progress, >0 size */
  uint32_t *align_memo;      /* 1-based TypeDef → alignment (1/2/4/8) */
  int32_t *field_layout_off; /* 1-based Field → explicit FieldLayout offset, or -1 */
  const uint32_t *typedef_arch; /* 1-based TypeDef → SupportedArchitecture mask */
  uint32_t arch_mask;
  uint32_t tdef_or_ref_sz;
  uint32_t resolution_scope_sz;
  uint32_t field_list_sz;
  uint32_t nested_idx_sz;
} StructSizeCtx;

typedef struct {
  const char *struct_name;
  const char *field_name;
  uint32_t offset;
} FieldOffsetEnt;

typedef struct {
  const char *name;
  const char *ty;
  char *value;
} ConstEnt;

typedef struct {
  const char *name;
  uint32_t data1;
  uint16_t data2;
  uint16_t data3;
  uint8_t data4[8];
} GuidConstEnt;

typedef struct {
  const char *name;
  uint32_t data1;
  uint16_t data2;
  uint16_t data3;
  uint8_t data4[8];
  uint32_t pid;
} PropertyKeyEnt;

typedef struct {
  const char *struct_name;
  const char *field_name;
  uint32_t offset;
  uint32_t size;
  const uint8_t *sig;
  uint32_t sig_len;
  uint32_t parent_td;
  uint32_t array_len;
  uint32_t elem_size;
} StructFieldEnt;

typedef struct {
  const char *struct_name;
  const char *field_name;
  uint32_t byte_offset;
  uint32_t bit_offset;
  uint32_t bit_length;
} BitfieldEnt;

static int struct_size_is_whitelist(const char *name) {
  static const char *const wl[] = {
      "SECURITY_ATTRIBUTES", "SYSTEM_INFO",     "SYSTEMTIME",
      "FILETIME",            "OVERLAPPED",      "MEMORYSTATUSEX",
      "MEMORYSTATUS",        "STARTUPINFOW",    "PROCESS_INFORMATION",
      "COORD",               "SMALL_RECT",      "POINT",
      "MEMORY_BASIC_INFORMATION",
      NULL};
  int i;
  for (i = 0; wl[i]; i++)
    if (strcmp(name, wl[i]) == 0) return 1;
  return 0;
}

static uint32_t struct_size_whitelist_fallback(const char *name) {
  if (strcmp(name, "SECURITY_ATTRIBUTES") == 0) return 24;
  if (strcmp(name, "SYSTEM_INFO") == 0) return 48;
  if (strcmp(name, "SYSTEMTIME") == 0) return 16;
  if (strcmp(name, "FILETIME") == 0) return 8;
  if (strcmp(name, "OVERLAPPED") == 0) return 32;
  if (strcmp(name, "MEMORYSTATUSEX") == 0) return 64;
  if (strcmp(name, "MEMORYSTATUS") == 0) return 32;
  if (strcmp(name, "STARTUPINFOW") == 0) return 104;
  if (strcmp(name, "PROCESS_INFORMATION") == 0) return 24;
  if (strcmp(name, "COORD") == 0) return 4;
  if (strcmp(name, "SMALL_RECT") == 0) return 8;
  if (strcmp(name, "POINT") == 0) return 8;
  if (strcmp(name, "MEMORY_BASIC_INFORMATION") == 0) return 48;
  return 0;
}

static int struct_size_name_ok(const char *name, uint32_t csz) {
  size_t i;
  int has_lower = 0;
  if (!name || !name[0] || csz == 0 || csz > STRUCT_SIZE_MAX) return 0;
  if (name[0] == '<' || name[0] == '.' || name[0] == '_') return 0;
  if (!((name[0] >= 'A' && name[0] <= 'Z') || (name[0] >= 'a' && name[0] <= 'z')))
    return 0;
  for (i = 1; name[i]; i++) {
    char c = name[i];
    if (c >= 'a' && c <= 'z') has_lower = 1;
    if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') ||
          c == '_'))
      return 0;
  }
  /* COM interface shell: IFoo (mixed case) with size == pointer width. */
  if (name[0] == 'I' && name[1] >= 'A' && name[1] <= 'Z' && has_lower &&
      csz == STRUCT_PTR_WIDTH)
    return 0;
  /* Nested / compiler-generated names. */
  if (strstr(name, "_e__Union") != NULL || strstr(name, "_e__Struct") != NULL ||
      strstr(name, "Anonymous") != NULL)
    return 0;
  return 1;
}

static int cmp_struct_size_asc(const void *a, const void *b) {
  const StructSizeEnt *x = (const StructSizeEnt *)a;
  const StructSizeEnt *y = (const StructSizeEnt *)b;
  if (x->size < y->size) return -1;
  if (x->size > y->size) return 1;
  return strcmp(x->name ? x->name : "", y->name ? y->name : "");
}

static int cmp_struct_size_name(const void *a, const void *b) {
  const StructSizeEnt *x = (const StructSizeEnt *)a;
  const StructSizeEnt *y = (const StructSizeEnt *)b;
  return strcmp(x->name ? x->name : "", y->name ? y->name : "");
}

static int struct_size_dedupe_set(StructSizeEnt *arr, uint32_t *pn, const char *name,
                                  uint32_t csz) {
  uint32_t j;
  for (j = 0; j < *pn; j++) {
    if (strcmp(arr[j].name, name) == 0) {
      if (csz < arr[j].size) arr[j].size = csz;
      return 1;
    }
  }
  arr[*pn].name = name;
  arr[*pn].size = csz;
  (*pn)++;
  return 0;
}

static uint32_t align_up_u32(uint32_t v, uint32_t a) {
  if (a <= 1) return v;
  return (v + a - 1u) / a * a;
}

static const char *typedef_name_at(const Winmd *w, uint32_t idx) {
  const uint8_t *td;
  if (idx < 1 || idx > rows(w, T_TypeDef)) return "";
  td = w->tdata[T_TypeDef] + (size_t)(idx - 1) * w->rsz[T_TypeDef];
  td += 4;
  return str_at(w, ridx(td, ssz(w)));
}

static const char *typedef_extends_name(StructSizeCtx *cx, uint32_t idx) {
  const uint8_t *td;
  uint32_t S = ssz(cx->w);
  uint32_t extends, tag, eidx;
  if (idx < 1 || idx > rows(cx->w, T_TypeDef)) return "";
  td = cx->w->tdata[T_TypeDef] + (size_t)(idx - 1) * cx->w->rsz[T_TypeDef];
  td += 4 + S + S;
  extends = ridx(td, cx->tdef_or_ref_sz);
  tag = extends & 3u;
  eidx = extends >> 2;
  if (tag == 1u && eidx >= 1u && eidx <= rows(cx->w, T_TypeRef)) {
    const uint8_t *tr =
        cx->w->tdata[T_TypeRef] + (size_t)(eidx - 1) * cx->w->rsz[T_TypeRef];
    tr += cx->resolution_scope_sz;
    return str_at(cx->w, ridx(tr, S));
  }
  if (tag == 0u && eidx >= 1u && eidx <= rows(cx->w, T_TypeDef))
    return typedef_name_at(cx->w, eidx);
  return "";
}

static void typedef_field_range(StructSizeCtx *cx, uint32_t idx, uint32_t *fs,
                                uint32_t *fe) {
  const uint8_t *td =
      cx->w->tdata[T_TypeDef] + (size_t)(idx - 1) * cx->w->rsz[T_TypeDef];
  uint32_t S = ssz(cx->w);
  td += 4 + S + S + cx->tdef_or_ref_sz;
  *fs = ridx(td, cx->field_list_sz);
  if (idx < rows(cx->w, T_TypeDef)) {
    const uint8_t *ntd =
        cx->w->tdata[T_TypeDef] + (size_t)idx * cx->w->rsz[T_TypeDef];
    ntd += 4 + S + S + cx->tdef_or_ref_sz;
    *fe = ridx(ntd, cx->field_list_sz);
  } else {
    *fe = rows(cx->w, T_Field) + 1u;
  }
}

static int sizeof_typedef_x64(StructSizeCtx *cx, uint32_t idx, int depth);
static uint32_t resolve_typeref_to_typedef_arch(const Winmd *w, uint32_t tr_idx,
                                                const uint32_t *typedef_arch,
                                                uint32_t arch_mask);
static uint32_t resolve_typeref_to_typedef(const Winmd *w, uint32_t tr_idx);

static int skip_field_ty(const uint8_t **pp, const uint8_t *end) {
  uint8_t et;
  uint32_t coded;
  if (*pp >= end) return -1;
  et = *(*pp)++;
  if (et == 0x0fu) return skip_field_ty(pp, end);
  if (et == 0x11u || et == 0x12u) return dec_u(pp, end, &coded);
  (void)coded;
  return 0;
}

static int sizeof_type_sig(StructSizeCtx *cx, const uint8_t **pp,
                           const uint8_t *end, uint32_t parent_td, int depth,
                           uint32_t *out_sz, uint32_t *out_al) {
  uint8_t et;
  if (*pp >= end) return -1;
  et = *(*pp)++;
  switch (et) {
    case 2: case 4: case 5: *out_sz = 1; *out_al = 1; return 0;
    case 3: case 6: case 7: *out_sz = 2; *out_al = 2; return 0;
    case 8: case 9: case 12: *out_sz = 4; *out_al = 4; return 0;
    case 10: case 11: case 13: case 24: case 25: *out_sz = 8; *out_al = 8; return 0;
    case 0x0f: /* PTR */
      if (skip_field_ty(pp, end)) return -1;
      *out_sz = STRUCT_PTR_WIDTH;
      *out_al = STRUCT_PTR_WIDTH;
      return 0;
    case 0x12: { /* CLASS (delegates like WNDPROC / COM interface ptrs) */
      uint32_t coded;
      if (dec_u(pp, end, &coded)) return -1;
      (void)coded;
      *out_sz = STRUCT_PTR_WIDTH;
      *out_al = STRUCT_PTR_WIDTH;
      return 0;
    }
    case 0x14: { /* ARRAY: elem_type, rank, num_sizes, sizes..., num_lobounds, lobounds... */
      uint32_t esz = 0, eal = 1, rank = 0, nsizes = 0, nlo = 0, k, total = 1;
      if (sizeof_type_sig(cx, pp, end, parent_td, depth + 1, &esz, &eal) != 0)
        return -1;
      if (dec_u(pp, end, &rank) || dec_u(pp, end, &nsizes)) return -1;
      if (rank == 0 || nsizes == 0) return -1;
      for (k = 0; k < nsizes; k++) {
        uint32_t dim = 0;
        if (dec_u(pp, end, &dim)) return -1;
        if (dim == 0 || total > STRUCT_SIZE_MAX / dim) return -1;
        total *= dim;
      }
      if (*pp < end && dec_u(pp, end, &nlo) == 0) {
        for (k = 0; k < nlo; k++) {
          uint32_t dummy = 0;
          if (dec_u(pp, end, &dummy)) break;
        }
      }
      if (esz == 0 || total > STRUCT_SIZE_MAX / esz) return -1;
      *out_sz = esz * total;
      *out_al = eal;
      return 0;
    }
    case 0x11: { /* VALUETYPE */
      uint32_t coded, tag, tidx, resolved_td = 0;
      int nested_sz;
      if (dec_u(pp, end, &coded)) return -1;
      tag = coded & 3u;
      tidx = coded >> 2;
      if (tag == 0u && tidx >= 1u && tidx <= rows(cx->w, T_TypeDef)) {
        resolved_td = tidx;
      } else if (tag == 1u && tidx >= 1u && tidx <= rows(cx->w, T_TypeRef)) {
        /* Resolve nested TypeRef by name under parent TypeDef. */
        const uint8_t *tr =
            cx->w->tdata[T_TypeRef] + (size_t)(tidx - 1) * cx->w->rsz[T_TypeRef];
        const char *rname;
        uint32_t ni, n_nested = rows(cx->w, T_NestedClass);
        tr += cx->resolution_scope_sz;
        rname = str_at(cx->w, ridx(tr, ssz(cx->w)));
        for (ni = 0; ni < n_nested; ni++) {
          const uint8_t *nrow =
              cx->w->tdata[T_NestedClass] + (size_t)ni * cx->w->rsz[T_NestedClass];
          uint32_t nested = ridx(nrow, cx->nested_idx_sz);
          uint32_t encl = ridx(nrow + cx->nested_idx_sz, cx->nested_idx_sz);
          if (encl == parent_td && strcmp(typedef_name_at(cx->w, nested), rname) == 0) {
            resolved_td = nested;
            break;
          }
        }
        if (resolved_td == 0) {
          resolved_td = resolve_typeref_to_typedef_arch(
              cx->w, tidx, cx->typedef_arch, cx->arch_mask);
        }
        if (resolved_td == 0 && strcmp(rname, "Guid") == 0) {
          const char *rns = str_at(cx->w, ridx(tr + ssz(cx->w), ssz(cx->w)));
          if (strcmp(rns, "System") == 0) {
            *out_sz = 16;
            *out_al = 4;
            return 0;
          }
        }
      } else {
        return -1;
      }
      if (resolved_td == 0) return -1;
      nested_sz = sizeof_typedef_x64(cx, resolved_td, depth + 1);
      if (nested_sz <= 0) return -1;
      *out_sz = (uint32_t)nested_sz;
      *out_al = cx->align_memo[resolved_td] ? cx->align_memo[resolved_td] : 1u;
      return 0;
    }
    default:
      return -1;
  }
}

static int sizeof_field_sig(StructSizeCtx *cx, const uint8_t *sig, uint32_t sig_len,
                            uint32_t parent_td, int depth, uint32_t *out_sz,
                            uint32_t *out_al) {
  const uint8_t *p = sig;
  const uint8_t *end = sig + sig_len;
  if (p >= end || *p++ != 0x06u) return -1; /* FIELD */
  return sizeof_type_sig(cx, &p, end, parent_td, depth, out_sz, out_al);
}

static int sizeof_typedef_x64(StructSizeCtx *cx, uint32_t idx, int depth) {
  const uint8_t *td;
  uint32_t flags, pack, fs, fe, fi;
  uint32_t offset = 0, max_al = 1, max_end = 0;
  const char *ename;
  const char *tname;
  int is_enum, is_union;
  if (idx < 1 || idx > rows(cx->w, T_TypeDef)) return -1;
  if (depth > 12) return -1;
  if (cx->memo[idx] > 0) return cx->memo[idx];
  if (cx->memo[idx] == -1) return -1;
  if (cx->memo[idx] == -2) return -1;
  cx->memo[idx] = -2;
  td = cx->w->tdata[T_TypeDef] + (size_t)(idx - 1) * cx->w->rsz[T_TypeDef];
  flags = ru32(td);
  tname = typedef_name_at(cx->w, idx);
  ename = typedef_extends_name(cx, idx);
  if (strcmp(ename, "MulticastDelegate") == 0) {
    cx->memo[idx] = (int32_t)STRUCT_PTR_WIDTH;
    cx->align_memo[idx] = STRUCT_PTR_WIDTH;
    return (int32_t)STRUCT_PTR_WIDTH;
  }
  is_enum = strcmp(ename, "Enum") == 0;
  is_union = ((flags & 0x18u) == 0x10u) || (strstr(tname, "Union") != NULL);
  pack = cx->pack_of[idx] ? cx->pack_of[idx] : 8u;
  typedef_field_range(cx, idx, &fs, &fe);
  for (fi = fs; fi < fe; fi++) {
    const uint8_t *fr =
        cx->w->tdata[T_Field] + (size_t)(fi - 1) * cx->w->rsz[T_Field];
    uint32_t fflags = ru16(fr);
    uint32_t S = ssz(cx->w), B = bsz(cx->w);
    const char *fname;
    uint32_t sig_idx, sig_len = 0;
    const uint8_t *sig;
    uint32_t fsz = 0, fal = 1;
    if (fflags & 0x10u) continue; /* static */
    fname = str_at(cx->w, ridx(fr + 2, S));
    if (is_enum && strcmp(fname, "value__") != 0) continue;
    sig_idx = ridx(fr + 2 + S, B);
    sig = blob_at(cx->w, sig_idx, &sig_len);
    if (!sig ||
        sizeof_field_sig(cx, sig, sig_len, idx, depth, &fsz, &fal) != 0) {
      cx->memo[idx] = -1;
      return -1;
    }
    if (fal > pack) fal = pack;
    if (cx->field_layout_off && cx->field_layout_off[fi] >= 0) {
      uint32_t foff = (uint32_t)cx->field_layout_off[fi];
      if (foff + fsz > max_end) max_end = foff + fsz;
      if (fal > max_al) max_al = fal;
    } else if (is_union) {
      if (fsz > max_end) max_end = fsz;
      if (fal > max_al) max_al = fal;
    } else {
      offset = align_up_u32(offset, fal);
      offset += fsz;
      if (fal > max_al) max_al = fal;
      if (offset > max_end) max_end = offset;
    }
  }
  {
    uint32_t al = max_al < pack ? max_al : pack;
    uint32_t total = align_up_u32(max_end, al);
    if (total == 0 || total > STRUCT_SIZE_MAX) {
      cx->memo[idx] = -1;
      return -1;
    }
    cx->memo[idx] = (int32_t)total;
    cx->align_memo[idx] = al;
    return (int32_t)total;
  }
}

static int struct_size_ctx_init(StructSizeCtx *cx, const Winmd *w) {
  uint32_t nlayout = rows(w, T_ClassLayout);
  uint32_t nflayout = rows(w, T_FieldLayout);
  uint32_t ntdef = rows(w, T_TypeDef);
  uint32_t nfields = rows(w, T_Field);
  uint32_t tdef_sz = ntdef < (1u << 16) ? 2u : 4u;
  uint32_t i;
  memset(cx, 0, sizeof(*cx));
  cx->w = w;
  cx->tdef_or_ref_sz =
      coded_sz(max3(rows(w, T_TypeDef), rows(w, T_TypeRef), 0), 2);
  cx->resolution_scope_sz = coded_sz(
      max3(max2(rows(w, T_Module), rows(w, T_ModuleRef)), rows(w, T_AssemblyRef),
           rows(w, T_TypeRef)),
      2);
  cx->field_list_sz = nfields < (1u << 16) ? 2u : 4u;
  cx->nested_idx_sz = tdef_sz;
  cx->pack_of = (uint32_t *)calloc(ntdef + 1u, sizeof(uint32_t));
  cx->memo = (int32_t *)calloc(ntdef + 1u, sizeof(int32_t));
  cx->align_memo = (uint32_t *)calloc(ntdef + 1u, sizeof(uint32_t));
  cx->field_layout_off = (int32_t *)malloc((size_t)(nfields + 1u) * sizeof(int32_t));
  if (!cx->pack_of || !cx->memo || !cx->align_memo || !cx->field_layout_off) {
    free(cx->pack_of);
    free(cx->memo);
    free(cx->align_memo);
    free(cx->field_layout_off);
    memset(cx, 0, sizeof(*cx));
    return -1;
  }
  for (i = 0; i <= nfields; i++) cx->field_layout_off[i] = -1;
  for (i = 0; i < nlayout; i++) {
    const uint8_t *row = w->tdata[T_ClassLayout] + (size_t)i * w->rsz[T_ClassLayout];
    uint32_t pack = ru16(row);
    uint32_t parent = ridx(row + 6, tdef_sz);
    if (parent >= 1 && parent <= ntdef)
      cx->pack_of[parent] = pack ? pack : 8u;
  }
  for (i = 0; i < nflayout; i++) {
    const uint8_t *row = w->tdata[T_FieldLayout] + (size_t)i * w->rsz[T_FieldLayout];
    uint32_t off = ru32(row);
    uint32_t fidx = ridx(row + 4, cx->field_list_sz);
    if (fidx >= 1 && fidx <= nfields) cx->field_layout_off[fidx] = (int32_t)off;
  }
  return 0;
}

static void struct_size_ctx_free(StructSizeCtx *cx) {
  free(cx->pack_of);
  free(cx->memo);
  free(cx->align_memo);
  free(cx->field_layout_off);
  memset(cx, 0, sizeof(*cx));
}

static uint32_t resolve_typeref_to_typedef_arch(const Winmd *w, uint32_t tr_idx,
                                                const uint32_t *typedef_arch,
                                                uint32_t arch_mask) {
  uint32_t S = ssz(w);
  uint32_t ntdef = rows(w, T_TypeDef);
  uint32_t rscope = coded_sz(
      max3(max2(rows(w, T_Module), rows(w, T_ModuleRef)), rows(w, T_AssemblyRef),
           rows(w, T_TypeRef)),
      2);
  const uint8_t *tr;
  const char *rname, *rns;
  uint32_t ti, fallback = 0;
  if (tr_idx < 1u || tr_idx > rows(w, T_TypeRef)) return 0;
  tr = w->tdata[T_TypeRef] + (size_t)(tr_idx - 1u) * w->rsz[T_TypeRef];
  tr += rscope;
  rname = str_at(w, ridx(tr, S));
  rns = str_at(w, ridx(tr + S, S));
  if (!rname || !rname[0]) return 0;
  for (ti = 1u; ti <= ntdef; ti++) {
    const uint8_t *td = w->tdata[T_TypeDef] + (size_t)(ti - 1u) * w->rsz[T_TypeDef];
    const char *tname = str_at(w, ridx(td + 4, S));
    if (typedef_arch && !arch_matches(typedef_arch[ti], arch_mask)) continue;
    if (strcmp(tname, rname) == 0) {
      const char *tns = str_at(w, ridx(td + 4 + S, S));
      if (!rns[0] || strcmp(tns, rns) == 0) return ti;
      if (fallback == 0) fallback = ti;
    }
  }
  return fallback;
}

static uint32_t resolve_typeref_to_typedef(const Winmd *w, uint32_t tr_idx) {
  return resolve_typeref_to_typedef_arch(w, tr_idx, NULL, 0u);
}

/* Walk a method signature blob and mark all referenced TypeDef indices in ref_td[1..ntdef]. */
static void collect_ty_typedefs(const Winmd *w, const uint8_t **pp,
                                const uint8_t *end, uint8_t *ref_td,
                                uint32_t ntdef,
                                const uint32_t *typedef_arch,
                                uint32_t arch_mask) {
  uint8_t et;
  if (*pp >= end) return;
  et = *(*pp)++;
  if (et == 0x0fu) {
    collect_ty_typedefs(w, pp, end, ref_td, ntdef, typedef_arch, arch_mask);
    return;
  }
  if (et == 0x11u || et == 0x12u) {
    uint32_t coded, tag, idx;
    if (dec_u(pp, end, &coded)) return;
    tag = coded & 3u;
    idx = coded >> 2;
    if (tag == 0u && idx >= 1u && idx <= ntdef) {
      if (!typedef_arch || arch_matches(typedef_arch[idx], arch_mask))
        ref_td[idx] = 1u;
    } else if (tag == 1u && idx >= 1u && idx <= rows(w, T_TypeRef)) {
      uint32_t td = resolve_typeref_to_typedef_arch(w, idx, typedef_arch, arch_mask);
      if (td >= 1u && td <= ntdef) ref_td[td] = 1u;
    }
    return;
  }
}

static void collect_sig_typedefs(const Winmd *w, uint32_t blob_idx,
                                 uint8_t *ref_td, uint32_t ntdef,
                                 const uint32_t *typedef_arch,
                                 uint32_t arch_mask) {
  uint32_t blen = 0, nparams, i;
  const uint8_t *p = blob_at(w, blob_idx, &blen), *end;
  if (!p || blen < 2) return;
  end = p + blen;
  p++; /* calling conv */
  if (dec_u(&p, end, &nparams)) return;
  collect_ty_typedefs(w, &p, end, ref_td, ntdef, typedef_arch, arch_mask); /* ret */
  for (i = 0; i < nparams; i++) {
    collect_ty_typedefs(w, &p, end, ref_td, ntdef, typedef_arch, arch_mask);
  }
}

/* Caller frees returned array. *out_n = 0 and NULL if none selected. */
static StructSizeEnt *select_struct_sizes(StructSizeCtx *cx,
                                          const uint8_t *ref_td,
                                          uint32_t *out_n) {
  const Winmd *w = cx->w;
  uint32_t nlayout = rows(w, T_ClassLayout);
  uint32_t ntdef = rows(w, T_TypeDef);
  uint32_t tdef_sz = ntdef < (1u << 16) ? 2u : 4u;
  uint32_t i, nwl = 0, nrest = 0, nout = 0, cap_n;
  StructSizeEnt *wl = NULL, *rest = NULL, *out = NULL;
  *out_n = 0;
  cap_n = nlayout + 256u;
  wl = (StructSizeEnt *)calloc(cap_n ? cap_n : 1u, sizeof(StructSizeEnt));
  rest = (StructSizeEnt *)calloc(cap_n ? cap_n : 1u, sizeof(StructSizeEnt));
  if (!wl || !rest) {
    free(wl);
    free(rest);
    return NULL;
  }
  /* ClassLayout parents: ClassSize when present, else field-derived. */
  for (i = 0; i < nlayout; i++) {
    const uint8_t *row = w->tdata[T_ClassLayout] + (size_t)i * w->rsz[T_ClassLayout];
    uint32_t csz = ru32(row + 2);
    uint32_t parent = ridx(row + 6, tdef_sz);
    const char *tname;
    int is_wl;
    int est;
    if (parent < 1 || parent > ntdef) continue;
    if (cx->typedef_arch && !arch_matches(cx->typedef_arch[parent], cx->arch_mask))
      continue;
    tname = typedef_name_at(w, parent);
    if (!tname || !tname[0]) continue;
    if (csz == 0) {
      est = sizeof_typedef_x64(cx, parent, 0);
      if (est <= 0) continue;
      csz = (uint32_t)est;
    }
    is_wl = struct_size_is_whitelist(tname) || (ref_td && ref_td[parent]);
    if (!is_wl && !struct_size_name_ok(tname, csz)) continue;
    if (nwl + nrest >= cap_n) continue;
    if (is_wl)
      struct_size_dedupe_set(wl, &nwl, tname, csz);
    else
      struct_size_dedupe_set(rest, &nrest, tname, csz);
  }
  /* Whitelist & referenced structs may have no ClassLayout row — resolve by TypeDef. */
  for (i = 1; i <= ntdef; i++) {
    const char *tname = typedef_name_at(w, i);
    uint32_t csz;
    int est;
    int is_wl = struct_size_is_whitelist(tname);
    int is_ref = (ref_td && ref_td[i]) ? 1 : 0;
    if (cx->typedef_arch && !arch_matches(cx->typedef_arch[i], cx->arch_mask)) continue;
    if (!is_wl && !is_ref) continue;
    if (is_ref && !is_wl) {
      const char *ename = typedef_extends_name(cx, i);
      if (strcmp(ename, "ValueType") != 0) continue;
    }
    {
      uint32_t j, have = 0;
      for (j = 0; j < nwl; j++)
        if (strcmp(wl[j].name, tname) == 0) {
          have = 1;
          break;
        }
      if (have) continue;
    }
    est = sizeof_typedef_x64(cx, i, 0);
    csz = est > 0 ? (uint32_t)est : (is_wl ? struct_size_whitelist_fallback(tname) : 0u);
    if (csz == 0) continue;
    if (!is_wl && !struct_size_name_ok(tname, csz)) continue;
    if (nwl + nrest >= cap_n) break;
    struct_size_dedupe_set(wl, &nwl, tname, csz);
  }
  qsort(rest, nrest, sizeof(StructSizeEnt), cmp_struct_size_asc);
  out = (StructSizeEnt *)calloc(nwl + nrest + 1u, sizeof(StructSizeEnt));
  if (!out) {
    free(wl);
    free(rest);
    return NULL;
  }
  for (i = 0; i < nwl; i++) out[nout++] = wl[i];
  for (i = 0; i < nrest && nout < STRUCT_SIZES_CAP; i++) {
    uint32_t j, dup = 0;
    for (j = 0; j < nwl; j++) {
      if (strcmp(out[j].name, rest[i].name) == 0) {
        dup = 1;
        break;
      }
    }
    if (dup) continue;
    out[nout++] = rest[i];
  }
  free(wl);
  free(rest);
  if (nout == 0) {
    free(out);
    return NULL;
  }
  qsort(out, nout, sizeof(StructSizeEnt), cmp_struct_size_name);
  *out_n = nout;
  return out;
}

static int cmp_field_offset(const void *a, const void *b) {
  const FieldOffsetEnt *x = (const FieldOffsetEnt *)a;
  const FieldOffsetEnt *y = (const FieldOffsetEnt *)b;
  int sc = strcmp(x->struct_name, y->struct_name);
  if (sc != 0) return sc;
  if (x->offset < y->offset) return -1;
  if (x->offset > y->offset) return 1;
  return strcmp(x->field_name, y->field_name);
}

static int field_name_ok(const char *name) {
  size_t i;
  if (!name || !name[0]) return 0;
  if (!((name[0] >= 'A' && name[0] <= 'Z') ||
        (name[0] >= 'a' && name[0] <= 'z') || name[0] == '_'))
    return 0;
  for (i = 1; name[i]; i++) {
    char c = name[i];
    if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
          (c >= '0' && c <= '9') || c == '_'))
      return 0;
  }
  return 1;
}

static int closure_is_anon(const char *name);

static int field_offset_push(FieldOffsetEnt **out, uint32_t *len, uint32_t *cap,
                             const char *sname, const char *fname, uint32_t foff) {
  uint32_t j;
  if (!field_name_ok(fname)) return 0;
  for (j = 0; j < *len; j++) {
    if (strcmp((*out)[j].struct_name, sname) == 0 &&
        strcmp((*out)[j].field_name, fname) == 0) {
      return 0;
    }
  }
  if (*len == *cap) {
    uint32_t ncap = *cap ? (*cap) * 2u : 64u;
    FieldOffsetEnt *nb =
        (FieldOffsetEnt *)realloc(*out, (size_t)ncap * sizeof(FieldOffsetEnt));
    if (!nb) return -1;
    *out = nb;
    *cap = ncap;
  }
  (*out)[*len].struct_name = sname;
  (*out)[*len].field_name = fname;
  (*out)[*len].offset = foff;
  (*len)++;
  return 0;
}

/* Resolve VALUETYPE TypeDef from a field signature (0x06 VALUETYPE coded), or 0. */
static uint32_t field_valuetype_td(StructSizeCtx *cx, const uint8_t *sig,
                                   uint32_t sig_len, uint32_t parent_td) {
  const uint8_t *p = sig, *end = sig + sig_len;
  uint32_t coded, tag, tidx;
  if (p >= end || *p++ != 0x06u) return 0;
  while (p < end && (*p == 0x1fu || *p == 0x20u)) {
    uint32_t dummy;
    p++;
    if (dec_u(&p, end, &dummy)) return 0;
  }
  if (p >= end || *p++ != 0x11u) return 0;
  if (dec_u(&p, end, &coded)) return 0;
  tag = coded & 3u;
  tidx = coded >> 2;
  if (tag == 0u && tidx >= 1u && tidx <= rows(cx->w, T_TypeDef)) return tidx;
  if (tag == 1u && tidx >= 1u && tidx <= rows(cx->w, T_TypeRef)) {
    const uint8_t *tr = cx->w->tdata[T_TypeRef] + (size_t)(tidx - 1u) * cx->w->rsz[T_TypeRef];
    const char *rname = str_at(cx->w, ridx(tr + cx->resolution_scope_sz, ssz(cx->w)));
    uint32_t ni, n_nested = rows(cx->w, T_NestedClass);
    for (ni = 0; ni < n_nested; ni++) {
      const uint8_t *nrow = cx->w->tdata[T_NestedClass] + (size_t)ni * cx->w->rsz[T_NestedClass];
      uint32_t nested = ridx(nrow, cx->nested_idx_sz);
      uint32_t encl = ridx(nrow + cx->nested_idx_sz, cx->nested_idx_sz);
      if (encl == parent_td && strcmp(typedef_name_at(cx->w, nested), rname) == 0)
        return nested;
    }
    return resolve_typeref_to_typedef_arch(cx->w, tidx, cx->typedef_arch, cx->arch_mask);
  }
  return 0;
}

static void collect_struct_offsets_rec(StructSizeCtx *cx, const char *root_name,
                                       uint32_t ti, uint32_t base_off, int depth,
                                       FieldOffsetEnt **out, uint32_t *len,
                                       uint32_t *cap) {
  const Winmd *w = cx->w;
  uint32_t S = ssz(w), B = bsz(w);
  const uint8_t *td = w->tdata[T_TypeDef] + (size_t)(ti - 1u) * w->rsz[T_TypeDef];
  uint32_t flags = ru32(td);
  const char *tname = typedef_name_at(w, ti);
  int is_union = ((flags & 0x18u) == 0x10u) || (strstr(tname, "Union") != NULL);
  uint32_t pack = cx->pack_of[ti] ? cx->pack_of[ti] : 8u;
  uint32_t fs, fe, fi, offset = 0;
  if (depth > 8) return;
  typedef_field_range(cx, ti, &fs, &fe);
  for (fi = fs; fi < fe; fi++) {
    const uint8_t *fr = w->tdata[T_Field] + (size_t)(fi - 1u) * w->rsz[T_Field];
    uint32_t fflags = ru16(fr);
    const char *fname;
    uint32_t sig_idx, sig_len = 0, fsz = 0, fal = 1, foff = 0, sub_td;
    const uint8_t *sig;
    if (fflags & 0x10u) continue;
    fname = str_at(w, ridx(fr + 2, S));
    sig_idx = ridx(fr + 2 + S, B);
    sig = blob_at(w, sig_idx, &sig_len);
    if (!sig || sizeof_field_sig(cx, sig, sig_len, ti, 0, &fsz, &fal) != 0)
      break;
    if (fal > pack) fal = pack;
    if (cx->field_layout_off && cx->field_layout_off[fi] >= 0) {
      foff = (uint32_t)cx->field_layout_off[fi];
    } else if (is_union) {
      foff = 0;
    } else {
      offset = align_up_u32(offset, fal);
      foff = offset;
      offset += fsz;
    }
    if (depth == 0 || (strncmp(fname, "Anonymous", 9) != 0 && strncmp(fname, "_bitfield", 9) != 0)) {
      if (field_offset_push(out, len, cap, root_name, fname, base_off + foff) < 0)
        return;
    }
    sub_td = field_valuetype_td(cx, sig, sig_len, ti);
    if (sub_td != 0u && sub_td != ti && closure_is_anon(typedef_name_at(w, sub_td))) {
      collect_struct_offsets_rec(cx, root_name, sub_td, base_off + foff, depth + 1,
                                 out, len, cap);
    }
  }
}

/* Extract x64 field offsets for structs marked in ref_td[1..ntdef].
 * Skips [NativeTypedef] single-field `Value` handle/primitive wrappers.
 * Recursively flattens anonymous nested unions/structs (`_e__Union`/`_e__Struct`). */
static FieldOffsetEnt *extract_struct_offsets(StructSizeCtx *cx,
                                              const uint8_t *ref_td,
                                              uint32_t *out_n) {
  const Winmd *w = cx->w;
  uint32_t ntdef = rows(w, T_TypeDef);
  uint32_t S = ssz(w);
  uint32_t ti, cap = 0, len = 0;
  FieldOffsetEnt *out = NULL;
  *out_n = 0;
  if (!ref_td) return NULL;
  for (ti = 1; ti <= ntdef; ti++) {
    uint32_t fs, fe, fi;
    const char *tname, *ename;
    int sz;
    uint32_t n_inst = 0;
    const char *first_fname = NULL;
    if (!ref_td[ti]) continue;
    if (cx->typedef_arch && !arch_matches(cx->typedef_arch[ti], cx->arch_mask)) continue;
    tname = typedef_name_at(w, ti);
    ename = typedef_extends_name(cx, ti);
    if (strcmp(ename, "ValueType") != 0) continue;
    sz = sizeof_typedef_x64(cx, ti, 0);
    if (sz <= 0) continue;
    if (!struct_size_is_whitelist(tname) &&
        !struct_size_name_ok(tname, (uint32_t)sz))
      continue;
    typedef_field_range(cx, ti, &fs, &fe);
    for (fi = fs; fi < fe; fi++) {
      const uint8_t *fr = w->tdata[T_Field] + (size_t)(fi - 1) * w->rsz[T_Field];
      if (ru16(fr) & 0x10u) continue;
      if (n_inst == 0) first_fname = str_at(w, ridx(fr + 2, S));
      n_inst++;
    }
    if (n_inst == 0) continue;
    /* Skip [NativeTypedef] single-field Value wrappers (HWND, HANDLE, BOOL, ...). */
    if (n_inst == 1 && first_fname && strcmp(first_fname, "Value") == 0) continue;
    collect_struct_offsets_rec(cx, tname, ti, 0u, 0, &out, &len, &cap);
  }
  if (len == 0) {
    free(out);
    return NULL;
  }
  qsort(out, len, sizeof(FieldOffsetEnt), cmp_field_offset);
  *out_n = len;
  return out;
}

/* ---------- [struct_layouts] / [struct_closure] (widen ref_td) ----------
 * Signature types alone miss structs only reachable through other structs
 * (CERT_CONTEXT.pCertInfo -> CERT_INFO). Per package config:
 *   [struct_layouts] NAME = true  -> mark TypeDefs named NAME as roots;
 *   [struct_closure] depth = N    -> from every marked struct, follow instance
 *     fields (by-value, pointer, fixed array) N levels and mark each struct
 *     reached. Compiler-generated nested types (_Anonymous_e__Union, ...) are
 *     walked through without consuming depth and are never marked themselves.
 * NativeTypedef wrappers (single 'Value' field), enums and classes are skipped. */

static int closure_is_anon(const char *name) {
  return name && (strstr(name, "_e__Union") != NULL ||
                  strstr(name, "_e__Struct") != NULL ||
                  strstr(name, "Anonymous") != NULL);
}

static int closure_is_struct(StructSizeCtx *cx, uint32_t ti) {
  const Winmd *w = cx->w;
  uint32_t S = ssz(w), fs, fe, fi, n_inst = 0;
  const char *first_fname = NULL;
  if (ti < 1 || ti > rows(w, T_TypeDef)) return 0;
  if (strcmp(typedef_extends_name(cx, ti), "ValueType") != 0) return 0;
  typedef_field_range(cx, ti, &fs, &fe);
  for (fi = fs; fi < fe; fi++) {
    const uint8_t *fr = w->tdata[T_Field] + (size_t)(fi - 1) * w->rsz[T_Field];
    if (ru16(fr) & 0x10u) continue; /* static */
    if (n_inst == 0) first_fname = str_at(w, ridx(fr + 2, S));
    n_inst++;
  }
  if (n_inst == 0) return 0;
  if (n_inst == 1 && first_fname && strcmp(first_fname, "Value") == 0) return 0;
  return 1;
}

/* TypeDef of the struct a field signature refers to (through PTR / ARRAY /
 * SZARRAY), or 0. */
static uint32_t closure_field_target(StructSizeCtx *cx, const uint8_t *sig,
                                     uint32_t sig_len, uint32_t parent_td) {
  const uint8_t *p = sig, *end = sig + sig_len;
  uint32_t coded, tag, tidx;
  if (p >= end || *p++ != 0x06u) return 0; /* FIELD */
  for (;;) {
    uint8_t et;
    if (p >= end) return 0;
    et = *p++;
    if (et == 0x1fu || et == 0x20u) { /* CMOD_REQD / CMOD_OPT token */
      if (dec_u(&p, end, &coded)) return 0;
      continue;
    }
    if (et == 0x0fu || et == 0x14u || et == 0x1du) continue; /* PTR / ARRAY / SZARRAY */
    if (et != 0x11u) return 0;                                 /* VALUETYPE only */
    break;
  }
  if (dec_u(&p, end, &coded)) return 0;
  tag = coded & 3u;
  tidx = coded >> 2;
  if (tag == 0u && tidx >= 1u && tidx <= rows(cx->w, T_TypeDef)) return tidx;
  if (tag == 1u && tidx >= 1u && tidx <= rows(cx->w, T_TypeRef)) {
    const uint8_t *tr =
        cx->w->tdata[T_TypeRef] + (size_t)(tidx - 1) * cx->w->rsz[T_TypeRef];
    const char *rname;
    uint32_t ni, n_nested = rows(cx->w, T_NestedClass);
    tr += cx->resolution_scope_sz;
    rname = str_at(cx->w, ridx(tr, ssz(cx->w)));
    for (ni = 0; ni < n_nested; ni++) {
      const uint8_t *nrow =
          cx->w->tdata[T_NestedClass] + (size_t)ni * cx->w->rsz[T_NestedClass];
      uint32_t nested = ridx(nrow, cx->nested_idx_sz);
      uint32_t encl = ridx(nrow + cx->nested_idx_sz, cx->nested_idx_sz);
      if (encl == parent_td && strcmp(typedef_name_at(cx->w, nested), rname) == 0)
        return nested;
    }
    return resolve_typeref_to_typedef_arch(cx->w, tidx, cx->typedef_arch, cx->arch_mask);
  }
  return 0;
}

static void closure_visit(StructSizeCtx *cx, uint32_t ti, int remaining,
                          int *best, uint8_t *ref_td) {
  const Winmd *w = cx->w;
  uint32_t S = ssz(w), B = bsz(w), fs, fe, fi;
  if (remaining <= 0 || best[ti] >= remaining) return;
  best[ti] = remaining;
  typedef_field_range(cx, ti, &fs, &fe);
  for (fi = fs; fi < fe; fi++) {
    const uint8_t *fr = w->tdata[T_Field] + (size_t)(fi - 1) * w->rsz[T_Field];
    uint32_t sig_len = 0, t;
    const uint8_t *sig;
    if (ru16(fr) & 0x10u) continue; /* static */
    sig = blob_at(w, ridx(fr + 2 + S, B), &sig_len);
    if (!sig) continue;
    t = closure_field_target(cx, sig, sig_len, ti);
    if (t == 0 || t == ti || !closure_is_struct(cx, t)) continue;
    if (cx->typedef_arch && !arch_matches(cx->typedef_arch[t], cx->arch_mask)) continue;
    if (closure_is_anon(typedef_name_at(w, t))) {
      closure_visit(cx, t, remaining, best, ref_td);
    } else {
      ref_td[t] = 1u;
      closure_visit(cx, t, remaining - 1, best, ref_td);
    }
  }
}

static void expand_struct_closure(StructSizeCtx *cx, uint8_t *ref_td,
                                  char **lfilt, int nl, int depth) {
  uint32_t ntdef = rows(cx->w, T_TypeDef), ti;
  uint8_t *roots;
  int *best;
  int k;
  if (nl > 0) {
    for (ti = 1; ti <= ntdef; ti++) {
      const char *tname = typedef_name_at(cx->w, ti);
      if (cx->typedef_arch && !arch_matches(cx->typedef_arch[ti], cx->arch_mask)) continue;
      for (k = 0; k < nl; k++)
        if (strcmp(tname, lfilt[k]) == 0 && closure_is_struct(cx, ti)) ref_td[ti] = 1u;
    }
  }
  if (depth <= 0) return;
  if (depth > 8) depth = 8;
  roots = (uint8_t *)malloc((size_t)ntdef + 1u);
  best = (int *)malloc(((size_t)ntdef + 1u) * sizeof(int));
  if (!roots || !best) { free(roots); free(best); return; }
  memcpy(roots, ref_td, (size_t)ntdef + 1u);
  for (ti = 0; ti <= ntdef; ti++) best[ti] = -1;
  for (ti = 1; ti <= ntdef; ti++)
    if (roots[ti] && closure_is_struct(cx, ti))
      closure_visit(cx, ti, depth, best, ref_td);
  free(roots);
  free(best);
}

static int cmp_const_ent(const void *a, const void *b) {
  const ConstEnt *x = (const ConstEnt *)a;
  const ConstEnt *y = (const ConstEnt *)b;
  return strcmp(x->name, y->name);
}

static int decode_constant_row(const Winmd *w, uint32_t ci, uint32_t has_const_sz,
                               const char **ty_out, char **val_out) {
  const uint8_t *row = w->tdata[T_Constant] + (size_t)(ci - 1) * w->rsz[T_Constant];
  uint8_t ctype = row[0];
  uint32_t B = bsz(w);
  uint32_t val_idx = ridx(row + 2 + has_const_sz, B);
  uint32_t blen = 0;
  const uint8_t *blob = blob_at(w, val_idx, &blen);
  char buf[64];
  if (!blob) return -1;
  switch (ctype) {
    case 4: /* I1 */
      if (blen < 1) return -1;
      *ty_out = "i32";
      snprintf(buf, sizeof buf, "%d", (int)(int8_t)blob[0]);
      *val_out = strdup(buf);
      return *val_out ? 0 : -1;
    case 5: /* U1 */
      if (blen < 1) return -1;
      *ty_out = "u32";
      snprintf(buf, sizeof buf, "%u", (unsigned)blob[0]);
      *val_out = strdup(buf);
      return *val_out ? 0 : -1;
    case 6: /* I2 */
      if (blen < 2) return -1;
      *ty_out = "i32";
      snprintf(buf, sizeof buf, "%d", (int)(int16_t)ru16(blob));
      *val_out = strdup(buf);
      return *val_out ? 0 : -1;
    case 7: /* U2 */
      if (blen < 2) return -1;
      *ty_out = "u32";
      snprintf(buf, sizeof buf, "%u", (unsigned)ru16(blob));
      *val_out = strdup(buf);
      return *val_out ? 0 : -1;
    case 8: /* I4 */
      if (blen < 4) return -1;
      *ty_out = "i32";
      snprintf(buf, sizeof buf, "%d", (int)(int32_t)ru32(blob));
      *val_out = strdup(buf);
      return *val_out ? 0 : -1;
    case 9: /* U4 */
      if (blen < 4) return -1;
      *ty_out = "u32";
      snprintf(buf, sizeof buf, "%u", (unsigned)ru32(blob));
      *val_out = strdup(buf);
      return *val_out ? 0 : -1;
    case 10: { /* I8 */
      uint64_t u;
      int64_t v;
      if (blen < 8) return -1;
      u = (uint64_t)ru32(blob) | ((uint64_t)ru32(blob + 4) << 32);
      v = (int64_t)u;
      *ty_out = "i64";
      snprintf(buf, sizeof buf, "%lld", (long long)v);
      *val_out = strdup(buf);
      return *val_out ? 0 : -1;
    }
    case 11: { /* U8 */
      uint64_t u;
      if (blen < 8) return -1;
      u = (uint64_t)ru32(blob) | ((uint64_t)ru32(blob + 4) << 32);
      *ty_out = "u64";
      snprintf(buf, sizeof buf, "%llu", (unsigned long long)u);
      *val_out = strdup(buf);
      return *val_out ? 0 : -1;
    }
    case 12: { /* R4 */
      float f;
      uint32_t u;
      if (blen < 4) return -1;
      u = ru32(blob);
      memcpy(&f, &u, 4);
      *ty_out = "f32";
      snprintf(buf, sizeof buf, "%.9g", (double)f);
      *val_out = strdup(buf);
      return *val_out ? 0 : -1;
    }
    case 13: { /* R8 */
      double d;
      uint64_t u;
      if (blen < 8) return -1;
      u = (uint64_t)ru32(blob) | ((uint64_t)ru32(blob + 4) << 32);
      memcpy(&d, &u, 8);
      *ty_out = "f64";
      snprintf(buf, sizeof buf, "%.17g", d);
      *val_out = strdup(buf);
      return *val_out ? 0 : -1;
    }
    case 14: { /* STRING (UTF-16LE -> UTF-8) */
      uint32_t nu = blen / 2u, k;
      char *s = (char *)malloc((size_t)nu * 3u + 1u);
      size_t o = 0;
      if (!s) return -1;
      for (k = 0; k < nu; k++) {
        uint16_t u = (uint16_t)ru16(blob + (size_t)k * 2u);
        if (u < 0x80u) {
          s[o++] = (char)u;
        } else if (u < 0x800u) {
          s[o++] = (char)(0xc0u | (u >> 6));
          s[o++] = (char)(0x80u | (u & 0x3fu));
        } else {
          s[o++] = (char)(0xe0u | (u >> 12));
          s[o++] = (char)(0x80u | ((u >> 6) & 0x3fu));
          s[o++] = (char)(0x80u | (u & 0x3fu));
        }
      }
      s[o] = 0;
      *ty_out = "str";
      *val_out = s;
      return 0;
    }
    default:
      return -1;
  }
}

static int const_ent_push_unique(ConstEnt **arr, uint32_t *len, uint32_t *cap,
                                 const char *name, const char *ty,
                                 char *val) {
  uint32_t j;
  for (j = 0; j < *len; j++) {
    if (strcmp((*arr)[j].name, name) == 0) {
      free(val);
      return 0;
    }
  }
  if (*len == *cap) {
    uint32_t ncap = *cap ? (*cap) * 2u : 32u;
    ConstEnt *nb = (ConstEnt *)realloc(*arr, (size_t)ncap * sizeof(ConstEnt));
    if (!nb) { free(val); return -1; }
    *arr = nb;
    *cap = ncap;
  }
  (*arr)[*len].name = name;
  (*arr)[*len].ty = ty;
  (*arr)[*len].value = val;
  (*len)++;
  return 1;
}

static void free_const_ents(ConstEnt *arr, uint32_t n) {
  uint32_t i;
  if (!arr) return;
  for (i = 0; i < n; i++) free(arr[i].value);
  free(arr);
}

static ConstEnt *extract_constants(const Winmd *w, char **cfilt, int nc,
                                   char **efilt, int ne, uint32_t *out_n,
                                   const uint32_t *typedef_arch,
                                   uint32_t arch_mask) {
  uint32_t nfields = rows(w, T_Field);
  uint32_t nconsts = rows(w, T_Constant);
  uint32_t ntdef = rows(w, T_TypeDef);
  uint32_t S = ssz(w);
  uint32_t has_const_sz = coded_sz(max3(nfields, rows(w, T_Param), 0), 2);
  uint32_t *const_of_field = NULL;
  ConstEnt *out = NULL;
  uint32_t len = 0, cap = 0, i;
  *out_n = 0;
  if ((nc <= 0 && ne <= 0) || nfields == 0 || nconsts == 0) return NULL;
  const_of_field = (uint32_t *)calloc(nfields + 1u, sizeof(uint32_t));
  if (!const_of_field) return NULL;
  for (i = 0; i < nconsts; i++) {
    const uint8_t *row = w->tdata[T_Constant] + (size_t)i * w->rsz[T_Constant];
    uint32_t parent = ridx(row + 2, has_const_sz);
    uint32_t tag = parent & 3u;
    uint32_t pidx = parent >> 2;
    if (tag == 0u && pidx >= 1u && pidx <= nfields) {
      const_of_field[pidx] = i + 1u;
    }
  }
  /* 1. Extract all literal fields of allowlisted [enums] TypeDefs. */
  if (ne > 0) {
    uint32_t tdef_or_ref_sz =
        coded_sz(max3(ntdef, rows(w, T_TypeRef), 0), 2);
    uint32_t field_list_sz = nfields < (1u << 16) ? 2u : 4u;
    for (i = 1; i <= ntdef; i++) {
      const char *tname = typedef_name_at(w, i);
      const uint8_t *td;
      uint32_t fs, fe, fi;
      if (typedef_arch && !arch_matches(typedef_arch[i], arch_mask)) continue;
      if (wanted_idx(tname, efilt, ne) < 0) continue;
      td = w->tdata[T_TypeDef] + (size_t)(i - 1) * w->rsz[T_TypeDef];
      fs = ridx(td + 4 + S + S + tdef_or_ref_sz, field_list_sz);
      if (i < ntdef) {
        const uint8_t *ntd = w->tdata[T_TypeDef] + (size_t)i * w->rsz[T_TypeDef];
        fe = ridx(ntd + 4 + S + S + tdef_or_ref_sz, field_list_sz);
      } else {
        fe = nfields + 1u;
      }
      for (fi = fs; fi < fe && fi <= nfields; fi++) {
        const uint8_t *fr = w->tdata[T_Field] + (size_t)(fi - 1) * w->rsz[T_Field];
        uint32_t fflags = ru16(fr);
        uint32_t crow = const_of_field[fi];
        const char *fname, *ty = NULL;
        char *val = NULL;
        if (!(fflags & 0x40u) || crow == 0) continue; /* not Literal / no Constant */
        fname = str_at(w, ridx(fr + 2, S));
        if (!fname || !fname[0]) continue;
        if (decode_constant_row(w, crow, has_const_sz, &ty, &val) != 0) continue;
        if (const_ent_push_unique(&out, &len, &cap, fname, ty, val) < 0) {
          free(const_of_field);
          free_const_ents(out, len);
          return NULL;
        }
      }
    }
  }
  /* 2. Extract allowlisted [constants] by Field name. */
  if (nc > 0) {
    int found_n = 0;
    for (i = 1; i <= nfields; i++) {
      const uint8_t *fr;
      uint32_t fflags, crow = const_of_field[i];
      const char *fname, *ty = NULL;
      char *val = NULL;
      int r;
      if (crow == 0) continue;
      fr = w->tdata[T_Field] + (size_t)(i - 1) * w->rsz[T_Field];
      fflags = ru16(fr);
      if (!(fflags & 0x40u)) continue; /* Literal */
      fname = str_at(w, ridx(fr + 2, S));
      if (wanted_idx(fname, cfilt, nc) < 0) continue;
      if (decode_constant_row(w, crow, has_const_sz, &ty, &val) != 0) continue;
      r = const_ent_push_unique(&out, &len, &cap, fname, ty, val);
      if (r < 0) {
        free(const_of_field);
        free_const_ents(out, len);
        return NULL;
      }
      if (r > 0) {
        found_n++;
        if (found_n >= nc) break;
      }
    }
  }
  free(const_of_field);
  if (len == 0) {
    free(out);
    return NULL;
  }
  qsort(out, len, sizeof(ConstEnt), cmp_const_ent);
  *out_n = len;
  return out;
}

/* ---------- COM Interface extraction ---------- */

typedef struct {
  uint32_t data1;
  uint16_t data2;
  uint16_t data3;
  uint8_t data4[8];
  int has_guid;
} ComGuid;

typedef struct {
  uint32_t slot;
  const char *name;
  uint32_t sig_idx;
  uint32_t param_start;
  uint32_t param_end;
} ComMethodEnt;

typedef struct {
  uint32_t td_idx;
  const char *name;
  const char *ns;
  const char *base;
  ComGuid guid;
  ComMethodEnt *methods;
  uint32_t nmethods;
  uint32_t cap;
} ComIfaceEnt;

static const char *typedef_ns_at(const Winmd *w, uint32_t idx) {
  const uint8_t *td;
  uint32_t S = ssz(w);
  if (idx < 1 || idx > rows(w, T_TypeDef)) return "";
  td = w->tdata[T_TypeDef] + (size_t)(idx - 1) * w->rsz[T_TypeDef];
  return str_at(w, ridx(td + 4 + S, S));
}

static const char *typeref_name_at(const Winmd *w, uint32_t idx) {
  const uint8_t *tr;
  uint32_t S = ssz(w);
  uint32_t rscope;
  if (idx < 1 || idx > rows(w, T_TypeRef)) return "";
  rscope = coded_sz(
      max3(max2(rows(w, T_Module), rows(w, T_ModuleRef)), rows(w, T_AssemblyRef),
           rows(w, T_TypeRef)),
      2);
  tr = w->tdata[T_TypeRef] + (size_t)(idx - 1) * w->rsz[T_TypeRef];
  return str_at(w, ridx(tr + rscope, S));
}

static const char *typedef_extends_name_raw(const Winmd *w, uint32_t idx) {
  const uint8_t *td;
  uint32_t S = ssz(w);
  uint32_t tdef_or_ref = coded_sz(max3(rows(w, T_TypeDef), rows(w, T_TypeRef), 0), 2);
  uint32_t ext, tag, eidx;
  if (idx < 1 || idx > rows(w, T_TypeDef)) return "";
  td = w->tdata[T_TypeDef] + (size_t)(idx - 1) * w->rsz[T_TypeDef];
  ext = ridx(td + 4 + S + S, tdef_or_ref);
  tag = ext & 3u;
  eidx = ext >> 2;
  if (tag == 0u && eidx >= 1u && eidx <= rows(w, T_TypeDef))
    return typedef_name_at(w, eidx);
  if (tag == 1u && eidx >= 1u && eidx <= rows(w, T_TypeRef))
    return typeref_name_at(w, eidx);
  return "";
}

static const char *enum_underlying_kind(const Winmd *w, uint32_t td_idx) {
  uint32_t ntdef = rows(w, T_TypeDef);
  uint32_t nfields = rows(w, T_Field);
  uint32_t S = ssz(w), B = bsz(w);
  uint32_t tdef_or_ref = coded_sz(max3(ntdef, rows(w, T_TypeRef), 0), 2);
  uint32_t field_list_sz = nfields < (1u << 16) ? 2u : 4u;
  const uint8_t *td;
  uint32_t fs, fe, fi;
  if (td_idx < 1 || td_idx > ntdef || nfields == 0) return "i4";
  td = w->tdata[T_TypeDef] + (size_t)(td_idx - 1) * w->rsz[T_TypeDef];
  fs = ridx(td + 4 + S + S + tdef_or_ref, field_list_sz);
  if (td_idx < ntdef) {
    const uint8_t *ntd = w->tdata[T_TypeDef] + (size_t)td_idx * w->rsz[T_TypeDef];
    fe = ridx(ntd + 4 + S + S + tdef_or_ref, field_list_sz);
  } else {
    fe = nfields + 1u;
  }
  for (fi = fs; fi < fe && fi <= nfields; fi++) {
    const uint8_t *fr = w->tdata[T_Field] + (size_t)(fi - 1) * w->rsz[T_Field];
    uint32_t fflags = ru16(fr);
    uint32_t sig_idx, blen = 0;
    const uint8_t *blob;
    const char *sn;
    if (fflags & 0x10u) continue; /* static */
    sig_idx = ridx(fr + 2 + S, B);
    blob = blob_at(w, sig_idx, &blen);
    if (blob && blen >= 2 && blob[0] == 0x06u) {
      sn = et_name(blob[1]);
      if (sn) return sn;
    }
  }
  return "i4";
}

static void typedef_method_range(const Winmd *w, uint32_t ti,
                                 uint32_t *ms_out, uint32_t *me_out) {
  uint32_t ntdef = rows(w, T_TypeDef);
  uint32_t nmethods = rows(w, T_MethodDef);
  uint32_t S = ssz(w);
  uint32_t tdef_or_ref = coded_sz(max3(ntdef, rows(w, T_TypeRef), 0), 2);
  uint32_t field_list_sz = rows(w, T_Field) < (1u << 16) ? 2u : 4u;
  uint32_t method_list_sz = nmethods < (1u << 16) ? 2u : 4u;
  uint32_t off = 4 + S + S + tdef_or_ref + field_list_sz;
  const uint8_t *td = w->tdata[T_TypeDef] + (size_t)(ti - 1) * w->rsz[T_TypeDef];
  *ms_out = ridx(td + off, method_list_sz);
  if (ti < ntdef) {
    const uint8_t *ntd = w->tdata[T_TypeDef] + (size_t)ti * w->rsz[T_TypeDef];
    *me_out = ridx(ntd + off, method_list_sz);
  } else {
    *me_out = nmethods + 1u;
  }
}

static int com_iface_push_method(ComIfaceEnt *ent, uint32_t slot,
                                 const char *name, uint32_t sig_idx,
                                 uint32_t param_start, uint32_t param_end) {
  if (ent->nmethods == ent->cap) {
    uint32_t ncap = ent->cap ? ent->cap * 2u : 16u;
    ComMethodEnt *nb =
        (ComMethodEnt *)realloc(ent->methods, (size_t)ncap * sizeof(ComMethodEnt));
    if (!nb) return -1;
    ent->methods = nb;
    ent->cap = ncap;
  }
  ent->methods[ent->nmethods].slot = slot;
  ent->methods[ent->nmethods].name = name;
  ent->methods[ent->nmethods].sig_idx = sig_idx;
  ent->methods[ent->nmethods].param_start = param_start;
  ent->methods[ent->nmethods].param_end = param_end;
  ent->nmethods++;
  return 0;
}

static void collect_vtable_methods(const Winmd *w, const uint32_t *base_of,
                                   uint32_t td_idx, ComIfaceEnt *ent,
                                   int depth) {
  uint32_t ntdef = rows(w, T_TypeDef);
  uint32_t nmethods = rows(w, T_MethodDef);
  uint32_t S = ssz(w), B = bsz(w);
  uint32_t param_idx_sz = rows(w, T_Param) < (1u << 16) ? 2u : 4u;
  uint32_t ms = 0, me = 0, mi;
  if (depth > 32 || td_idx < 1u || td_idx > ntdef) return;
  if (base_of[td_idx] != 0u) {
    collect_vtable_methods(w, base_of, base_of[td_idx], ent, depth + 1);
  }
  typedef_method_range(w, td_idx, &ms, &me);
  for (mi = ms; mi < me && mi <= nmethods; mi++) {
    const uint8_t *row = w->tdata[T_MethodDef] + (size_t)(mi - 1u) * w->rsz[T_MethodDef];
    uint32_t name_idx, sig_idx, param_start, param_end;
    const char *mname;
    row += 8;
    name_idx = ridx(row, S); row += S;
    sig_idx = ridx(row, B); row += B;
    param_start = ridx(row, param_idx_sz);
    if (mi < nmethods) {
      const uint8_t *nrow = w->tdata[T_MethodDef] + (size_t)mi * w->rsz[T_MethodDef];
      nrow += 8 + S + B;
      param_end = ridx(nrow, param_idx_sz);
    } else {
      param_end = rows(w, T_Param) + 1u;
    }
    mname = str_at(w, name_idx);
    if (com_iface_push_method(ent, ent->nmethods, mname, sig_idx,
                              param_start, param_end) != 0)
      return;
  }
}

static int cmp_com_iface_name(const void *a, const void *b) {
  const ComIfaceEnt *x = (const ComIfaceEnt *)a;
  const ComIfaceEnt *y = (const ComIfaceEnt *)b;
  return strcmp(x->name ? x->name : "", y->name ? y->name : "");
}

static void free_com_interfaces(ComIfaceEnt *ifaces, uint32_t n) {
  uint32_t i;
  if (!ifaces) return;
  for (i = 0; i < n; i++) free(ifaces[i].methods);
  free(ifaces);
}

static ComIfaceEnt *extract_com_interfaces(const Winmd *w, char **ifilt, int ni,
                                           uint32_t *out_n,
                                           const uint32_t *typedef_arch,
                                           uint32_t arch_mask) {
  uint32_t ntdef = rows(w, T_TypeDef);
  uint32_t i;
  ComIfaceEnt *out = NULL;
  uint32_t len = 0, cap = 0;
  uint32_t *base_of = NULL;
  uint32_t *want_slot = NULL;
  *out_n = 0;
  if (ni <= 0 || ntdef == 0) return NULL;

  want_slot = (uint32_t *)calloc(ntdef + 1u, sizeof(uint32_t));
  base_of = (uint32_t *)calloc(ntdef + 1u, sizeof(uint32_t));
  if (!want_slot || !base_of) {
    free(want_slot);
    free(base_of);
    return NULL;
  }

  /* 1. Find matching interface TypeDefs (tdInterface = 0x20). */
  for (i = 1; i <= ntdef; i++) {
    const uint8_t *td = w->tdata[T_TypeDef] + (size_t)(i - 1u) * w->rsz[T_TypeDef];
    uint32_t flags = ru32(td);
    const char *tname;
    uint32_t j;
    int dup = 0;
    if ((flags & 0x20u) == 0u) continue;
    if (typedef_arch && !arch_matches(typedef_arch[i], arch_mask)) continue;
    tname = typedef_name_at(w, i);
    if (wanted_idx(tname, ifilt, ni) < 0) continue;
    for (j = 0; j < len; j++) {
      if (strcmp(out[j].name, tname) == 0) {
        dup = 1;
        break;
      }
    }
    if (dup) continue;
    if (len == cap) {
      uint32_t ncap = cap ? cap * 2u : 16u;
      ComIfaceEnt *nb =
          (ComIfaceEnt *)realloc(out, (size_t)ncap * sizeof(ComIfaceEnt));
      if (!nb) {
        free_com_interfaces(out, len);
        free(want_slot);
        free(base_of);
        return NULL;
      }
      out = nb;
      cap = ncap;
    }
    memset(&out[len], 0, sizeof(ComIfaceEnt));
    out[len].td_idx = i;
    out[len].name = tname;
    out[len].ns = typedef_ns_at(w, i);
    out[len].base = "";
    want_slot[i] = len + 1u; /* 1-based index into out */
    len++;
  }

  if (len == 0) {
    free(want_slot);
    free(base_of);
    free(out);
    return NULL;
  }

  /* 2. Build base_of[td_idx] from InterfaceImpl table (first base interface). */
  {
    uint32_t nimpl = rows(w, T_InterfaceImpl);
    uint32_t td_sz = ntdef < (1u << 16) ? 2u : 4u;
    uint32_t tdef_or_ref = coded_sz(max3(ntdef, rows(w, T_TypeRef), 0), 2);
    for (i = 0; i < nimpl; i++) {
      const uint8_t *row = w->tdata[T_InterfaceImpl] + (size_t)i * w->rsz[T_InterfaceImpl];
      uint32_t cls = ridx(row, td_sz);
      uint32_t iface = ridx(row + td_sz, tdef_or_ref);
      uint32_t itag = iface & 3u;
      uint32_t iidx = iface >> 2;
      if (cls < 1u || cls > ntdef || base_of[cls] != 0u) continue;
      if (itag == 0u && iidx >= 1u && iidx <= ntdef) {
        base_of[cls] = iidx;
      } else if (itag == 1u && iidx >= 1u && iidx <= rows(w, T_TypeRef)) {
        const char *rname = typeref_name_at(w, iidx);
        uint32_t k;
        for (k = 1; k <= ntdef; k++) {
          const uint8_t *ktd = w->tdata[T_TypeDef] + (size_t)(k - 1u) * w->rsz[T_TypeDef];
          if ((ru32(ktd) & 0x20u) != 0u && strcmp(typedef_name_at(w, k), rname) == 0) {
            base_of[cls] = k;
            break;
          }
        }
      }
    }
  }

  /* 3. Extract [Guid(...)] CustomAttribute for all wanted interfaces in one pass. */
  {
    uint32_t nca = rows(w, T_CustomAttribute);
    uint32_t hca_max = max3(rows(w, T_MethodDef), rows(w, T_Field), rows(w, T_TypeRef));
    uint32_t has_ca, ca_type, mrp_sz, B = bsz(w);
    uint32_t guid_attr_ms = 0, guid_attr_me = 0;
    hca_max = max3(hca_max, ntdef, rows(w, T_Param));
    hca_max = max3(hca_max, rows(w, T_Module), rows(w, T_ModuleRef));
    hca_max = max3(hca_max, rows(w, T_Assembly), rows(w, T_AssemblyRef));
    hca_max = max3(hca_max, rows(w, T_InterfaceImpl), rows(w, T_MemberRef));
    hca_max = max2(hca_max, rows(w, T_Constant));
    has_ca = coded_sz(hca_max, 5);
    ca_type = coded_sz(max2(rows(w, T_MethodDef), rows(w, T_MemberRef)), 3);
    mrp_sz = coded_sz(
        max3(max2(ntdef, rows(w, T_TypeRef)),
             max2(rows(w, T_ModuleRef), rows(w, T_MethodDef)), 0),
        3);
    /* Locate GuidAttribute TypeDef if defined in this winmd. */
    for (i = 1; i <= ntdef; i++) {
      if (strcmp(typedef_name_at(w, i), "GuidAttribute") == 0) {
        typedef_method_range(w, i, &guid_attr_ms, &guid_attr_me);
        break;
      }
    }
    for (i = 0; i < nca; i++) {
      const uint8_t *row = w->tdata[T_CustomAttribute] + (size_t)i * w->rsz[T_CustomAttribute];
      uint32_t parent = ridx(row, has_ca);
      uint32_t ptag = parent & 0x1fu;
      uint32_t pidx = parent >> 5;
      uint32_t slot1, catype, ctag, cidx, val_idx, blen = 0;
      const uint8_t *blob;
      int is_guid = 0;
      if (ptag != 3u || pidx < 1u || pidx > ntdef) continue;
      slot1 = want_slot[pidx];
      if (slot1 == 0u) continue;
      catype = ridx(row + has_ca, ca_type);
      ctag = catype & 7u;
      cidx = catype >> 3;
      if (ctag == 3u && cidx >= 1u && cidx <= rows(w, T_MemberRef)) {
        const uint8_t *mr = w->tdata[T_MemberRef] + (size_t)(cidx - 1u) * w->rsz[T_MemberRef];
        uint32_t mcls = ridx(mr, mrp_sz);
        uint32_t mtag = mcls & 7u;
        uint32_t midx = mcls >> 3;
        if (mtag == 0u && midx >= 1u && midx <= ntdef &&
            strcmp(typedef_name_at(w, midx), "GuidAttribute") == 0)
          is_guid = 1;
        else if (mtag == 1u && midx >= 1u && midx <= rows(w, T_TypeRef) &&
                 strcmp(typeref_name_at(w, midx), "GuidAttribute") == 0)
          is_guid = 1;
      } else if (ctag == 2u && guid_attr_ms != 0u &&
                 cidx >= guid_attr_ms && cidx < guid_attr_me) {
        is_guid = 1;
      }
      if (!is_guid) continue;
      val_idx = ridx(row + has_ca + ca_type, B);
      blob = blob_at(w, val_idx, &blen);
      if (blob && blen >= 18u && blob[0] == 0x01u && blob[1] == 0x00u) {
        ComGuid *g = &out[slot1 - 1u].guid;
        g->data1 = ru32(blob + 2);
        g->data2 = (uint16_t)ru16(blob + 6);
        g->data3 = (uint16_t)ru16(blob + 8);
        memcpy(g->data4, blob + 10, 8);
        g->has_guid = 1;
      }
    }
  }

  /* 4. Walk inheritance chain to build full 0-based vtable for each interface. */
  for (i = 0; i < len; i++) {
    uint32_t td_idx = out[i].td_idx;
    if (base_of[td_idx] != 0u) {
      out[i].base = typedef_name_at(w, base_of[td_idx]);
    }
    collect_vtable_methods(w, base_of, td_idx, &out[i], 0);
  }

  free(want_slot);
  free(base_of);
  qsort(out, len, sizeof(ComIfaceEnt), cmp_com_iface_name);
  *out_n = len;
  return out;
}

/* Mark TypeDefs referenced by the selected COM interfaces' vtable signatures
 * (by-value struct params/returns, struct pointers) so they get struct_sizes
 * / struct_offsets like flat-function signatures do. */
static void collect_com_sig_typedefs(const Winmd *w, char **ifilt, int ni,
                                     uint8_t *ref_td, uint32_t ntdef,
                                     const uint32_t *typedef_arch,
                                     uint32_t arch_mask) {
  uint32_t nif = 0, j, k;
  ComIfaceEnt *ifaces;
  if (ni <= 0) return;
  ifaces = extract_com_interfaces(w, ifilt, ni, &nif, typedef_arch, arch_mask);
  if (!ifaces) return;
  for (j = 0; j < nif; j++)
    for (k = 0; k < ifaces[j].nmethods; k++)
      collect_sig_typedefs(w, ifaces[j].methods[k].sig_idx, ref_td, ntdef,
                           typedef_arch, arch_mask);
  free_com_interfaces(ifaces, nif);
}

/* ---------- Resolved signature types (shared by JSON + WIR, flat + COM) ----------
 *
 * Pointer-ness comes only from the signature (ELEMENT_TYPE_PTR / BYREF); named
 * types are resolved through TypeDef metadata instead of their spelling:
 *   - enums (extends System.Enum)          -> underlying primitive, name kept
 *   - [NativeTypedef] single-field 'Value' -> the field type, name kept
 *       (PSTR -> ptr u1, HANDLE -> isize, BOOL -> i4, LPARAM -> isize, ...)
 *   - delegates (extends MulticastDelegate) -> "fnptr" (a code address)
 *   - everything else                       -> valuetype / class with its name
 * Param rows contribute flags: In=0x1, Out=0x2, Optional=0x10 (ECMA
 * ParamAttributes) plus PARAM_FLAG_RESERVED for [Reserved] (must be NULL/0)
 * and PARAM_FLAG_ARRAY for [NativeArrayInfo] / [MemorySize] buffers. */

#define PARAM_FLAG_RESERVED 0x10000u
/* [NativeArrayInfo] / [MemorySize]: the pointer is a caller-sized buffer,
 * never a single scalar. */
#define PARAM_FLAG_ARRAY 0x20000u
#define PARAM_FLAG_RAII_CLOSE_HANDLE 0x40000u
#define PARAM_FLAG_DO_NOT_RELEASE 0x80000u
#define PARAM_FLAG_COM_OUT_PTR 0x100000u

static void wir_u8(Buf *b, uint8_t v) { bputc(b, (char)v); }
static void wir_u16(Buf *b, uint16_t v) {
  wir_u8(b, (uint8_t)(v & 0xff));
  wir_u8(b, (uint8_t)((v >> 8) & 0xff));
}
static void wir_u32(Buf *b, uint32_t v) {
  wir_u8(b, (uint8_t)(v & 0xff));
  wir_u8(b, (uint8_t)((v >> 8) & 0xff));
  wir_u8(b, (uint8_t)((v >> 16) & 0xff));
  wir_u8(b, (uint8_t)((v >> 24) & 0xff));
}
static void wir_str(Buf *b, const char *s) {
  uint32_t n = s ? (uint32_t)strlen(s) : 0;
  uint32_t i;
  wir_u32(b, n);
  for (i = 0; i < n; i++) wir_u8(b, (uint8_t)s[i]);
}
static void buf_append(Buf *dst, const Buf *src) {
  size_t i;
  for (i = 0; i < src->len; i++) bputc(dst, src->data[i]);
}

/* Per-winmd memo (TypeRef -> TypeDef, Param -> reserved). Keyed by table shape + arch. */
static uint32_t *g_tr_memo = NULL;       /* 1-based; 0 unset, 0xffffffff none */
static uint8_t *g_param_reserved = NULL;  /* 1-based Param rows */
static uint8_t *g_typedef_raii_close = NULL; /* 1-based TypeDef rows */
static uint32_t g_memo_key[5] = {0, 0, 0, 0, 0};
static const uint32_t *g_memo_typedef_arch = NULL;

static void memo_sync(const Winmd *w, uint32_t arch_mask) {
  uint32_t key[5];
  key[0] = rows(w, T_TypeRef); key[1] = rows(w, T_TypeDef);
  key[2] = rows(w, T_Param); key[3] = w->strings_sz;
  key[4] = arch_mask;
  if (memcmp(key, g_memo_key, sizeof(key)) == 0 && g_tr_memo) return;
  if (memcmp(key, g_memo_key, 4u * sizeof(uint32_t)) != 0) {
    free(g_param_reserved); free(g_typedef_raii_close);
    g_param_reserved = NULL;
    g_typedef_raii_close = NULL;
  }
  free(g_tr_memo);
  g_tr_memo = (uint32_t *)calloc((size_t)key[0] + 1u, sizeof(uint32_t));
  memcpy(g_memo_key, key, sizeof(key));
}

static uint32_t typeref_td_cached_arch(const Winmd *w, uint32_t tr,
                                       const uint32_t *typedef_arch,
                                       uint32_t arch_mask) {
  uint32_t td;
  memo_sync(w, arch_mask);
  if (tr < 1u || tr > rows(w, T_TypeRef)) return 0;
  if (!g_tr_memo) return resolve_typeref_to_typedef_arch(w, tr, typedef_arch, arch_mask);
  if (g_tr_memo[tr] == 0u) {
    td = resolve_typeref_to_typedef_arch(w, tr, typedef_arch, arch_mask);
    g_tr_memo[tr] = td ? td : 0xffffffffu;
  }
  return g_tr_memo[tr] == 0xffffffffu ? 0u : g_tr_memo[tr];
}

static uint32_t typeref_td_cached(const Winmd *w, uint32_t tr) {
  return typeref_td_cached_arch(w, tr, NULL, g_memo_key[4]);
}

/* Decode ECMA-335 CustomAttribute SerString argument; returns 1 if equal to `want`. */
static int ca_blob_eq_str(const Winmd *w, uint32_t val_idx, const char *want) {
  uint32_t blen = 0, slen = 0;
  const uint8_t *blob = blob_at(w, val_idx, &blen);
  const uint8_t *bp, *bend;
  size_t wlen = strlen(want);
  if (!blob || blen < 3u || blob[0] != 0x01u || blob[1] != 0x00u) return 0;
  bp = blob + 2;
  bend = blob + blen;
  if (bp >= bend || *bp == 0xffu) return 0;
  if (dec_u(&bp, bend, &slen)) return 0;
  return slen == wlen && (size_t)(bend - bp) >= wlen && memcmp(bp, want, wlen) == 0;
}

/* Build the Param attribute bitmap (1=[Reserved], 2=[NativeArrayInfo]/[MemorySize],
 * 4=[DoNotRelease]/non-CloseHandle RAIIFree, 8=[RAIIFree("CloseHandle")],
 * 16=[ComOutPtr]) and
 * TypeDef RAIIFree("CloseHandle") table in one CustomAttribute pass. */
static void build_param_reserved(const Winmd *w) {
  uint32_t nca = rows(w, T_CustomAttribute), np = rows(w, T_Param);
  uint32_t ntdef = rows(w, T_TypeDef);
  uint32_t hca_max, has_ca, ca_type, mrp_sz, B = bsz(w), i;
  memo_sync(w, g_memo_key[4]);
  if (g_param_reserved && g_typedef_raii_close) return;
  if (!g_param_reserved) g_param_reserved = (uint8_t *)calloc((size_t)np + 1u, 1u);
  if (!g_typedef_raii_close) g_typedef_raii_close = (uint8_t *)calloc((size_t)ntdef + 1u, 1u);
  if (!g_param_reserved || !g_typedef_raii_close) return;
  hca_max = max3(rows(w, T_MethodDef), rows(w, T_Field), rows(w, T_TypeRef));
  hca_max = max3(hca_max, ntdef, np);
  hca_max = max3(hca_max, rows(w, T_Module), rows(w, T_ModuleRef));
  hca_max = max3(hca_max, rows(w, T_Assembly), rows(w, T_AssemblyRef));
  hca_max = max3(hca_max, rows(w, T_InterfaceImpl), rows(w, T_MemberRef));
  hca_max = max2(hca_max, rows(w, T_Constant));
  has_ca = coded_sz(hca_max, 5);
  ca_type = coded_sz(max2(rows(w, T_MethodDef), rows(w, T_MemberRef)), 3);
  mrp_sz = coded_sz(max3(max2(ntdef, rows(w, T_TypeRef)),
                         max2(rows(w, T_ModuleRef), rows(w, T_MethodDef)), 0), 3);
  for (i = 0; i < nca; i++) {
    const uint8_t *row = w->tdata[T_CustomAttribute] + (size_t)i * w->rsz[T_CustomAttribute];
    uint32_t parent = ridx(row, has_ca);
    uint32_t ptag = parent & 0x1fu;
    uint32_t pidx = parent >> 5, catype, cidx;
    const char *aname = "";
    if (!((ptag == 4u && pidx >= 1u && pidx <= np) ||
          (ptag == 3u && pidx >= 1u && pidx <= ntdef))) continue;
    catype = ridx(row + has_ca, ca_type);
    cidx = catype >> 3;
    if ((catype & 7u) == 3u && cidx >= 1u && cidx <= rows(w, T_MemberRef)) {
      const uint8_t *mr = w->tdata[T_MemberRef] + (size_t)(cidx - 1u) * w->rsz[T_MemberRef];
      uint32_t mcls = ridx(mr, mrp_sz);
      uint32_t midx = mcls >> 3;
      if ((mcls & 7u) == 0u) aname = typedef_name_at(w, midx);
      else if ((mcls & 7u) == 1u) aname = typeref_name_at(w, midx);
    }
    if (ptag == 4u) {
      if (strcmp(aname, "ReservedAttribute") == 0) g_param_reserved[pidx] |= 1u;
      else if (strcmp(aname, "NativeArrayInfoAttribute") == 0 ||
               strcmp(aname, "MemorySizeAttribute") == 0)
        g_param_reserved[pidx] |= 2u;
      else if (strcmp(aname, "DoNotReleaseAttribute") == 0)
        g_param_reserved[pidx] |= 4u;
      else if (strcmp(aname, "RAIIFreeAttribute") == 0) {
        uint32_t val_idx = ridx(row + has_ca + ca_type, B);
        if (ca_blob_eq_str(w, val_idx, "CloseHandle")) g_param_reserved[pidx] |= 8u;
        else g_param_reserved[pidx] |= 4u;
      } else if (strcmp(aname, "ComOutPtrAttribute") == 0) {
        g_param_reserved[pidx] |= 16u;
      }
    } else if (ptag == 3u && strcmp(aname, "RAIIFreeAttribute") == 0) {
      uint32_t val_idx = ridx(row + has_ca + ca_type, B);
      if (ca_blob_eq_str(w, val_idx, "CloseHandle")) {
        g_typedef_raii_close[pidx] = 1u;
      }
    }
  }
}

static uint32_t param_flags_seq(const Winmd *w, uint32_t param_start,
                                uint32_t param_end, uint32_t seq) {
  uint32_t pi;
  for (pi = param_start; pi < param_end; pi++) {
    const uint8_t *prow;
    uint32_t flags;
    if (pi < 1 || pi > rows(w, T_Param)) continue;
    prow = w->tdata[T_Param] + (size_t)(pi - 1) * w->rsz[T_Param];
    if (ru16(prow + 2) != seq) continue;
    flags = ru16(prow);
    build_param_reserved(w);
    if (g_param_reserved && (g_param_reserved[pi] & 1u)) flags |= PARAM_FLAG_RESERVED;
    if (g_param_reserved && (g_param_reserved[pi] & 2u)) flags |= PARAM_FLAG_ARRAY;
    if (g_param_reserved && (g_param_reserved[pi] & 4u)) flags |= PARAM_FLAG_DO_NOT_RELEASE;
    if (g_param_reserved && (g_param_reserved[pi] & 8u)) flags |= PARAM_FLAG_RAII_CLOSE_HANDLE;
    if (g_param_reserved && (g_param_reserved[pi] & 16u)) flags |= PARAM_FLAG_COM_OUT_PTR;
    return flags;
  }
  return 0;
}

/* [NativeTypedef]-style struct: exactly one instance field named "Value".
 * Returns its field type signature (after the 0x06 FIELD prolog). */
static int native_typedef_value_sig(const Winmd *w, uint32_t td_idx,
                                    const uint8_t **sig, uint32_t *sig_len) {
  uint32_t ntdef = rows(w, T_TypeDef), nfields = rows(w, T_Field);
  uint32_t S = ssz(w), B = bsz(w);
  uint32_t tdef_or_ref = coded_sz(max3(ntdef, rows(w, T_TypeRef), 0), 2);
  uint32_t field_list_sz = nfields < (1u << 16) ? 2u : 4u;
  const uint8_t *td, *found = NULL;
  uint32_t fs, fe, fi, n_inst = 0, found_len = 0;
  if (td_idx < 1 || td_idx > ntdef || nfields == 0) return 0;
  td = w->tdata[T_TypeDef] + (size_t)(td_idx - 1) * w->rsz[T_TypeDef];
  fs = ridx(td + 4 + S + S + tdef_or_ref, field_list_sz);
  if (td_idx < ntdef) {
    const uint8_t *ntd = w->tdata[T_TypeDef] + (size_t)td_idx * w->rsz[T_TypeDef];
    fe = ridx(ntd + 4 + S + S + tdef_or_ref, field_list_sz);
  } else {
    fe = nfields + 1u;
  }
  for (fi = fs; fi < fe && fi <= nfields; fi++) {
    const uint8_t *fr = w->tdata[T_Field] + (size_t)(fi - 1) * w->rsz[T_Field];
    uint32_t blen = 0;
    const uint8_t *blob;
    if (ru16(fr) & 0x10u) continue; /* static */
    n_inst++;
    if (n_inst > 1u) return 0;
    if (strcmp(str_at(w, ridx(fr + 2, S)), "Value") != 0) return 0;
    blob = blob_at(w, ridx(fr + 2 + S, B), &blen);
    if (!blob || blen < 2 || blob[0] != 0x06u) return 0;
    found = blob + 1; found_len = blen - 1;
  }
  if (n_inst != 1u || !found) return 0;
  *sig = found; *sig_len = found_len;
  return 1;
}

/* mode 0 = JSON, 1 = WIR. */
static void tw_leaf(Buf *b, int mode, const char *kind, const char *name) {
  if (mode) {
    wir_str(b, kind); wir_str(b, name ? name : ""); wir_u8(b, 0);
  } else {
    bputs(b, "{\"kind\":"); bputj(b, kind);
    if (name && name[0]) { bputs(b, ",\"name\":"); bputj(b, name); }
    bputc(b, '}');
  }
}

static int tw_type(const Winmd *w, const uint8_t **pp, const uint8_t *end, Buf *b,
                   int mode, const char *nm, int depth);

static int tw_named(const Winmd *w, uint8_t et, uint32_t coded, Buf *b, int mode,
                    const char *nm, int depth) {
  uint32_t tag = coded & 3u, idx = coded >> 2, td = 0;
  const char *name = "?";
  if (tag == 0u && idx >= 1u && idx <= rows(w, T_TypeDef)) {
    td = idx;
  } else if (tag == 1u && idx >= 1u && idx <= rows(w, T_TypeRef)) {
    name = typeref_name_at(w, idx);
    td = typeref_td_cached_arch(w, idx, g_memo_typedef_arch, g_memo_key[4]);
  }
  if (td) name = typedef_name_at(w, td);
  if (!nm || !nm[0]) nm = name;
  if (td && depth < 8) {
    const char *ext = typedef_extends_name_raw(w, td);
    const uint8_t *vs; uint32_t vlen;
    if (strcmp(ext, "Enum") == 0) {
      tw_leaf(b, mode, enum_underlying_kind(w, td), nm);
      return 0;
    }
    if (strcmp(ext, "MulticastDelegate") == 0) {
      tw_leaf(b, mode, "fnptr", nm);
      return 0;
    }
    if (et == 0x11u && strcmp(ext, "ValueType") == 0 &&
        native_typedef_value_sig(w, td, &vs, &vlen)) {
      const uint8_t *q = vs;
      return tw_type(w, &q, vs + vlen, b, mode, nm, depth + 1);
    }
  }
  tw_leaf(b, mode, et == 0x11u ? "valuetype" : "class", nm);
  return 0;
}

static int tw_type(const Winmd *w, const uint8_t **pp, const uint8_t *end, Buf *b,
                   int mode, const char *nm, int depth) {
  uint8_t et;
  const char *sn;
  /* custom modifiers (CMOD_REQD / CMOD_OPT) carry no ABI meaning here */
  while (*pp < end && (**pp == 0x1fu || **pp == 0x20u)) {
    uint32_t dummy;
    (*pp)++;
    if (dec_u(pp, end, &dummy)) return -1;
  }
  if (*pp >= end) return -1;
  et = *(*pp)++;
  if (et == 0x03u) sn = "u2"; /* CHAR = UTF-16 code unit */
  else sn = et_name(et);
  if (sn) { tw_leaf(b, mode, sn, nm); return 0; }
  if (et == 0x0fu || et == 0x10u || et == 0x1du) { /* PTR / BYREF / SZARRAY */
    if (mode) {
      wir_str(b, "ptr"); wir_str(b, nm ? nm : ""); wir_u8(b, 1);
      return tw_type(w, pp, end, b, mode, NULL, depth + 1);
    }
    bputs(b, "{\"kind\":\"ptr\"");
    if (nm && nm[0]) { bputs(b, ",\"name\":"); bputj(b, nm); }
    bputs(b, ",\"to\":");
    if (tw_type(w, pp, end, b, mode, NULL, depth + 1)) return -1;
    bputc(b, '}');
    return 0;
  }
  if (et == 0x11u || et == 0x12u) {
    uint32_t coded;
    if (dec_u(pp, end, &coded)) return -1;
    return tw_named(w, et, coded, b, mode, nm, depth);
  }
  tw_leaf(b, mode, "unk", nm);
  return 0;
}

/* Check whether a top-level signature slot resolves to a TypeDef marked [RAIIFree("CloseHandle")]. */
static int tw_top_raii_close(const Winmd *w, const uint8_t *p, const uint8_t *end) {
  uint8_t et;
  uint32_t coded, tag, idx, td = 0;
  build_param_reserved(w);
  if (!g_typedef_raii_close) return 0;
  while (p < end && (*p == 0x1fu || *p == 0x20u)) {
    uint32_t dummy;
    p++;
    if (dec_u(&p, end, &dummy)) return 0;
  }
  if (p >= end) return 0;
  et = *p++;
  if (et != 0x11u) return 0;
  if (dec_u(&p, end, &coded)) return 0;
  tag = coded & 3u;
  idx = coded >> 2;
  if (tag == 0u && idx >= 1u && idx <= rows(w, T_TypeDef)) td = idx;
  else if (tag == 1u && idx >= 1u && idx <= rows(w, T_TypeRef)) td = typeref_td_cached(w, idx);
  if (td >= 1u && td <= rows(w, T_TypeDef)) {
    return g_typedef_raii_close[td] ? 1 : 0;
  }
  return 0;
}

/* Method signature -> JSON {"cc":0,"ret":T,"ret_flags":F,"params":[{"name","flags","ty"}...]}
 * or WIR (ret T, u32 ret_flags, u32 n, (str name, u32 flags, T)...); COM mode omits ret_flags. */
static int sig_write(const Winmd *w, uint32_t blob_idx, Buf *out, int mode,
                     int is_com, uint32_t param_start, uint32_t param_end) {
  uint32_t blen = 0, nparams, i, ret_flags = 0;
  const uint8_t *p = blob_at(w, blob_idx, &blen), *end;
  Buf b = {0};
  if (!p || blen < 2) return -1;
  end = p + blen; p++;
  if (dec_u(&p, end, &nparams)) return -1;
  if (!is_com) {
    ret_flags = param_flags_seq(w, param_start, param_end, 0);
    if (tw_top_raii_close(w, p, end) && !(ret_flags & PARAM_FLAG_DO_NOT_RELEASE)) {
      ret_flags |= PARAM_FLAG_RAII_CLOSE_HANDLE;
    }
  }
  if (mode) {
    if (tw_type(w, &p, end, &b, mode, NULL, 0)) goto fail;
    if (!is_com) wir_u32(&b, ret_flags);
    wir_u32(&b, nparams);
  } else {
    bputs(&b, "{\"cc\":0,\"ret\":");
    if (tw_type(w, &p, end, &b, mode, NULL, 0)) goto fail;
    if (!is_com) {
      char rbuf[24];
      snprintf(rbuf, sizeof(rbuf), "%u", (unsigned)ret_flags);
      bputs(&b, ",\"ret_flags\":"); bputs(&b, rbuf);
    }
    bputs(&b, ",\"params\":[");
  }
  for (i = 0; i < nparams; i++) {
    const char *pname = param_name_seq(w, param_start, param_end, i + 1);
    uint32_t flags = param_flags_seq(w, param_start, param_end, i + 1);
    if (!is_com && tw_top_raii_close(w, p, end) && !(flags & PARAM_FLAG_DO_NOT_RELEASE)) {
      flags |= PARAM_FLAG_RAII_CLOSE_HANDLE;
    }
    if (mode) {
      wir_str(&b, pname ? pname : "");
      wir_u32(&b, flags);
      if (tw_type(w, &p, end, &b, mode, NULL, 0)) goto fail;
    } else {
      char fbuf[24];
      if (i) bputc(&b, ',');
      bputs(&b, "{\"name\":"); bputj(&b, pname ? pname : "");
      snprintf(fbuf, sizeof(fbuf), "%u", (unsigned)flags);
      bputs(&b, ",\"flags\":"); bputs(&b, fbuf);
      bputs(&b, ",\"ty\":");
      if (tw_type(w, &p, end, &b, mode, NULL, 0)) goto fail;
      bputc(&b, '}');
    }
  }
  if (!mode) bputs(&b, "]}");
  buf_append(out, &b);
  free(b.data);
  return 0;
fail:
  free(b.data);
  return -1;
}

static int emit_sig(const Winmd *w, uint32_t blob_idx, Buf *b,
                    uint32_t param_start, uint32_t param_end) {
  return sig_write(w, blob_idx, b, 0, 0, param_start, param_end);
}
static int com_emit_sig(const Winmd *w, uint32_t blob_idx, Buf *b,
                        uint32_t param_start, uint32_t param_end) {
  return sig_write(w, blob_idx, b, 0, 1, param_start, param_end);
}
static int wir_sig(const Winmd *w, uint32_t blob_idx, Buf *b,
                   uint32_t param_start, uint32_t param_end) {
  return sig_write(w, blob_idx, b, 1, 0, param_start, param_end);
}
static int com_wir_sig(const Winmd *w, uint32_t blob_idx, Buf *b,
                       uint32_t param_start, uint32_t param_end) {
  return sig_write(w, blob_idx, b, 1, 1, param_start, param_end);
}

static char **split_csv(char *s, int *out_n) {
  char **arr = NULL;
  int cap = 0, n = 0;
  char *tok;
  *out_n = 0;
  if (!s || !s[0]) return NULL;
  {
    char *save = NULL;
#ifdef _WIN32
    tok = strtok_s(s, ",", &save);
#else
    tok = strtok_r(s, ",", &save);
#endif
    while (tok) {
      if (tok[0]) {
        if (n == cap) {
          int ncap = cap ? cap * 2 : 32;
          char **nb = (char **)realloc(arr, (size_t)ncap * sizeof(char *));
          if (!nb) {
            free(arr);
            *out_n = 0;
            return NULL;
          }
          arr = nb;
          cap = ncap;
        }
        arr[n++] = tok;
      }
#ifdef _WIN32
      tok = strtok_s(NULL, ",", &save);
#else
      tok = strtok_r(NULL, ",", &save);
#endif
    }
  }
  *out_n = n;
  return arr;
}

/* ---------- Persistent in-process WinMD index cache ---------- */

typedef struct {
  uint32_t blob_idx;
  uint32_t next;
} BfBlobNode;

typedef struct {
  char *path;
  char *raw;
  size_t raw_len;
  Winmd w;
  uint32_t method_rows;
  uint32_t field_rows;
  uint32_t ntdef;
  uint32_t *dll_of;          /* [method_rows + 1]: ModuleRef row for MethodDef */
  uint8_t *sle_of;           /* [method_rows + 1]: ImplMap SupportsLastError (0x40) */
  uint32_t *method_by_name;  /* [method_rows]: 0-based MethodDef indices sorted by (name, !has_dll, row) */
  uint32_t *method_doc_blob; /* [method_rows + 1]: DocumentationAttribute blob idx */
  uint32_t *typedef_doc_blob;/* [ntdef + 1]: DocumentationAttribute blob idx */
  uint32_t *method_os_blob;  /* [method_rows + 1]: SupportedOSPlatformAttribute blob idx */
  uint32_t *typedef_os_blob; /* [ntdef + 1]: SupportedOSPlatformAttribute blob idx */
  uint32_t *method_arch;     /* [method_rows + 1]: SupportedArchitectureAttribute mask (0=all) */
  uint32_t *typedef_arch;    /* [ntdef + 1]: SupportedArchitectureAttribute mask (0=all) */
  uint32_t *field_guid_blob; /* [field_rows + 1]: GuidAttribute blob idx */
  uint32_t *field_const_blob;/* [field_rows + 1]: ConstantAttribute blob idx */
  uint32_t *field_bf_head;   /* [field_rows + 1]: 1-based head index into bf_nodes */
  BfBlobNode *bf_nodes;
  uint32_t bf_len;
  uint32_t bf_cap;
  uint32_t *guid_fields;     /* 1-based Field indices with GuidAttribute */
  uint32_t n_guid_fields;
  uint32_t *guid_typedefs;   /* 1-based non-interface TypeDef indices with GuidAttribute */
  uint32_t n_guid_typedefs;
  uint32_t *typedef_guid_blob;/* [ntdef + 1]: GuidAttribute blob idx */
  uint32_t *const_fields;    /* 1-based Field indices with ConstantAttribute */
  uint32_t n_const_fields;
  StructSizeCtx cx;
  int has_cx;
  int ready;
} WinmdCache;

static WinmdCache g_winmd_cache;
static const Winmd *g_sort_winmd = NULL;
static const uint32_t *g_sort_dll_of = NULL;
static uint32_t g_sort_S = 2;

static int cmp_method_def_row(const void *pa, const void *pb) {
  uint32_t a = *(const uint32_t *)pa;
  uint32_t b = *(const uint32_t *)pb;
  const uint8_t *ra = g_sort_winmd->tdata[T_MethodDef] + (size_t)a * g_sort_winmd->rsz[T_MethodDef] + 8;
  const uint8_t *rb = g_sort_winmd->tdata[T_MethodDef] + (size_t)b * g_sort_winmd->rsz[T_MethodDef] + 8;
  const char *na = str_at(g_sort_winmd, ridx(ra, g_sort_S));
  const char *nb = str_at(g_sort_winmd, ridx(rb, g_sort_S));
  int c = strcmp(na, nb);
  if (c != 0) return c;
  int da = moduleref_dll(g_sort_winmd, g_sort_dll_of[a + 1], g_sort_S)[0] != 0;
  int db = moduleref_dll(g_sort_winmd, g_sort_dll_of[b + 1], g_sort_S)[0] != 0;
  if (da != db) return db - da; /* has_dll first */
  return a < b ? -1 : (a > b ? 1 : 0);
}

static int32_t winmd_cache_find_method(const WinmdCache *wc, const char *name,
                                       uint32_t arch_mask) {
  uint32_t lo = 0, hi = wc->method_rows, S = ssz(&wc->w), k;
  while (lo < hi) {
    uint32_t mid = lo + (hi - lo) / 2u;
    uint32_t row_idx = wc->method_by_name[mid];
    const uint8_t *row = wc->w.tdata[T_MethodDef] + (size_t)row_idx * wc->w.rsz[T_MethodDef] + 8;
    const char *mname = str_at(&wc->w, ridx(row, S));
    int c = strcmp(mname, name);
    if (c < 0) lo = mid + 1u;
    else hi = mid;
  }
  for (k = lo; k < wc->method_rows; k++) {
    uint32_t row_idx = wc->method_by_name[k];
    const uint8_t *row = wc->w.tdata[T_MethodDef] + (size_t)row_idx * wc->w.rsz[T_MethodDef] + 8;
    if (strcmp(str_at(&wc->w, ridx(row, S)), name) != 0) break;
    if (arch_matches(wc->method_arch[row_idx + 1], arch_mask)) {
      return (int32_t)row_idx;
    }
  }
  return -1;
}

static int decode_doc_url(const Winmd *w, uint32_t blob_idx, const char **out_ptr, uint32_t *out_len) {
  uint32_t blen = 0, slen = 0;
  const uint8_t *blob, *p, *end;
  if (blob_idx == 0) return 0;
  blob = blob_at(w, blob_idx, &blen);
  if (!blob || blen < 4u || blob[0] != 0x01u || blob[1] != 0x00u) return 0;
  p = blob + 2;
  end = blob + blen;
  if (dec_u(&p, end, &slen) != 0 || slen == 0 || p + slen > end) return 0;
  *out_ptr = (const char *)p;
  *out_len = slen;
  return 1;
}

static void wir_str_n(Buf *b, const char *s, size_t n) {
  size_t i;
  wir_u32(b, (uint32_t)n);
  for (i = 0; i < n; i++) wir_u8(b, (uint8_t)s[i]);
}

static void bputj_n(Buf *b, const char *s, size_t n) {
  size_t i;
  bputc(b, '"');
  for (i = 0; i < n; i++) {
    unsigned char c = (unsigned char)s[i];
    if (c == '"' || c == '\\') { bputc(b, '\\'); bputc(b, (char)c); }
    else if (c >= 0x20) bputc(b, (char)c);
  }
  bputc(b, '"');
}

static void winmd_cache_clear(void) {
  if (!g_winmd_cache.ready) return;
  if (g_winmd_cache.has_cx) struct_size_ctx_free(&g_winmd_cache.cx);
  free(g_winmd_cache.typedef_doc_blob);
  free(g_winmd_cache.method_os_blob);
  free(g_winmd_cache.typedef_os_blob);
  free(g_winmd_cache.method_arch);
  free(g_winmd_cache.typedef_arch);
  free(g_winmd_cache.method_doc_blob);
  free(g_winmd_cache.field_guid_blob);
  free(g_winmd_cache.field_const_blob);
  free(g_winmd_cache.field_bf_head);
  free(g_winmd_cache.bf_nodes);
  free(g_winmd_cache.guid_fields);
  free(g_winmd_cache.guid_typedefs);
  free(g_winmd_cache.typedef_guid_blob);
  free(g_winmd_cache.const_fields);
  free(g_winmd_cache.method_by_name);
  free(g_winmd_cache.dll_of);
  free(g_winmd_cache.sle_of);
  free(g_winmd_cache.raw);
  free(g_winmd_cache.path);
  g_memo_typedef_arch = NULL;
  memset(&g_winmd_cache, 0, sizeof g_winmd_cache);
}

static WinmdCache *winmd_cache_get(const char *path) {
  size_t n = 0;
  char *raw;
  Bytes file;
  uint32_t i, S, B, method_rows, ntdef;
  if (g_winmd_cache.ready && g_winmd_cache.path && strcmp(g_winmd_cache.path, path) == 0) {
    return &g_winmd_cache;
  }
  winmd_cache_clear();
  raw = read_file(path, &n);
  if (!raw) return NULL;
  file.data = (const uint8_t *)raw;
  file.len = n;
  if (winmd_open(file, &g_winmd_cache.w) != 0) {
    free(raw);
    return NULL;
  }
  g_winmd_cache.path = strdup(path);
  g_winmd_cache.raw = raw;
  g_winmd_cache.raw_len = n;
  S = ssz(&g_winmd_cache.w);
  B = bsz(&g_winmd_cache.w);
  method_rows = rows(&g_winmd_cache.w, T_MethodDef);
  ntdef = rows(&g_winmd_cache.w, T_TypeDef);
  g_winmd_cache.method_rows = method_rows;
  g_winmd_cache.field_rows = rows(&g_winmd_cache.w, T_Field);
  g_winmd_cache.ntdef = ntdef;
  g_winmd_cache.dll_of = (uint32_t *)calloc(method_rows + 1u, sizeof(uint32_t));
  g_winmd_cache.sle_of = (uint8_t *)calloc(method_rows + 1u, 1u);
  g_winmd_cache.method_by_name = (uint32_t *)malloc((method_rows ? method_rows : 1u) * sizeof(uint32_t));
  g_winmd_cache.method_doc_blob = (uint32_t *)calloc(method_rows + 1u, sizeof(uint32_t));
  g_winmd_cache.typedef_doc_blob = (uint32_t *)calloc(ntdef + 1u, sizeof(uint32_t));
  g_winmd_cache.method_os_blob = (uint32_t *)calloc(method_rows + 1u, sizeof(uint32_t));
  g_winmd_cache.typedef_os_blob = (uint32_t *)calloc(ntdef + 1u, sizeof(uint32_t));
  g_winmd_cache.method_arch = (uint32_t *)calloc(method_rows + 1u, sizeof(uint32_t));
  g_winmd_cache.typedef_arch = (uint32_t *)calloc(ntdef + 1u, sizeof(uint32_t));
  g_winmd_cache.field_guid_blob = (uint32_t *)calloc(g_winmd_cache.field_rows + 1u, sizeof(uint32_t));
  g_winmd_cache.field_const_blob = (uint32_t *)calloc(g_winmd_cache.field_rows + 1u, sizeof(uint32_t));
  g_winmd_cache.field_bf_head = (uint32_t *)calloc(g_winmd_cache.field_rows + 1u, sizeof(uint32_t));
  g_winmd_cache.typedef_guid_blob = (uint32_t *)calloc(ntdef + 1u, sizeof(uint32_t));
  if (!g_winmd_cache.path || !g_winmd_cache.dll_of || !g_winmd_cache.sle_of ||
      !g_winmd_cache.method_by_name ||
      !g_winmd_cache.method_doc_blob || !g_winmd_cache.typedef_doc_blob ||
      !g_winmd_cache.method_os_blob || !g_winmd_cache.typedef_os_blob ||
      !g_winmd_cache.method_arch || !g_winmd_cache.typedef_arch ||
      !g_winmd_cache.field_guid_blob || !g_winmd_cache.field_const_blob ||
      !g_winmd_cache.field_bf_head || !g_winmd_cache.typedef_guid_blob) {
    g_winmd_cache.ready = 1;
    winmd_cache_clear();
    return NULL;
  }
  /* 1. Build ImplMap dll_of once. */
  {
    uint32_t mf_sz = coded_sz(max2(rows(&g_winmd_cache.w, T_Field), method_rows), 1);
    uint32_t mref_sz = rows(&g_winmd_cache.w, T_ModuleRef) < (1u << 16) ? 2u : 4u;
    for (i = 0; i < rows(&g_winmd_cache.w, T_ImplMap); i++) {
      const uint8_t *row = g_winmd_cache.w.tdata[T_ImplMap] + (size_t)i * g_winmd_cache.w.rsz[T_ImplMap];
      uint32_t mf, scope, tag, idx, mapping_flags;
      mapping_flags = ru16(row);
      row += 2;
      mf = ridx(row, mf_sz); row += mf_sz;
      row += S;
      scope = ridx(row, mref_sz);
      tag = mf & 1u; idx = mf >> 1;
      if (tag == 1u && idx >= 1u && idx <= method_rows) {
        g_winmd_cache.dll_of[idx] = scope;
        /* PInvokeAttributes.SupportsLastError: [DllImport(SetLastError = true)] */
        g_winmd_cache.sle_of[idx] = (mapping_flags & 0x40u) ? 1u : 0u;
      }
    }
  }
  /* 2. Build sorted MethodDef name index once for O(log N) allowlist lookup. */
  for (i = 0; i < method_rows; i++) g_winmd_cache.method_by_name[i] = i;
  g_sort_winmd = &g_winmd_cache.w;
  g_sort_dll_of = g_winmd_cache.dll_of;
  g_sort_S = S;
  qsort(g_winmd_cache.method_by_name, method_rows, sizeof(uint32_t), cmp_method_def_row);
  /* 3. Single-pass DocumentationAttribute / SupportedOSPlatformAttribute scan
   *    for MethodDef (ptag=0) and TypeDef (ptag=3). */
  {
    const Winmd *w = &g_winmd_cache.w;
    uint32_t nca = rows(w, T_CustomAttribute);
    uint32_t hca_max = max3(method_rows, rows(w, T_Field), rows(w, T_TypeRef));
    uint32_t has_ca, ca_type, mrp_sz;
    uint32_t doc_attr_ms = 0, doc_attr_me = 0, os_attr_ms = 0, os_attr_me = 0;
    uint32_t guid_attr_ms = 0, guid_attr_me = 0, const_attr_ms = 0, const_attr_me = 0;
    uint32_t bf_attr_ms = 0, bf_attr_me = 0, arch_attr_ms = 0, arch_attr_me = 0;
    uint32_t gf_cap = 0, gt_cap = 0, cf_cap = 0;
    hca_max = max3(hca_max, ntdef, rows(w, T_Param));
    hca_max = max3(hca_max, rows(w, T_Module), rows(w, T_ModuleRef));
    hca_max = max3(hca_max, rows(w, T_Assembly), rows(w, T_AssemblyRef));
    hca_max = max3(hca_max, rows(w, T_InterfaceImpl), rows(w, T_MemberRef));
    hca_max = max2(hca_max, rows(w, T_Constant));
    has_ca = coded_sz(hca_max, 5);
    ca_type = coded_sz(max2(method_rows, rows(w, T_MemberRef)), 3);
    mrp_sz = coded_sz(
        max3(max2(ntdef, rows(w, T_TypeRef)),
             max2(rows(w, T_ModuleRef), method_rows), 0),
        3);
    for (i = 1; i <= ntdef; i++) {
      const char *tn = typedef_name_at(w, i);
      if (doc_attr_ms == 0u && strcmp(tn, "DocumentationAttribute") == 0)
        typedef_method_range(w, i, &doc_attr_ms, &doc_attr_me);
      else if (os_attr_ms == 0u && strcmp(tn, "SupportedOSPlatformAttribute") == 0)
        typedef_method_range(w, i, &os_attr_ms, &os_attr_me);
      else if (guid_attr_ms == 0u && strcmp(tn, "GuidAttribute") == 0)
        typedef_method_range(w, i, &guid_attr_ms, &guid_attr_me);
      else if (const_attr_ms == 0u && strcmp(tn, "ConstantAttribute") == 0)
        typedef_method_range(w, i, &const_attr_ms, &const_attr_me);
      else if (bf_attr_ms == 0u && strcmp(tn, "NativeBitfieldAttribute") == 0)
        typedef_method_range(w, i, &bf_attr_ms, &bf_attr_me);
      else if (arch_attr_ms == 0u && strcmp(tn, "SupportedArchitectureAttribute") == 0)
        typedef_method_range(w, i, &arch_attr_ms, &arch_attr_me);
    }
    for (i = 0; i < nca; i++) {
      const uint8_t *row = w->tdata[T_CustomAttribute] + (size_t)i * w->rsz[T_CustomAttribute];
      uint32_t parent = ridx(row, has_ca);
      uint32_t ptag = parent & 0x1fu;
      uint32_t pidx = parent >> 5;
      uint32_t catype, ctag, cidx, val_idx;
      int kind = 0; /* 1=Doc, 2=OS, 3=Guid, 4=Constant, 5=NativeBitfield, 6=SupportedArchitecture */
      if (ptag != 0u && ptag != 1u && ptag != 3u) continue;
      if (ptag == 0u && (pidx < 1u || pidx > method_rows)) continue;
      if (ptag == 1u && (pidx < 1u || pidx > g_winmd_cache.field_rows)) continue;
      if (ptag == 3u && (pidx < 1u || pidx > ntdef)) continue;
      catype = ridx(row + has_ca, ca_type);
      ctag = catype & 7u;
      cidx = catype >> 3;
      if (ctag == 3u && cidx >= 1u && cidx <= rows(w, T_MemberRef)) {
        const uint8_t *mr = w->tdata[T_MemberRef] + (size_t)(cidx - 1u) * w->rsz[T_MemberRef];
        uint32_t mcls = ridx(mr, mrp_sz);
        uint32_t mtag = mcls & 7u;
        uint32_t midx = mcls >> 3;
        const char *an = NULL;
        if (mtag == 0u && midx >= 1u && midx <= ntdef) an = typedef_name_at(w, midx);
        else if (mtag == 1u && midx >= 1u && midx <= rows(w, T_TypeRef)) an = typeref_name_at(w, midx);
        if (an) {
          if (strcmp(an, "DocumentationAttribute") == 0) kind = 1;
          else if (strcmp(an, "SupportedOSPlatformAttribute") == 0) kind = 2;
          else if (strcmp(an, "GuidAttribute") == 0) kind = 3;
          else if (strcmp(an, "ConstantAttribute") == 0) kind = 4;
          else if (strcmp(an, "NativeBitfieldAttribute") == 0) kind = 5;
          else if (strcmp(an, "SupportedArchitectureAttribute") == 0) kind = 6;
        }
      } else if (ctag == 2u) {
        if (doc_attr_ms != 0u && cidx >= doc_attr_ms && cidx < doc_attr_me) kind = 1;
        else if (os_attr_ms != 0u && cidx >= os_attr_ms && cidx < os_attr_me) kind = 2;
        else if (guid_attr_ms != 0u && cidx >= guid_attr_ms && cidx < guid_attr_me) kind = 3;
        else if (const_attr_ms != 0u && cidx >= const_attr_ms && cidx < const_attr_me) kind = 4;
        else if (bf_attr_ms != 0u && cidx >= bf_attr_ms && cidx < bf_attr_me) kind = 5;
        else if (arch_attr_ms != 0u && cidx >= arch_attr_ms && cidx < arch_attr_me) kind = 6;
      }
      if (kind == 0) continue;
      val_idx = ridx(row + has_ca + ca_type, B);
      if (kind == 6 && (ptag == 0u || ptag == 3u)) {
        uint32_t blen = 0;
        const uint8_t *blob = blob_at(w, val_idx, &blen);
        if (blob && blen >= 6u && blob[0] == 0x01u && blob[1] == 0x00u) {
          uint32_t mask = ru32(blob + 2);
          if (ptag == 0u) g_winmd_cache.method_arch[pidx] |= mask;
          else g_winmd_cache.typedef_arch[pidx] |= mask;
        }
      } else if (ptag == 1u) {
        if (kind == 3 && g_winmd_cache.field_guid_blob[pidx] == 0u) {
          g_winmd_cache.field_guid_blob[pidx] = val_idx;
          if (g_winmd_cache.n_guid_fields == gf_cap) {
            uint32_t nc = gf_cap ? gf_cap * 2u : 256u;
            uint32_t *nb = (uint32_t *)realloc(g_winmd_cache.guid_fields, (size_t)nc * sizeof(uint32_t));
            if (nb) { g_winmd_cache.guid_fields = nb; gf_cap = nc; }
          }
          if (g_winmd_cache.n_guid_fields < gf_cap)
            g_winmd_cache.guid_fields[g_winmd_cache.n_guid_fields++] = pidx;
        } else if (kind == 4 && g_winmd_cache.field_const_blob[pidx] == 0u) {
          g_winmd_cache.field_const_blob[pidx] = val_idx;
          if (g_winmd_cache.n_const_fields == cf_cap) {
            uint32_t nc = cf_cap ? cf_cap * 2u : 256u;
            uint32_t *nb = (uint32_t *)realloc(g_winmd_cache.const_fields, (size_t)nc * sizeof(uint32_t));
            if (nb) { g_winmd_cache.const_fields = nb; cf_cap = nc; }
          }
          if (g_winmd_cache.n_const_fields < cf_cap)
            g_winmd_cache.const_fields[g_winmd_cache.n_const_fields++] = pidx;
        } else if (kind == 5) {
          if (g_winmd_cache.bf_len == g_winmd_cache.bf_cap) {
            uint32_t nc = g_winmd_cache.bf_cap ? g_winmd_cache.bf_cap * 2u : 256u;
            BfBlobNode *nb = (BfBlobNode *)realloc(g_winmd_cache.bf_nodes, (size_t)nc * sizeof(BfBlobNode));
            if (nb) { g_winmd_cache.bf_nodes = nb; g_winmd_cache.bf_cap = nc; }
          }
          if (g_winmd_cache.bf_len < g_winmd_cache.bf_cap) {
            uint32_t ni = g_winmd_cache.bf_len++;
            g_winmd_cache.bf_nodes[ni].blob_idx = val_idx;
            g_winmd_cache.bf_nodes[ni].next = g_winmd_cache.field_bf_head[pidx];
            g_winmd_cache.field_bf_head[pidx] = ni + 1u; /* 1-based */
          }
        }
      } else if (kind == 3 && ptag == 3u) {
        if (g_winmd_cache.typedef_guid_blob[pidx] == 0u) {
          g_winmd_cache.typedef_guid_blob[pidx] = val_idx;
          if (g_winmd_cache.n_guid_typedefs == gt_cap) {
            uint32_t nc = gt_cap ? gt_cap * 2u : 256u;
            uint32_t *nb = (uint32_t *)realloc(g_winmd_cache.guid_typedefs, (size_t)nc * sizeof(uint32_t));
            if (nb) { g_winmd_cache.guid_typedefs = nb; gt_cap = nc; }
          }
          if (g_winmd_cache.n_guid_typedefs < gt_cap)
            g_winmd_cache.guid_typedefs[g_winmd_cache.n_guid_typedefs++] = pidx;
        }
      } else if (kind == 1 || kind == 2) {
        uint32_t *mslot = kind == 1 ? g_winmd_cache.method_doc_blob : g_winmd_cache.method_os_blob;
        uint32_t *tslot = kind == 1 ? g_winmd_cache.typedef_doc_blob : g_winmd_cache.typedef_os_blob;
        if (ptag == 0u && mslot[pidx] == 0u) mslot[pidx] = val_idx;
        else if (ptag == 3u && tslot[pidx] == 0u) tslot[pidx] = val_idx;
      }
    }
  }
  /* 4. Initialize persistent StructSizeCtx once. */
  if (struct_size_ctx_init(&g_winmd_cache.cx, &g_winmd_cache.w) == 0) {
    g_winmd_cache.cx.typedef_arch = g_winmd_cache.typedef_arch;
    g_winmd_cache.cx.arch_mask = WINMD_ARCH_X64;
    g_winmd_cache.has_cx = 1;
  }
  g_winmd_cache.ready = 1;
  return &g_winmd_cache;
}

static void winmd_cache_set_arch(WinmdCache *wc, uint32_t arch_mask) {
  if (!wc) return;
  g_memo_typedef_arch = wc->typedef_arch;
  memo_sync(&wc->w, arch_mask);
  if (wc->has_cx && wc->cx.arch_mask != arch_mask) {
    memset(wc->cx.memo, 0, (size_t)(wc->ntdef + 1u) * sizeof(int32_t));
    memset(wc->cx.align_memo, 0, (size_t)(wc->ntdef + 1u) * sizeof(uint32_t));
    wc->cx.arch_mask = arch_mask;
  }
}

static int cmp_guid_const(const void *a, const void *b) {
  return strcmp(((const GuidConstEnt *)a)->name, ((const GuidConstEnt *)b)->name);
}

static int cmp_pkey(const void *a, const void *b) {
  return strcmp(((const PropertyKeyEnt *)a)->name, ((const PropertyKeyEnt *)b)->name);
}

static void free_guid_consts(GuidConstEnt *ents, uint32_t n) {
  uint32_t i;
  if (!ents) return;
  for (i = 0; i < n; i++) free((void *)ents[i].name);
  free(ents);
}

static GuidConstEnt *extract_guid_consts(WinmdCache *wc, char **gfilt, int ng,
                                         uint32_t *out_n) {
  const Winmd *w = &wc->w;
  uint32_t S = ssz(w), i, len = 0, cap = 0;
  GuidConstEnt *out = NULL;
  *out_n = 0;
  if (ng <= 0 || (wc->n_guid_fields == 0 && wc->n_guid_typedefs == 0)) return NULL;
  for (i = 0; i < wc->n_guid_fields; i++) {
    uint32_t fi = wc->guid_fields[i];
    const uint8_t *fr = w->tdata[T_Field] + (size_t)(fi - 1u) * w->rsz[T_Field];
    const char *fname;
    uint32_t blen = 0, j;
    const uint8_t *blob;
    int dup = 0;
    if (!(ru16(fr) & 0x10u)) continue; /* static only */
    fname = str_at(w, ridx(fr + 2, S));
    if (!fname || !fname[0] || wanted_idx(fname, gfilt, ng) < 0) continue;
    blob = blob_at(w, wc->field_guid_blob[fi], &blen);
    if (!blob || blen < 18u || blob[0] != 0x01u || blob[1] != 0x00u) continue;
    for (j = 0; j < len; j++) {
      if (strcmp(out[j].name, fname) == 0) { dup = 1; break; }
    }
    if (dup) continue;
    if (len == cap) {
      uint32_t ncap = cap ? cap * 2u : 32u;
      GuidConstEnt *nb = (GuidConstEnt *)realloc(out, (size_t)ncap * sizeof(GuidConstEnt));
      if (!nb) { free_guid_consts(out, len); return NULL; }
      out = nb; cap = ncap;
    }
    out[len].name = strdup(fname);
    out[len].data1 = ru32(blob + 2);
    out[len].data2 = (uint16_t)ru16(blob + 6);
    out[len].data3 = (uint16_t)ru16(blob + 8);
    memcpy(out[len].data4, blob + 10, 8);
    len++;
  }
  for (i = 0; i < wc->n_guid_typedefs; i++) {
    uint32_t ti = wc->guid_typedefs[i];
    const uint8_t *td = w->tdata[T_TypeDef] + (size_t)(ti - 1u) * w->rsz[T_TypeDef];
    uint32_t tdflags = ru32(td);
    const char *tname;
    char clsid_buf[256];
    const char *emit_name = NULL;
    uint32_t blen = 0, j;
    const uint8_t *blob;
    int dup = 0;
    if (tdflags & 0x20u) continue; /* skip Interface TypeDefs; handle coclasses/classes */
    if (wc->typedef_arch && !arch_matches(wc->typedef_arch[ti], wc->cx.arch_mask)) continue;
    tname = typedef_name_at(w, ti);
    if (!tname || !tname[0]) continue;
    if (wanted_idx(tname, gfilt, ng) >= 0) {
      emit_name = tname;
    } else if (strlen(tname) + 6 < sizeof(clsid_buf)) {
      snprintf(clsid_buf, sizeof(clsid_buf), "CLSID_%s", tname);
      if (wanted_idx(clsid_buf, gfilt, ng) >= 0) emit_name = clsid_buf;
    }
    if (!emit_name) continue;
    blob = blob_at(w, wc->typedef_guid_blob[ti], &blen);
    if (!blob || blen < 18u || blob[0] != 0x01u || blob[1] != 0x00u) continue;
    for (j = 0; j < len; j++) {
      if (strcmp(out[j].name, emit_name) == 0) { dup = 1; break; }
    }
    if (dup) continue;
    if (len == cap) {
      uint32_t ncap = cap ? cap * 2u : 32u;
      GuidConstEnt *nb = (GuidConstEnt *)realloc(out, (size_t)ncap * sizeof(GuidConstEnt));
      if (!nb) { free_guid_consts(out, len); return NULL; }
      out = nb; cap = ncap;
    }
    out[len].name = strdup(emit_name);
    out[len].data1 = ru32(blob + 2);
    out[len].data2 = (uint16_t)ru16(blob + 6);
    out[len].data3 = (uint16_t)ru16(blob + 8);
    memcpy(out[len].data4, blob + 10, 8);
    len++;
  }
  if (len == 0) { free(out); return NULL; }
  qsort(out, len, sizeof(GuidConstEnt), cmp_guid_const);
  *out_n = len;
  return out;
}

static int parse_pkey_constant_str(const char *s, uint32_t slen,
                                   uint32_t *d1, uint16_t *d2, uint16_t *d3,
                                   uint8_t d4[8], uint32_t *pid) {
  char buf[128];
  const char *p;
  unsigned long vals[12];
  int k;
  if (!s || slen == 0 || slen >= sizeof(buf)) return -1;
  memcpy(buf, s, slen);
  buf[slen] = 0;
  p = buf;
  while (*p && *p != '{') p++;
  if (*p != '{') return -1;
  p++;
  for (k = 0; k < 12; k++) {
    char *endp = NULL;
    while (*p == ' ' || *p == '\t' || *p == ',' || *p == '}') p++;
    if (!(*p >= '0' && *p <= '9')) return -1;
    vals[k] = strtoul(p, &endp, 10);
    if (endp == p) return -1;
    p = endp;
  }
  *d1 = (uint32_t)vals[0];
  *d2 = (uint16_t)vals[1];
  *d3 = (uint16_t)vals[2];
  for (k = 0; k < 8; k++) d4[k] = (uint8_t)vals[3 + k];
  *pid = (uint32_t)vals[11];
  return 0;
}

static PropertyKeyEnt *extract_property_keys(WinmdCache *wc, char **pkfilt, int npk,
                                             uint32_t *out_n) {
  const Winmd *w = &wc->w;
  uint32_t S = ssz(w), i, len = 0, cap = 0;
  PropertyKeyEnt *out = NULL;
  *out_n = 0;
  if (npk <= 0 || wc->n_const_fields == 0) return NULL;
  for (i = 0; i < wc->n_const_fields; i++) {
    uint32_t fi = wc->const_fields[i];
    const uint8_t *fr = w->tdata[T_Field] + (size_t)(fi - 1u) * w->rsz[T_Field];
    const char *fname, *cstr = NULL;
    uint32_t clen = 0, j, d1 = 0, pid = 0;
    uint16_t d2 = 0, d3 = 0;
    uint8_t d4[8];
    int dup = 0;
    if (!(ru16(fr) & 0x10u)) continue;
    fname = str_at(w, ridx(fr + 2, S));
    if (!fname || !fname[0] || wanted_idx(fname, pkfilt, npk) < 0) continue;
    if (!decode_doc_url(w, wc->field_const_blob[fi], &cstr, &clen)) continue;
    if (parse_pkey_constant_str(cstr, clen, &d1, &d2, &d3, d4, &pid) != 0) continue;
    for (j = 0; j < len; j++) {
      if (strcmp(out[j].name, fname) == 0) { dup = 1; break; }
    }
    if (dup) continue;
    if (len == cap) {
      uint32_t ncap = cap ? cap * 2u : 32u;
      PropertyKeyEnt *nb = (PropertyKeyEnt *)realloc(out, (size_t)ncap * sizeof(PropertyKeyEnt));
      if (!nb) { free(out); return NULL; }
      out = nb; cap = ncap;
    }
    out[len].name = fname;
    out[len].data1 = d1;
    out[len].data2 = d2;
    out[len].data3 = d3;
    memcpy(out[len].data4, d4, 8);
    out[len].pid = pid;
    len++;
  }
  if (len == 0) { free(out); return NULL; }
  qsort(out, len, sizeof(PropertyKeyEnt), cmp_pkey);
  *out_n = len;
  return out;
}

static int parse_array_field_info(StructSizeCtx *cx, const uint8_t *sig, uint32_t sig_len,
                                  uint32_t parent_td, const uint8_t **elem_sig_out,
                                  uint32_t *elem_sig_len_out, uint32_t *elem_sz_out,
                                  uint32_t *total_len_out) {
  const uint8_t *p = sig, *end = sig + sig_len;
  uint32_t esz = 0, eal = 1, rank = 0, nsizes = 0, total = 1, k;
  const uint8_t *esig;
  if (p >= end || *p++ != 0x06u) return -1;
  while (p < end && (*p == 0x1fu || *p == 0x20u)) {
    uint32_t dummy;
    p++;
    if (dec_u(&p, end, &dummy)) return -1;
  }
  if (p >= end || *p++ != 0x14u) return -1;
  esig = p;
  if (sizeof_type_sig(cx, &p, end, parent_td, 0, &esz, &eal) != 0) return -1;
  *elem_sig_len_out = (uint32_t)(p - esig);
  if (dec_u(&p, end, &rank) || dec_u(&p, end, &nsizes) || rank == 0 || nsizes == 0) return -1;
  for (k = 0; k < nsizes; k++) {
    uint32_t dim = 0;
    if (dec_u(&p, end, &dim) || dim == 0 || total > STRUCT_SIZE_MAX / dim) return -1;
    total *= dim;
  }
  *elem_sig_out = esig;
  *elem_sz_out = esz;
  *total_len_out = total;
  return 0;
}

static void collect_struct_meta_rec(WinmdCache *wc, const char *root_name, uint32_t ti,
                                    uint32_t base_off, int depth,
                                    StructFieldEnt **sf_out, uint32_t *sf_len, uint32_t *sf_cap,
                                    BitfieldEnt **bf_out, uint32_t *bf_len, uint32_t *bf_cap) {
  StructSizeCtx *cx = &wc->cx;
  const Winmd *w = &wc->w;
  uint32_t S = ssz(w), B = bsz(w);
  const uint8_t *td = w->tdata[T_TypeDef] + (size_t)(ti - 1u) * w->rsz[T_TypeDef];
  uint32_t flags = ru32(td);
  const char *tname = typedef_name_at(w, ti);
  int is_union = ((flags & 0x18u) == 0x10u) || (strstr(tname, "Union") != NULL);
  uint32_t pack = cx->pack_of[ti] ? cx->pack_of[ti] : 8u;
  uint32_t fs, fe, fi, offset = 0;
  if (depth > 8) return;
  typedef_field_range(cx, ti, &fs, &fe);
  for (fi = fs; fi < fe; fi++) {
    const uint8_t *fr = w->tdata[T_Field] + (size_t)(fi - 1u) * w->rsz[T_Field];
    uint32_t fflags = ru16(fr);
    const char *fname;
    uint32_t sig_idx, sig_len = 0, fsz = 0, fal = 1, foff = 0, sub_td;
    const uint8_t *sig;
    const uint8_t *esig = NULL;
    uint32_t esig_len = 0, esz = 0, alen = 0;
    uint32_t node_idx;
    if (fflags & 0x10u) continue;
    fname = str_at(w, ridx(fr + 2, S));
    sig_idx = ridx(fr + 2 + S, B);
    sig = blob_at(w, sig_idx, &sig_len);
    if (!sig || sizeof_field_sig(cx, sig, sig_len, ti, 0, &fsz, &fal) != 0)
      break;
    if (fal > pack) fal = pack;
    if (cx->field_layout_off && cx->field_layout_off[fi] >= 0) {
      foff = (uint32_t)cx->field_layout_off[fi];
    } else if (is_union) {
      foff = 0;
    } else {
      offset = align_up_u32(offset, fal);
      foff = offset;
      offset += fsz;
    }
    if (parse_array_field_info(cx, sig, sig_len, ti, &esig, &esig_len, &esz, &alen) != 0) {
      esig = sig + 1;
      esig_len = sig_len > 1 ? sig_len - 1 : 0;
      esz = fsz;
      alen = 0;
    }
    /* Emit StructFieldEnt for top-level fields OR fixed inline arrays inside anon structs. */
    if ((depth == 0 || alen > 0) && field_name_ok(fname) && esig_len > 0) {
      if (*sf_len == *sf_cap) {
        uint32_t nc = *sf_cap ? (*sf_cap) * 2u : 64u;
        StructFieldEnt *nb = (StructFieldEnt *)realloc(*sf_out, (size_t)nc * sizeof(StructFieldEnt));
        if (!nb) return;
        *sf_out = nb; *sf_cap = nc;
      }
      (*sf_out)[*sf_len].struct_name = root_name;
      (*sf_out)[*sf_len].field_name = fname;
      (*sf_out)[*sf_len].offset = base_off + foff;
      (*sf_out)[*sf_len].size = fsz;
      (*sf_out)[*sf_len].sig = esig;
      (*sf_out)[*sf_len].sig_len = esig_len;
      (*sf_out)[*sf_len].parent_td = ti;
      (*sf_out)[*sf_len].array_len = alen;
      (*sf_out)[*sf_len].elem_size = esz;
      (*sf_len)++;
    }
    /* Extract [NativeBitfield(name, offset, length)] attributes on this field. */
    node_idx = (fi <= wc->field_rows && wc->field_bf_head) ? wc->field_bf_head[fi] : 0u;
    while (node_idx != 0u) {
      BfBlobNode *node = &wc->bf_nodes[node_idx - 1u];
      uint32_t blen = 0, nlen = 0;
      const uint8_t *blob = blob_at(w, node->blob_idx, &blen), *bp, *bend;
      if (blob && blen >= 20u && blob[0] == 0x01u && blob[1] == 0x00u) {
        bp = blob + 2; bend = blob + blen;
        if (dec_u(&bp, bend, &nlen) == 0 && nlen > 0 && nlen < 64 && bp + nlen + 16 <= bend) {
          char *bfname = (char *)malloc(nlen + 1u);
          if (bfname) {
            uint64_t bit_off = 0, bit_len = 0;
            memcpy(bfname, bp, nlen);
            bfname[nlen] = 0;
            bp += nlen;
            bit_off = (uint64_t)ru32(bp) | ((uint64_t)ru32(bp + 4) << 32);
            bit_len = (uint64_t)ru32(bp + 8) | ((uint64_t)ru32(bp + 12) << 32);
            if (*bf_len == *bf_cap) {
              uint32_t nc = *bf_cap ? (*bf_cap) * 2u : 32u;
              BitfieldEnt *nb = (BitfieldEnt *)realloc(*bf_out, (size_t)nc * sizeof(BitfieldEnt));
              if (nb) { *bf_out = nb; *bf_cap = nc; }
              else { free(bfname); bfname = NULL; }
            }
            if (bfname && *bf_len < *bf_cap) {
              (*bf_out)[*bf_len].struct_name = root_name;
              (*bf_out)[*bf_len].field_name = bfname;
              (*bf_out)[*bf_len].byte_offset = base_off + foff;
              (*bf_out)[*bf_len].bit_offset = (uint32_t)bit_off;
              (*bf_out)[*bf_len].bit_length = (uint32_t)bit_len;
              (*bf_len)++;
            }
          }
        }
      }
      node_idx = node->next;
    }
    sub_td = field_valuetype_td(cx, sig, sig_len, ti);
    if (sub_td != 0u && sub_td != ti && closure_is_anon(typedef_name_at(w, sub_td))) {
      collect_struct_meta_rec(wc, root_name, sub_td, base_off + foff, depth + 1,
                              sf_out, sf_len, sf_cap, bf_out, bf_len, bf_cap);
    }
  }
}

static void extract_struct_fields_and_bitfields(WinmdCache *wc, const uint8_t *ref_td,
                                                StructFieldEnt **out_sf, uint32_t *out_nsf,
                                                BitfieldEnt **out_bf, uint32_t *out_nbf) {
  const Winmd *w = &wc->w;
  uint32_t ntdef = rows(w, T_TypeDef), S = ssz(w), ti;
  StructFieldEnt *sf = NULL;
  BitfieldEnt *bf = NULL;
  uint32_t nsf = 0, sf_cap = 0, nbf = 0, bf_cap = 0;
  *out_sf = NULL; *out_nsf = 0;
  *out_bf = NULL; *out_nbf = 0;
  if (!ref_td || !wc->has_cx) return;
  for (ti = 1; ti <= ntdef; ti++) {
    uint32_t fs, fe, fi, n_inst = 0;
    const char *tname, *ename, *first_fname = NULL;
    int sz;
    if (!ref_td[ti]) continue;
    if (wc->typedef_arch && !arch_matches(wc->typedef_arch[ti], wc->cx.arch_mask)) continue;
    tname = typedef_name_at(w, ti);
    sz = sizeof_typedef_x64(&wc->cx, ti, 0);
    if (sz <= 0) continue;
    if (!struct_size_is_whitelist(tname) && !struct_size_name_ok(tname, (uint32_t)sz))
      continue;
    typedef_field_range(&wc->cx, ti, &fs, &fe);
    for (fi = fs; fi < fe; fi++) {
      const uint8_t *fr = w->tdata[T_Field] + (size_t)(fi - 1u) * w->rsz[T_Field];
      if (ru16(fr) & 0x10u) continue;
      if (n_inst == 0) first_fname = str_at(w, ridx(fr + 2, S));
      n_inst++;
    }
    if (n_inst == 0) continue;
    if (n_inst == 1 && first_fname && strcmp(first_fname, "Value") == 0) continue;
    collect_struct_meta_rec(wc, tname, ti, 0u, 0, &sf, &nsf, &sf_cap, &bf, &nbf, &bf_cap);
  }
  *out_sf = sf; *out_nsf = nsf;
  *out_bf = bf; *out_nbf = nbf;
}

static char *extract_winmd_json(const char *path, char **filt, int nf,
                                char **cfilt, int nc, char **efilt, int ne,
                                char **ifilt, int ni, char **lfilt, int nl,
                                int depth, char **gfilt, int ng,
                                char **pkfilt, int npk, uint32_t arch_mask) {
  (void)gfilt; (void)ng; (void)pkfilt; (void)npk;
  WinmdCache *wc = winmd_cache_get(path);
  Buf b = {0};
  uint32_t i, S, B, method_rows, ntdef;
  const uint32_t *dll_of;
  uint8_t *ref_td = NULL;
  MethodBest *best = NULL;
  MethodBest *by_name = NULL;
  uint32_t by_name_cap = 0, by_name_len = 0;
  int first = 1;
  int scan_methods = (nf > 0) || (nc == 0 && ne == 0 && ni == 0 && ng == 0 && npk == 0);
  if (!wc) return NULL;
  if (arch_mask == 0u) arch_mask = WINMD_ARCH_X64;
  winmd_cache_set_arch(wc, arch_mask);
  Winmd w = wc->w;
  S = ssz(&w); B = bsz(&w);
  method_rows = wc->method_rows;
  ntdef = wc->ntdef;
  dll_of = wc->dll_of;
  ref_td = (uint8_t *)calloc(ntdef + 1u, sizeof(uint8_t));
  if (!ref_td) return NULL;
  if (nf > 0) {
    best = (MethodBest *)malloc((size_t)nf * sizeof(MethodBest));
    if (!best) { free(ref_td); return NULL; }
    for (i = 0; i < (uint32_t)nf; i++) {
      int32_t r = winmd_cache_find_method(wc, filt[i], arch_mask);
      best[i].row = r;
      best[i].has_dll = (r >= 0 && moduleref_dll(&w, dll_of[r + 1], S)[0] != 0);
    }
  } else if (scan_methods) {
    for (i = 0; i < method_rows; i++) {
      const uint8_t *row = w.tdata[T_MethodDef] + (size_t)i * w.rsz[T_MethodDef];
      uint32_t name_idx, scope;
      const char *name, *dll;
      int has_dll;
      if (!arch_matches(wc->method_arch[i + 1], arch_mask)) continue;
      row += 8;
      name_idx = ridx(row, S);
      name = str_at(&w, name_idx);
      scope = dll_of[i + 1];
      dll = moduleref_dll(&w, scope, S);
      has_dll = dll[0] != 0;
      {
        uint32_t j, found = 0;
        for (j = 0; j < by_name_len; j++) {
          const uint8_t *brow =
              w.tdata[T_MethodDef] + (size_t)by_name[j].row * w.rsz[T_MethodDef];
          uint32_t bname_idx;
          brow += 8;
          bname_idx = ridx(brow, S);
          if (bname_idx == name_idx ||
              strcmp(str_at(&w, bname_idx), name) == 0) {
            consider_method(&by_name[j], (int32_t)i, has_dll);
            found = 1;
            break;
          }
        }
        if (!found) {
          if (by_name_len == by_name_cap) {
            uint32_t ncap = by_name_cap ? by_name_cap * 2u : 64u;
            MethodBest *nb =
                (MethodBest *)realloc(by_name, (size_t)ncap * sizeof(MethodBest));
            if (!nb) { free(by_name); free(best); free(ref_td); return NULL; }
            by_name = nb;
            by_name_cap = ncap;
          }
          by_name[by_name_len].row = -1;
          by_name[by_name_len].has_dll = 0;
          consider_method(&by_name[by_name_len], (int32_t)i, has_dll);
          by_name_len++;
        }
      }
    }
  }
  bputs(&b, "{\"schema\":\"mbtwin-ir5\",\"source\":"); bputj(&b, path);
  bputs(&b, ",\"methods\":[");
  /* Pass 2: emit the chosen row for each name (filter order when filtered). */
  if (scan_methods) {
    uint32_t param_idx_sz = rows(&w, T_Param) < (1u << 16) ? 2u : 4u;
    uint32_t nsel = nf > 0 ? (uint32_t)nf : by_name_len;
    for (i = 0; i < nsel; i++) {
      MethodBest *slot = nf > 0 ? &best[i] : &by_name[i];
      const uint8_t *row;
      uint32_t name_idx, sig_idx, scope, param_start, param_end;
      const char *name, *dll = "";
      int32_t mi;
      if (slot->row < 0) continue;
      mi = slot->row;
      row = w.tdata[T_MethodDef] + (size_t)mi * w.rsz[T_MethodDef];
      row += 8;
      name_idx = ridx(row, S); row += S;
      sig_idx = ridx(row, B); row += B;
      param_start = ridx(row, param_idx_sz);
      if ((uint32_t)mi + 1u < method_rows) {
        const uint8_t *nrow =
            w.tdata[T_MethodDef] + (size_t)(mi + 1) * w.rsz[T_MethodDef];
        nrow += 8 + S + B;
        param_end = ridx(nrow, param_idx_sz);
      } else {
        param_end = rows(&w, T_Param) + 1;
      }
      collect_sig_typedefs(&w, sig_idx, ref_td, ntdef, wc->typedef_arch, arch_mask);
      name = str_at(&w, name_idx);
      scope = dll_of[mi + 1];
      dll = moduleref_dll(&w, scope, S);
      if (!first) bputc(&b, ',');
      first = 0;
      bputs(&b, "{\"name\":"); bputj(&b, name);
      bputs(&b, ",\"dll\":"); bputj(&b, dll);
      bputs(&b, ",\"sig\":");
      if (emit_sig(&w, sig_idx, &b, param_start, param_end) != 0)
        bputs(&b, "{\"cc\":0,\"ret\":{\"kind\":\"void\"},\"params\":[]}");
      bputc(&b, '}');
    }
  }
  collect_com_sig_typedefs(&w, ifilt, ni, ref_td, ntdef, wc->typedef_arch, arch_mask);
  /* ClassLayout → struct_sizes + struct_offsets. */
  bputs(&b, "],\"struct_sizes\":{");
  {
    uint32_t nsz = 0, noff = 0, j;
    int sf = 1;
    FieldOffsetEnt *offs = NULL;
    if (wc->has_cx) {
      StructSizeEnt *ents;
      expand_struct_closure(&wc->cx, ref_td, lfilt, nl, depth);
      ents = select_struct_sizes(&wc->cx, ref_td, &nsz);
      for (j = 0; j < nsz; j++) {
        char num[32];
        if (!sf) bputc(&b, ',');
        sf = 0;
        bputj(&b, ents[j].name);
        snprintf(num, sizeof num, ":%u", ents[j].size);
        bputs(&b, num);
      }
      free(ents);
      offs = extract_struct_offsets(&wc->cx, ref_td, &noff);
    }
    if (sf) {
      bputs(&b, "\"SYSTEM_INFO\":48,\"SYSTEMTIME\":16,\"FILETIME\":8,\"SECURITY_ATTRIBUTES\":24");
    }
    bputs(&b, "},\"constants\":[");
    {
      uint32_t nconst = 0;
      ConstEnt *cents = extract_constants(&w, cfilt, nc, efilt, ne, &nconst,
                                          wc->typedef_arch, arch_mask);
      for (j = 0; j < nconst; j++) {
        if (j) bputc(&b, ',');
        bputs(&b, "{\"name\":"); bputj(&b, cents[j].name);
        bputs(&b, ",\"ty\":"); bputj(&b, cents[j].ty);
        bputs(&b, ",\"value\":"); bputj(&b, cents[j].value);
        bputc(&b, '}');
      }
      free_const_ents(cents, nconst);
    }
    bputs(&b, "],\"struct_offsets\":[");
    for (j = 0; j < noff; j++) {
      char num[32];
      if (j) bputc(&b, ',');
      bputs(&b, "{\"struct\":"); bputj(&b, offs[j].struct_name);
      bputs(&b, ",\"field\":"); bputj(&b, offs[j].field_name);
      snprintf(num, sizeof num, ",\"offset\":%u}", offs[j].offset);
      bputs(&b, num);
    }
    free(offs);
    bputs(&b, "],\"interfaces\":[");
    {
      uint32_t nif = 0;
      ComIfaceEnt *ifaces = extract_com_interfaces(&w, ifilt, ni, &nif,
                                                   wc->typedef_arch, arch_mask);
      for (j = 0; j < nif; j++) {
        uint32_t k;
        if (j) bputc(&b, ',');
        bputs(&b, "{\"name\":"); bputj(&b, ifaces[j].name);
        bputs(&b, ",\"ns\":"); bputj(&b, ifaces[j].ns);
        bputs(&b, ",\"base\":"); bputj(&b, ifaces[j].base);
        if (ifaces[j].guid.has_guid) {
          char gbuf[40];
          ComGuid *g = &ifaces[j].guid;
          snprintf(gbuf, sizeof gbuf,
                   "%08x-%04x-%04x-%02x%02x-%02x%02x%02x%02x%02x%02x",
                   (unsigned)g->data1, (unsigned)g->data2, (unsigned)g->data3,
                   (unsigned)g->data4[0], (unsigned)g->data4[1],
                   (unsigned)g->data4[2], (unsigned)g->data4[3],
                   (unsigned)g->data4[4], (unsigned)g->data4[5],
                   (unsigned)g->data4[6], (unsigned)g->data4[7]);
          bputs(&b, ",\"guid\":"); bputj(&b, gbuf);
        }
        bputs(&b, ",\"methods\":[");
        for (k = 0; k < ifaces[j].nmethods; k++) {
          char snum[32];
          ComMethodEnt *cm = &ifaces[j].methods[k];
          if (k) bputc(&b, ',');
          snprintf(snum, sizeof snum, "{\"slot\":%u,\"name\":", cm->slot);
          bputs(&b, snum);
          bputj(&b, cm->name);
          bputs(&b, ",\"sig\":");
          if (com_emit_sig(&w, cm->sig_idx, &b, cm->param_start, cm->param_end) != 0)
            bputs(&b, "{\"cc\":0,\"ret\":{\"kind\":\"void\"},\"params\":[]}");
          bputc(&b, '}');
        }
        bputs(&b, "]}");
      }
      free_com_interfaces(ifaces, nif);
    }
  }
  bputs(&b, "],\"doc_urls\":{");
  {
    int dfirst = 1;
    uint32_t nsel = scan_methods ? (nf > 0 ? (uint32_t)nf : by_name_len) : 0u;
    for (i = 0; i < nsel; i++) {
      MethodBest *slot = nf > 0 ? &best[i] : &by_name[i];
      const char *url = NULL;
      uint32_t ulen = 0;
      if (slot->row < 0) continue;
      if (decode_doc_url(&w, wc->method_doc_blob[slot->row + 1], &url, &ulen)) {
        const uint8_t *row = w.tdata[T_MethodDef] + (size_t)slot->row * w.rsz[T_MethodDef] + 8;
        const char *name = str_at(&w, ridx(row, S));
        if (!dfirst) bputc(&b, ',');
        dfirst = 0;
        bputj(&b, name);
        bputc(&b, ':');
        bputj_n(&b, url, ulen);
      }
    }
    for (i = 1; i <= ntdef; i++) {
      const char *url = NULL;
      uint32_t ulen = 0;
      if (!arch_matches(wc->typedef_arch[i], arch_mask)) continue;
      if (!ref_td[i] && ni == 0) continue;
      if (!ref_td[i]) {
        const char *tname = typedef_name_at(&w, i);
        if (wanted_idx(tname, ifilt, ni) < 0) continue;
      }
      if (decode_doc_url(&w, wc->typedef_doc_blob[i], &url, &ulen)) {
        if (!dfirst) bputc(&b, ',');
        dfirst = 0;
        bputj(&b, typedef_name_at(&w, i));
        bputc(&b, ':');
        bputj_n(&b, url, ulen);
      }
    }
  }
  bputs(&b, "},\"last_error\":[");
  {
    int lfirst = 1;
    uint32_t nsel = scan_methods ? (nf > 0 ? (uint32_t)nf : by_name_len) : 0u;
    for (i = 0; i < nsel; i++) {
      MethodBest *slot = nf > 0 ? &best[i] : &by_name[i];
      if (slot->row < 0 || !wc->sle_of[slot->row + 1]) continue;
      {
        const uint8_t *row = w.tdata[T_MethodDef] + (size_t)slot->row * w.rsz[T_MethodDef] + 8;
        if (!lfirst) bputc(&b, ',');
        lfirst = 0;
        bputj(&b, str_at(&w, ridx(row, S)));
      }
    }
  }
  bputs(&b, "],\"min_os\":{");
  {
    int ofirst = 1;
    uint32_t nsel = scan_methods ? (nf > 0 ? (uint32_t)nf : by_name_len) : 0u;
    for (i = 0; i < nsel; i++) {
      MethodBest *slot = nf > 0 ? &best[i] : &by_name[i];
      const char *pl = NULL;
      uint32_t plen = 0;
      if (slot->row < 0) continue;
      if (decode_doc_url(&w, wc->method_os_blob[slot->row + 1], &pl, &plen)) {
        const uint8_t *row = w.tdata[T_MethodDef] + (size_t)slot->row * w.rsz[T_MethodDef] + 8;
        if (!ofirst) bputc(&b, ',');
        ofirst = 0;
        bputj(&b, str_at(&w, ridx(row, S)));
        bputc(&b, ':');
        bputj_n(&b, pl, plen);
      }
    }
    for (i = 1; i <= ntdef; i++) {
      const char *pl = NULL;
      uint32_t plen = 0;
      if (!arch_matches(wc->typedef_arch[i], arch_mask)) continue;
      if (ni == 0 || wanted_idx(typedef_name_at(&w, i), ifilt, ni) < 0) continue;
      if (decode_doc_url(&w, wc->typedef_os_blob[i], &pl, &plen)) {
        if (!ofirst) bputc(&b, ',');
        ofirst = 0;
        bputj(&b, typedef_name_at(&w, i));
        bputc(&b, ':');
        bputj_n(&b, pl, plen);
      }
    }
  }
  bputs(&b, "},\"struct_fields\":[");
  {
    StructFieldEnt *sfs = NULL;
    BitfieldEnt *bfs = NULL;
    uint32_t nsf = 0, nbf = 0, j;
    extract_struct_fields_and_bitfields(wc, ref_td, &sfs, &nsf, &bfs, &nbf);
    for (j = 0; j < nsf; j++) {
      const uint8_t *sp = sfs[j].sig;
      const uint8_t *send = sfs[j].sig + sfs[j].sig_len;
      char num[64];
      if (j) bputc(&b, ',');
      bputs(&b, "{\"struct\":"); bputj(&b, sfs[j].struct_name);
      bputs(&b, ",\"field\":"); bputj(&b, sfs[j].field_name);
      snprintf(num, sizeof num, ",\"offset\":%u,\"size\":%u,\"ty\":",
               sfs[j].offset, sfs[j].size);
      bputs(&b, num);
      if (tw_type(&w, &sp, send, &b, 0, NULL, 0) != 0)
        bputs(&b, "{\"kind\":\"unk\"}");
      snprintf(num, sizeof num, ",\"array_len\":%u,\"elem_size\":%u}",
               sfs[j].array_len, sfs[j].elem_size);
      bputs(&b, num);
    }
    free(sfs);
    bputs(&b, "],\"bitfields\":[");
    for (j = 0; j < nbf; j++) {
      char num[96];
      if (j) bputc(&b, ',');
      bputs(&b, "{\"struct\":"); bputj(&b, bfs[j].struct_name);
      bputs(&b, ",\"field\":"); bputj(&b, bfs[j].field_name);
      snprintf(num, sizeof num,
               ",\"byte_offset\":%u,\"bit_offset\":%u,\"bit_length\":%u}",
               bfs[j].byte_offset, bfs[j].bit_offset, bfs[j].bit_length);
      bputs(&b, num);
      free((void *)bfs[j].field_name);
    }
    free(bfs);
  }
  bputs(&b, "],\"missing\":[]}");
  free(ref_td);
  free(best);
  free(by_name);
  return b.data;
}

/* Same selection as extract_winmd_json; emit WIR5 bytes (+ trailing sections). Caller frees Buf.data. */
static char *extract_winmd_wir(const char *path, char **filt, int nf,
                               char **cfilt, int nc, char **efilt, int ne,
                               char **ifilt, int ni, char **lfilt, int nl,
                               int depth, char **gfilt, int ng,
                               char **pkfilt, int npk, uint32_t arch_mask,
                               size_t *out_len) {
  WinmdCache *wc = winmd_cache_get(path);
  Buf b = {0};
  uint32_t i, S, B, method_rows, ntdef;
  const uint32_t *dll_of;
  uint8_t *ref_td = NULL;
  MethodBest *best = NULL;
  MethodBest *by_name = NULL;
  uint32_t by_name_cap = 0, by_name_len = 0;
  int scan_methods = (nf > 0) || (nc == 0 && ne == 0 && ni == 0 && ng == 0 && npk == 0);
  uint32_t size_count = 0;
  if (out_len) *out_len = 0;
  if (!wc) return NULL;
  if (arch_mask == 0u) arch_mask = WINMD_ARCH_X64;
  winmd_cache_set_arch(wc, arch_mask);
  Winmd w = wc->w;
  S = ssz(&w); B = bsz(&w);
  method_rows = wc->method_rows;
  ntdef = wc->ntdef;
  dll_of = wc->dll_of;
  ref_td = (uint8_t *)calloc(ntdef + 1u, sizeof(uint8_t));
  if (!ref_td) return NULL;
  if (nf > 0) {
    best = (MethodBest *)malloc((size_t)nf * sizeof(MethodBest));
    if (!best) { free(ref_td); return NULL; }
    for (i = 0; i < (uint32_t)nf; i++) {
      int32_t r = winmd_cache_find_method(wc, filt[i], arch_mask);
      best[i].row = r;
      best[i].has_dll = (r >= 0 && moduleref_dll(&w, dll_of[r + 1], S)[0] != 0);
    }
  } else if (scan_methods) {
    for (i = 0; i < method_rows; i++) {
      const uint8_t *row = w.tdata[T_MethodDef] + (size_t)i * w.rsz[T_MethodDef];
      uint32_t name_idx, scope;
      const char *name, *dll;
      int has_dll;
      if (!arch_matches(wc->method_arch[i + 1], arch_mask)) continue;
      row += 8;
      name_idx = ridx(row, S);
      name = str_at(&w, name_idx);
      scope = dll_of[i + 1];
      dll = moduleref_dll(&w, scope, S);
      has_dll = dll[0] != 0;
      {
        uint32_t j, found = 0;
        for (j = 0; j < by_name_len; j++) {
          const uint8_t *brow =
              w.tdata[T_MethodDef] + (size_t)by_name[j].row * w.rsz[T_MethodDef];
          uint32_t bname_idx;
          brow += 8;
          bname_idx = ridx(brow, S);
          if (bname_idx == name_idx || strcmp(str_at(&w, bname_idx), name) == 0) {
            consider_method(&by_name[j], (int32_t)i, has_dll);
            found = 1;
            break;
          }
        }
        if (!found) {
          if (by_name_len == by_name_cap) {
            uint32_t ncap = by_name_cap ? by_name_cap * 2u : 64u;
            MethodBest *nb =
                (MethodBest *)realloc(by_name, (size_t)ncap * sizeof(MethodBest));
            if (!nb) { free(by_name); free(best); free(ref_td); return NULL; }
            by_name = nb; by_name_cap = ncap;
          }
          by_name[by_name_len].row = -1;
          by_name[by_name_len].has_dll = 0;
          consider_method(&by_name[by_name_len], (int32_t)i, has_dll);
          by_name_len++;
        }
      }
    }
  }

  /* WIR5 header */
  wir_u8(&b, 'W'); wir_u8(&b, 'I'); wir_u8(&b, 'R'); wir_u8(&b, '5');
  wir_str(&b, "mbtwin-ir5");
  wir_str(&b, path);

  {
    uint32_t param_idx_sz = rows(&w, T_Param) < (1u << 16) ? 2u : 4u;
    uint32_t nsel = scan_methods ? (nf > 0 ? (uint32_t)nf : by_name_len) : 0u;
    uint32_t emitted = 0;
    size_t nmethods_pos;
    /* count emitable */
    for (i = 0; i < nsel; i++) {
      MethodBest *slot = nf > 0 ? &best[i] : &by_name[i];
      if (slot->row >= 0) emitted++;
    }
    wir_u32(&b, emitted);
    nmethods_pos = b.len; (void)nmethods_pos;
    for (i = 0; i < nsel; i++) {
      MethodBest *slot = nf > 0 ? &best[i] : &by_name[i];
      const uint8_t *row;
      uint32_t name_idx, sig_idx, scope, param_start, param_end;
      const char *name, *dll = "";
      int32_t mi;
      if (slot->row < 0) continue;
      mi = slot->row;
      row = w.tdata[T_MethodDef] + (size_t)mi * w.rsz[T_MethodDef];
      row += 8;
      name_idx = ridx(row, S); row += S;
      sig_idx = ridx(row, B); row += B;
      param_start = ridx(row, param_idx_sz);
      if ((uint32_t)mi + 1u < method_rows) {
        const uint8_t *nrow =
            w.tdata[T_MethodDef] + (size_t)(mi + 1) * w.rsz[T_MethodDef];
        nrow += 8 + S + B;
        param_end = ridx(nrow, param_idx_sz);
      } else {
        param_end = rows(&w, T_Param) + 1;
      }
      collect_sig_typedefs(&w, sig_idx, ref_td, ntdef, wc->typedef_arch, arch_mask);
      name = str_at(&w, name_idx);
      scope = dll_of[mi + 1];
      dll = moduleref_dll(&w, scope, S);
      wir_str(&b, name);
      wir_str(&b, dll);
      if (wir_sig(&w, sig_idx, &b, param_start, param_end) != 0) {
        /* void ret, 0 ret_flags, 0 params */
        wir_str(&b, "void"); wir_str(&b, ""); wir_u8(&b, 0);
        wir_u32(&b, 0);
        wir_u32(&b, 0);
      }
    }
  }

  collect_com_sig_typedefs(&w, ifilt, ni, ref_td, ntdef, wc->typedef_arch, arch_mask);
  /* struct_sizes, constants, struct_offsets */
  {
    size_t count_pos = b.len;
    uint32_t nsz = 0, noff = 0, nconst = 0, j;
    FieldOffsetEnt *offs = NULL;
    ConstEnt *cents = NULL;
    wir_u32(&b, 0); /* placeholder */
    if (wc->has_cx) {
      StructSizeEnt *ents;
      expand_struct_closure(&wc->cx, ref_td, lfilt, nl, depth);
      ents = select_struct_sizes(&wc->cx, ref_td, &nsz);
      for (j = 0; j < nsz; j++) {
        wir_str(&b, ents[j].name);
        wir_u32(&b, ents[j].size);
        size_count++;
      }
      free(ents);
      offs = extract_struct_offsets(&wc->cx, ref_td, &noff);
    }
    if (size_count == 0) {
      wir_str(&b, "SYSTEM_INFO"); wir_u32(&b, 48); size_count++;
      wir_str(&b, "SYSTEMTIME"); wir_u32(&b, 16); size_count++;
      wir_str(&b, "FILETIME"); wir_u32(&b, 8); size_count++;
      wir_str(&b, "SECURITY_ATTRIBUTES"); wir_u32(&b, 24); size_count++;
    }
    /* patch size_count */
    b.data[count_pos] = (char)(size_count & 0xff);
    b.data[count_pos + 1] = (char)((size_count >> 8) & 0xff);
    b.data[count_pos + 2] = (char)((size_count >> 16) & 0xff);
    b.data[count_pos + 3] = (char)((size_count >> 24) & 0xff);

    cents = extract_constants(&w, cfilt, nc, efilt, ne, &nconst,
                              wc->typedef_arch, arch_mask);
    wir_u32(&b, nconst);
    for (j = 0; j < nconst; j++) {
      wir_str(&b, cents[j].name);
      wir_str(&b, cents[j].ty);
      wir_str(&b, cents[j].value);
    }
    free_const_ents(cents, nconst);

    wir_u32(&b, noff);
    for (j = 0; j < noff; j++) {
      wir_str(&b, offs[j].struct_name);
      wir_str(&b, offs[j].field_name);
      wir_u32(&b, offs[j].offset);
    }
    free(offs);

    {
      uint32_t nif = 0;
      ComIfaceEnt *ifaces = extract_com_interfaces(&w, ifilt, ni, &nif,
                                                   wc->typedef_arch, arch_mask);
      wir_u32(&b, nif);
      for (j = 0; j < nif; j++) {
        uint32_t k;
        wir_str(&b, ifaces[j].name);
        wir_str(&b, ifaces[j].ns);
        if (ifaces[j].guid.has_guid) {
          wir_u8(&b, 1);
          wir_u32(&b, ifaces[j].guid.data1);
          wir_u16(&b, ifaces[j].guid.data2);
          wir_u16(&b, ifaces[j].guid.data3);
          for (k = 0; k < 8; k++) wir_u8(&b, ifaces[j].guid.data4[k]);
        } else {
          wir_u8(&b, 0);
        }
        wir_str(&b, ifaces[j].base);
        wir_u32(&b, ifaces[j].nmethods);
        for (k = 0; k < ifaces[j].nmethods; k++) {
          ComMethodEnt *cm = &ifaces[j].methods[k];
          wir_u32(&b, cm->slot);
          wir_str(&b, cm->name);
          if (com_wir_sig(&w, cm->sig_idx, &b, cm->param_start, cm->param_end) != 0) {
            wir_str(&b, "void"); wir_str(&b, ""); wir_u8(&b, 0);
            wir_u32(&b, 0);
          }
        }
      }
      free_com_interfaces(ifaces, nif);
    }

    /* Trailing doc_urls: DocumentationAttribute URLs for selected methods + referenced TypeDefs */
    {
      size_t doc_count_pos = b.len;
      uint32_t ndocs = 0;
      uint32_t nsel = scan_methods ? (nf > 0 ? (uint32_t)nf : by_name_len) : 0u;
      wir_u32(&b, 0); /* placeholder */
      for (i = 0; i < nsel; i++) {
        MethodBest *slot = nf > 0 ? &best[i] : &by_name[i];
        const char *url = NULL;
        uint32_t ulen = 0;
        if (slot->row < 0) continue;
        if (decode_doc_url(&w, wc->method_doc_blob[slot->row + 1], &url, &ulen)) {
          const uint8_t *row = w.tdata[T_MethodDef] + (size_t)slot->row * w.rsz[T_MethodDef] + 8;
          const char *name = str_at(&w, ridx(row, S));
          wir_str(&b, name);
          wir_str_n(&b, url, ulen);
          ndocs++;
        }
      }
      for (i = 1; i <= ntdef; i++) {
        const char *url = NULL;
        uint32_t ulen = 0;
        if (!arch_matches(wc->typedef_arch[i], arch_mask)) continue;
        if (!ref_td[i] && ni == 0) continue;
        if (!ref_td[i]) {
          /* Check if this TypeDef is one of the requested COM interfaces. */
          const char *tname = typedef_name_at(&w, i);
          if (wanted_idx(tname, ifilt, ni) < 0) continue;
        }
        if (decode_doc_url(&w, wc->typedef_doc_blob[i], &url, &ulen)) {
          wir_str(&b, typedef_name_at(&w, i));
          wir_str_n(&b, url, ulen);
          ndocs++;
        }
      }
      b.data[doc_count_pos] = (char)(ndocs & 0xff);
      b.data[doc_count_pos + 1] = (char)((ndocs >> 8) & 0xff);
      b.data[doc_count_pos + 2] = (char)((ndocs >> 16) & 0xff);
      b.data[doc_count_pos + 3] = (char)((ndocs >> 24) & 0xff);
    }
    /* Trailing last_error: selected methods with SupportsLastError (WIR8). */
    {
      size_t sle_count_pos = b.len;
      uint32_t nsle = 0;
      uint32_t nsel = scan_methods ? (nf > 0 ? (uint32_t)nf : by_name_len) : 0u;
      wir_u32(&b, 0); /* placeholder */
      for (i = 0; i < nsel; i++) {
        MethodBest *slot = nf > 0 ? &best[i] : &by_name[i];
        if (slot->row < 0 || !wc->sle_of[slot->row + 1]) continue;
        {
          const uint8_t *row = w.tdata[T_MethodDef] + (size_t)slot->row * w.rsz[T_MethodDef] + 8;
          wir_str(&b, str_at(&w, ridx(row, S)));
          nsle++;
        }
      }
      b.data[sle_count_pos] = (char)(nsle & 0xff);
      b.data[sle_count_pos + 1] = (char)((nsle >> 8) & 0xff);
      b.data[sle_count_pos + 2] = (char)((nsle >> 16) & 0xff);
      b.data[sle_count_pos + 3] = (char)((nsle >> 24) & 0xff);
    }
    /* Trailing min_os: [SupportedOSPlatform("windowsX.Y.Z")] of selected
     * methods and requested COM interfaces (WIR10). */
    {
      size_t os_count_pos = b.len;
      uint32_t nos = 0;
      uint32_t nsel = scan_methods ? (nf > 0 ? (uint32_t)nf : by_name_len) : 0u;
      wir_u32(&b, 0); /* placeholder */
      for (i = 0; i < nsel; i++) {
        MethodBest *slot = nf > 0 ? &best[i] : &by_name[i];
        const char *pl = NULL;
        uint32_t plen = 0;
        if (slot->row < 0) continue;
        if (decode_doc_url(&w, wc->method_os_blob[slot->row + 1], &pl, &plen)) {
          const uint8_t *row = w.tdata[T_MethodDef] + (size_t)slot->row * w.rsz[T_MethodDef] + 8;
          wir_str(&b, str_at(&w, ridx(row, S)));
          wir_str_n(&b, pl, plen);
          nos++;
        }
      }
      for (i = 1; i <= ntdef; i++) {
        const char *pl = NULL;
        uint32_t plen = 0;
        if (!arch_matches(wc->typedef_arch[i], arch_mask)) continue;
        if (ni == 0 || wanted_idx(typedef_name_at(&w, i), ifilt, ni) < 0) continue;
        if (decode_doc_url(&w, wc->typedef_os_blob[i], &pl, &plen)) {
          wir_str(&b, typedef_name_at(&w, i));
          wir_str_n(&b, pl, plen);
          nos++;
        }
      }
      b.data[os_count_pos] = (char)(nos & 0xff);
      b.data[os_count_pos + 1] = (char)((nos >> 8) & 0xff);
      b.data[os_count_pos + 2] = (char)((nos >> 16) & 0xff);
      b.data[os_count_pos + 3] = (char)((nos >> 24) & 0xff);
    }
    /* Trailing guids (WIN-05). */
    {
      uint32_t nguid = 0, k;
      GuidConstEnt *gents = extract_guid_consts(wc, gfilt, ng, &nguid);
      wir_u32(&b, nguid);
      for (j = 0; j < nguid; j++) {
        wir_str(&b, gents[j].name);
        wir_u32(&b, gents[j].data1);
        wir_u16(&b, gents[j].data2);
        wir_u16(&b, gents[j].data3);
        for (k = 0; k < 8; k++) wir_u8(&b, gents[j].data4[k]);
      }
      free_guid_consts(gents, nguid);
    }
    /* Trailing property_keys (WIN-05). */
    {
      uint32_t npk_out = 0, k;
      PropertyKeyEnt *pkents = extract_property_keys(wc, pkfilt, npk, &npk_out);
      wir_u32(&b, npk_out);
      for (j = 0; j < npk_out; j++) {
        wir_str(&b, pkents[j].name);
        wir_u32(&b, pkents[j].data1);
        wir_u16(&b, pkents[j].data2);
        wir_u16(&b, pkents[j].data3);
        for (k = 0; k < 8; k++) wir_u8(&b, pkents[j].data4[k]);
        wir_u32(&b, pkents[j].pid);
      }
      free(pkents);
    }
    /* Trailing struct_fields + bitfields (WIN-08 / WIN-04). */
    {
      StructFieldEnt *sfs = NULL;
      BitfieldEnt *bfs = NULL;
      uint32_t nsf = 0, nbf = 0;
      extract_struct_fields_and_bitfields(wc, ref_td, &sfs, &nsf, &bfs, &nbf);
      wir_u32(&b, nsf);
      for (j = 0; j < nsf; j++) {
        const uint8_t *sp = sfs[j].sig;
        const uint8_t *send = sfs[j].sig + sfs[j].sig_len;
        wir_str(&b, sfs[j].struct_name);
        wir_str(&b, sfs[j].field_name);
        wir_u32(&b, sfs[j].offset);
        wir_u32(&b, sfs[j].size);
        if (tw_type(&w, &sp, send, &b, 1, NULL, 0) != 0) {
          wir_str(&b, "unk"); wir_str(&b, ""); wir_u8(&b, 0);
        }
        wir_u32(&b, sfs[j].array_len);
        wir_u32(&b, sfs[j].elem_size);
      }
      free(sfs);
      wir_u32(&b, nbf);
      for (j = 0; j < nbf; j++) {
        wir_str(&b, bfs[j].struct_name);
        wir_str(&b, bfs[j].field_name);
        wir_u32(&b, bfs[j].byte_offset);
        wir_u32(&b, bfs[j].bit_offset);
        wir_u32(&b, bfs[j].bit_length);
        free((void *)bfs[j].field_name);
      }
      free(bfs);
    }
  }

  free(ref_td);
  free(best);
  free(by_name);
  if (out_len) *out_len = b.len;
  return b.data;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t win32_winmd_ir_wir(moonbit_string_t path,
                                   moonbit_string_t filter_csv,
                                   moonbit_string_t const_csv,
                                   moonbit_string_t enum_csv,
                                   moonbit_string_t iface_csv,
                                   moonbit_string_t layout_csv,
                                   int32_t closure_depth,
                                   moonbit_string_t guid_csv,
                                   moonbit_string_t pkey_csv,
                                   int32_t arch_mask) {
  char *p = mbt_string_to_utf8(path, NULL);
  char *f = mbt_string_to_utf8(filter_csv, NULL);
  char *c = mbt_string_to_utf8(const_csv, NULL);
  char *e = mbt_string_to_utf8(enum_csv, NULL);
  char *iv = mbt_string_to_utf8(iface_csv, NULL);
  char *lv = mbt_string_to_utf8(layout_csv, NULL);
  char *gv = mbt_string_to_utf8(guid_csv, NULL);
  char *pv = mbt_string_to_utf8(pkey_csv, NULL);
  char **filt = NULL, **cfilt = NULL, **efilt = NULL, **ifilt = NULL, **lfilt = NULL;
  char **gfilt = NULL, **pkfilt = NULL;
  int nf = 0, nc = 0, ne = 0, ni = 0, nl = 0, ng = 0, npk = 0;
  size_t n = 0;
  uint32_t amask = arch_mask > 0 ? (uint32_t)arch_mask : WINMD_ARCH_X64;
  char *wir;
  moonbit_bytes_t out;
  int32_t i;
  if (!p) {
    free(f); free(c); free(e); free(iv); free(lv); free(gv); free(pv);
    return moonbit_make_bytes(0, 0);
  }
  filt = split_csv(f, &nf);
  cfilt = split_csv(c, &nc);
  efilt = split_csv(e, &ne);
  ifilt = split_csv(iv, &ni);
  lfilt = split_csv(lv, &nl);
  gfilt = split_csv(gv, &ng);
  pkfilt = split_csv(pv, &npk);
  wir = extract_winmd_wir(p, filt, nf, cfilt, nc, efilt, ne, ifilt, ni, lfilt, nl,
                          (int)closure_depth, gfilt, ng, pkfilt, npk, amask, &n);
  free(filt); free(cfilt); free(efilt); free(ifilt); free(lfilt); free(gfilt); free(pkfilt);
  free(p); free(f); free(c); free(e); free(iv); free(lv); free(gv); free(pv);
  if (!wir || n == 0) {
    free(wir);
    return moonbit_make_bytes(0, 0);
  }
  out = moonbit_make_bytes((int)n, 0);
  for (i = 0; i < (int32_t)n; i++) out[i] = (int)(unsigned char)wir[i];
  free(wir);
  return out;
}

MOONBIT_FFI_EXPORT
moonbit_string_t win32_winmd_ir_json(moonbit_string_t path,
                                     moonbit_string_t filter_csv,
                                     moonbit_string_t const_csv,
                                     moonbit_string_t enum_csv,
                                     moonbit_string_t iface_csv,
                                     moonbit_string_t layout_csv,
                                     int32_t closure_depth,
                                     moonbit_string_t guid_csv,
                                     moonbit_string_t pkey_csv,
                                     int32_t arch_mask) {
  char *p = mbt_string_to_utf8(path, NULL);
  char *f = mbt_string_to_utf8(filter_csv, NULL);
  char *c = mbt_string_to_utf8(const_csv, NULL);
  char *e = mbt_string_to_utf8(enum_csv, NULL);
  char *iv = mbt_string_to_utf8(iface_csv, NULL);
  char *lv = mbt_string_to_utf8(layout_csv, NULL);
  char *gv = mbt_string_to_utf8(guid_csv, NULL);
  char *pv = mbt_string_to_utf8(pkey_csv, NULL);
  char **filt = NULL, **cfilt = NULL, **efilt = NULL, **ifilt = NULL, **lfilt = NULL;
  char **gfilt = NULL, **pkfilt = NULL;
  int nf = 0, nc = 0, ne = 0, ni = 0, nl = 0, ng = 0, npk = 0;
  uint32_t amask = arch_mask > 0 ? (uint32_t)arch_mask : WINMD_ARCH_X64;
  char *json;
  moonbit_string_t out;
  if (!p) {
    free(f); free(c); free(e); free(iv); free(lv); free(gv); free(pv);
    return utf8_to_mbt_string("{\"error\":\"bad path\"}", 20);
  }
  filt = split_csv(f, &nf);
  cfilt = split_csv(c, &nc);
  efilt = split_csv(e, &ne);
  ifilt = split_csv(iv, &ni);
  lfilt = split_csv(lv, &nl);
  gfilt = split_csv(gv, &ng);
  pkfilt = split_csv(pv, &npk);
  json = extract_winmd_json(p, filt, nf, cfilt, nc, efilt, ne, ifilt, ni, lfilt, nl,
                            (int)closure_depth, gfilt, ng, pkfilt, npk, amask);
  free(filt); free(cfilt); free(efilt); free(ifilt); free(lfilt); free(gfilt); free(pkfilt);
  free(p); free(f); free(c); free(e); free(iv); free(lv); free(gv); free(pv);
  if (!json) return utf8_to_mbt_string("{\"error\":\"parse failed\"}", 24);
  out = utf8_to_mbt_string(json, strlen(json));
  free(json);
  return out;
}

/* "Name\tDLL\tplatform\n" for every P/Invoke MethodDef (ImplMap DLL) that
 * carries [SupportedOSPlatform]; sorted by name (check-min-os.sh). */
MOONBIT_FFI_EXPORT
moonbit_string_t win32_winmd_os_table(moonbit_string_t path) {
  char *p = mbt_string_to_utf8(path, NULL);
  WinmdCache *wc;
  Buf b = {0};
  uint32_t i, S;
  moonbit_string_t out;
  if (!p) return utf8_to_mbt_string("", 0);
  wc = winmd_cache_get(p);
  free(p);
  if (!wc) return utf8_to_mbt_string("", 0);
  S = ssz(&wc->w);
  for (i = 0; i < wc->method_rows; i++) {
    uint32_t r = wc->method_by_name[i];
    const char *pl = NULL, *dll;
    uint32_t plen = 0;
    const uint8_t *row;
    if (wc->dll_of[r + 1] == 0u) continue;
    if (!decode_doc_url(&wc->w, wc->method_os_blob[r + 1], &pl, &plen)) continue;
    row = wc->w.tdata[T_MethodDef] + (size_t)r * wc->w.rsz[T_MethodDef] + 8;
    dll = moduleref_dll(&wc->w, wc->dll_of[r + 1], S);
    bputs(&b, str_at(&wc->w, ridx(row, S)));
    bputc(&b, '\t');
    bputs(&b, dll);
    bputc(&b, '\t');
    {
      uint32_t k;
      for (k = 0; k < plen; k++) bputc(&b, pl[k]);
    }
    bputc(&b, '\n');
  }
  if (!b.data) return utf8_to_mbt_string("", 0);
  out = utf8_to_mbt_string(b.data, b.len);
  free(b.data);
  return out;
}

/* Sorted "key\tvalue..." TSV docs tables (_cache/win32-docs.tsv,
 * _cache/winrt-docs.tsv from scripts/fetch-api-docs.sh): read once per
 * process and path, binary-searched over byte offsets (no line index). */
typedef struct { char *path; char *data; size_t len; } DocsTsv;
static DocsTsv g_docs_tsv[4];

static DocsTsv *docs_tsv_get(const char *path) {
  int k, slot = -1;
  size_t n = 0;
  DocsTsv *d;
  for (k = 0; k < 4; k++) {
    if (g_docs_tsv[k].path && strcmp(g_docs_tsv[k].path, path) == 0) return &g_docs_tsv[k];
    if (slot < 0 && !g_docs_tsv[k].path) slot = k;
  }
  if (slot < 0) return NULL;
  d = &g_docs_tsv[slot];
  d->data = read_file(path, &n);
  d->path = strdup(path);
  d->len = d->data ? n : 0;
  return d;
}

/* 1 when the docs table exists and is non-empty. */
MOONBIT_FFI_EXPORT
int32_t win32_docs_available(moonbit_string_t path) {
  char *p = mbt_string_to_utf8(path, NULL);
  DocsTsv *d;
  if (!p) return 0;
  d = docs_tsv_get(p);
  free(p);
  return d && d->len > 0 ? 1 : 0;
}

/* Compare the key of the line at `ln` (up to '\t' / '\n' / end) with kz:
 * <0, 0, >0 like strcmp (bytewise). */
static int docs_cmp_line(const char *ln, size_t rem, const char *kz, size_t klen) {
  size_t j = 0;
  while (j < rem && ln[j] != '\t' && ln[j] != '\n') {
    if (j >= klen) return 1; /* key is a proper prefix of the line key */
    if ((unsigned char)ln[j] != (unsigned char)kz[j])
      return (unsigned char)ln[j] < (unsigned char)kz[j] ? -1 : 1;
    j++;
  }
  return j == klen ? 0 : -1; /* line key is a proper prefix of key */
}

/* The rest of the line after "key\t" ("" when absent). */
MOONBIT_FFI_EXPORT
moonbit_string_t win32_docs_lookup(moonbit_string_t path, moonbit_string_t key) {
  char *p = mbt_string_to_utf8(path, NULL);
  char *kz = mbt_string_to_utf8(key, NULL);
  DocsTsv *d;
  size_t lo = 0, hi, klen;
  moonbit_string_t out = NULL;
  if (!p || !kz) { free(p); free(kz); return utf8_to_mbt_string("", 0); }
  d = docs_tsv_get(p);
  free(p);
  klen = strlen(kz);
  hi = d ? d->len : 0;
  /* Invariant: lo and hi are line starts (or len); the key, if present, is
   * on a line starting in [lo, hi). */
  while (lo < hi) {
    size_t mid = lo + (hi - lo) / 2u, e;
    int c;
    while (mid > lo && d->data[mid - 1] != '\n') mid--;
    c = docs_cmp_line(d->data + mid, d->len - mid, kz, klen);
    if (c == 0) {
      size_t s = mid + klen + 1;
      e = s;
      while (e < d->len && d->data[e] != '\n') e++;
      out = s <= d->len ? utf8_to_mbt_string(d->data + s, e > s ? e - s : 0) : NULL;
      break;
    }
    if (c < 0) {
      e = mid;
      while (e < d->len && d->data[e] != '\n') e++;
      lo = e < d->len ? e + 1 : d->len;
    } else {
      hi = mid;
    }
  }
  free(kz);
  return out ? out : utf8_to_mbt_string("", 0);
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t win32_read_bytes_file(moonbit_string_t path) {
  char *fname = mbt_string_to_utf8(path, NULL);
  size_t n = 0;
  char *buf;
  moonbit_bytes_t out;
  int32_t i;
  if (!fname) return moonbit_make_bytes(0, 0);
  buf = read_file(fname, &n);
  free(fname);
  if (!buf) return moonbit_make_bytes(0, 0);
  out = moonbit_make_bytes((int)n, 0);
  for (i = 0; i < (int32_t)n; i++) out[i] = (int)(unsigned char)buf[i];
  free(buf);
  return out;
}

MOONBIT_FFI_EXPORT
moonbit_string_t win32_file_fingerprint(moonbit_string_t path) {
  char *fname = mbt_string_to_utf8(path, NULL);
  struct stat st;
  char buf[64];
  int n;
  if (!fname) return utf8_to_mbt_string("", 0);
  if (stat(fname, &st) != 0 || !S_ISREG(st.st_mode)) {
    free(fname);
    return utf8_to_mbt_string("", 0);
  }
  free(fname);
  n = snprintf(buf, sizeof buf, "%lld:%lld",
               (long long)st.st_size, (long long)st.st_mtime);
  if (n < 0) return utf8_to_mbt_string("", 0);
  return utf8_to_mbt_string(buf, (size_t)n);
}

MOONBIT_FFI_EXPORT
int32_t win32_write_bytes_file(moonbit_string_t path, moonbit_bytes_t contents) {
  char *fname = mbt_string_to_utf8(path, NULL);
  FILE *f;
  int32_t n, i;
  if (!fname) return 1;
  f = fopen(fname, "wb");
  if (!f) { free(fname); return 2; }
  n = contents ? (int32_t)Moonbit_array_length(contents) : 0;
  for (i = 0; i < n; i++) {
    if (fputc((unsigned char)contents[i], f) == EOF) {
      fclose(f); free(fname); return 3;
    }
  }
  fclose(f); free(fname);
  return 0;
}