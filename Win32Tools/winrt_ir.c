/*
 * Win32Tools WinRT metadata reader: Windows.winmd (union metadata) -> JSON.
 *
 * Self-contained ECMA-335 reader (every table is sized, unlike winmd_ir.c
 * which only needs the Win32 subset) so the Win32 generate path is untouched.
 * C extracts; MoonBit (winrt_emit.mbt) emits.
 *
 * Output (one JSON object):
 *   {"types":[...], "missing":[names...]}
 * Each type: {"kind":"interface"|"class"|"enum"|"struct"|"delegate"|"other",
 *             "ns","name","guid", ...}.
 *   interface: "generic":0|1, "methods":[{"name","abi","special","slot",
 *              "params":[{"name","in","out","t":T}], "ret":T}]
 *              (slot = 6 + declaration index: WinRT interfaces never inherit
 *              vtables; every one starts with the 6 IInspectable slots;
 *              "name" is the OverloadAttribute name when present)
 *   class:     "default":"Ns.IFoo", "default_guid", "sig", "activatable":
 *              [factory iface names; "" = RoActivateInstance], "statics":[...]
 *   enum:      "u":"i4"|"u4", "values":[{"name","value"}]
 *   generic async interfaces also carry "handler_guid" (completion delegate).
 * "refs":[{"name","t":T}] resolves "=Full.Name" entries of types_csv (type
 * arguments of configured generic instantiations) without emitting them.
 * Struct T carries "fields":[{"name","t":T}] (layout order); var T has "i";
 * ginst T has "args":[T...].
 * T = {"k":kind,"sig":winrt signature,...}; kinds: void prim string object
 * guid enum struct iface class delegate ginst array byref var unknown.
 */
#include <moonbit.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct { char *data; size_t len, cap; } RtBuf;
static void rb_putc(RtBuf *b, char c) {
  if (b->len + 2 > b->cap) {
    size_t nc = b->cap ? b->cap * 2 : 256;
    char *n = (char *)realloc(b->data, nc);
    if (!n) return;
    b->data = n; b->cap = nc;
  }
  b->data[b->len++] = c; b->data[b->len] = 0;
}
static void rb_puts(RtBuf *b, const char *s) { while (*s) rb_putc(b, *s++); }
static void rb_putj(RtBuf *b, const char *s) {
  rb_putc(b, '"');
  for (; *s; s++) {
    if (*s == '\\' || *s == '"') rb_putc(b, '\\');
    rb_putc(b, *s);
  }
  rb_putc(b, '"');
}
static void rb_putu(RtBuf *b, uint64_t v) { char t[32]; snprintf(t, sizeof t, "%llu", (unsigned long long)v); rb_puts(b, t); }
static void rb_puti(RtBuf *b, int64_t v) { char t[32]; snprintf(t, sizeof t, "%lld", (long long)v); rb_puts(b, t); }
static const char *rb_str(const RtBuf *b) { return b->data ? b->data : ""; }

static char *rt_from_mbt(moonbit_string_t s) {
  int32_t n = s ? (int32_t)Moonbit_array_length(s) : 0, i;
  char *out = (char *)malloc((size_t)n + 1);
  if (!out) return NULL;
  for (i = 0; i < n; i++) out[i] = (char)(s[i] < 0x80 ? s[i] : '?');
  out[n] = 0;
  return out;
}
static moonbit_string_t rt_to_mbt(const char *s, size_t n) {
  moonbit_string_t out = moonbit_make_string_raw((int32_t)n);
  size_t i;
  for (i = 0; i < n; i++) out[i] = (uint16_t)(unsigned char)s[i];
  return out;
}

/* ---------- tables ---------- */

enum {
  RT_Module = 0, RT_TypeRef = 1, RT_TypeDef = 2, RT_FieldPtr = 3, RT_Field = 4,
  RT_MethodPtr = 5, RT_MethodDef = 6, RT_ParamPtr = 7, RT_Param = 8,
  RT_InterfaceImpl = 9, RT_MemberRef = 10, RT_Constant = 11,
  RT_CustomAttribute = 12, RT_FieldMarshal = 13, RT_DeclSecurity = 14,
  RT_ClassLayout = 15, RT_FieldLayout = 16, RT_StandAloneSig = 17,
  RT_EventMap = 18, RT_EventPtr = 19, RT_Event = 20, RT_PropertyMap = 21,
  RT_PropertyPtr = 22, RT_Property = 23, RT_MethodSemantics = 24,
  RT_MethodImpl = 25, RT_ModuleRef = 26, RT_TypeSpec = 27, RT_ImplMap = 28,
  RT_FieldRVA = 29, RT_ENCLog = 30, RT_ENCMap = 31, RT_Assembly = 32,
  RT_AssemblyProcessor = 33, RT_AssemblyOS = 34, RT_AssemblyRef = 35,
  RT_AssemblyRefProcessor = 36, RT_AssemblyRefOS = 37, RT_File = 38,
  RT_ExportedType = 39, RT_ManifestResource = 40, RT_NestedClass = 41,
  RT_GenericParam = 42, RT_MethodSpec = 43, RT_GenericParamConstraint = 44
};

typedef struct {
  const uint8_t *data; size_t len;
  const uint8_t *strings; uint32_t strings_sz;
  const uint8_t *blob; uint32_t blob_sz;
  uint8_t heap_sizes;
  uint64_t valid;
  uint32_t rows[64];
  const uint8_t *tdata[64];
  uint32_t rsz[64];
  uint32_t S, G, B;
  uint32_t c_tdor, c_rscope, c_hca, c_catype, c_mrp, c_hconst;
  uint32_t i_field, i_method, i_param, i_typedef;
} Md;

static uint32_t r16(const uint8_t *p) { return p[0] | ((uint32_t)p[1] << 8); }
static uint32_t r32(const uint8_t *p) {
  return p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
}
static uint32_t rix(const uint8_t *p, uint32_t sz) { return sz == 4 ? r32(p) : r16(p); }
static uint32_t nrows(const Md *m, int t) { return ((m->valid >> t) & 1ull) ? m->rows[t] : 0; }
static uint32_t isz(const Md *m, int t) { return nrows(m, t) < (1u << 16) ? 2u : 4u; }
static uint32_t csz(const Md *m, const int *ts, int n, int bits) {
  uint32_t mx = 0; int i;
  for (i = 0; i < n; i++) { uint32_t r = ts[i] < 0 ? 0 : nrows(m, ts[i]); if (r > mx) mx = r; }
  return mx < (1u << (16 - bits)) ? 2u : 4u;
}

static const uint8_t *pe_rva(const uint8_t *d, size_t len, uint32_t rva) {
  uint32_t e, nsec, opt, i;
  const uint8_t *coff, *sec;
  if (len < 0x40) return NULL;
  e = r32(d + 0x3c);
  if ((size_t)e + 24 >= len) return NULL;
  coff = d + e;
  if (memcmp(coff, "PE\0\0", 4) != 0) return NULL;
  nsec = r16(coff + 6); opt = r16(coff + 20);
  sec = coff + 24 + opt;
  for (i = 0; i < nsec; i++) {
    const uint8_t *s = sec + (size_t)i * 40;
    uint32_t va = r32(s + 12), vsz = r32(s + 8), raw = r32(s + 20), rsz = r32(s + 16);
    uint32_t span = vsz > rsz ? vsz : rsz;
    if (rva >= va && rva < va + span) {
      uint32_t off = raw + (rva - va);
      if (off >= len) return NULL;
      return d + off;
    }
  }
  return NULL;
}

static int md_open(const uint8_t *d, size_t len, Md *m) {
  uint32_t e, magic, dd, cli_rva, meta_rva, ver_len, i, present = 0;
  const uint8_t *coff, *opt, *cli, *meta, *p, *t = NULL, *rc, *cur;
  uint16_t ns;
  memset(m, 0, sizeof *m);
  m->data = d; m->len = len;
  if (len < 0x40) return -1;
  e = r32(d + 0x3c);
  if ((size_t)e + 24 + 240 >= len) return -1;
  coff = d + e; opt = coff + 24;
  magic = r16(opt);
  dd = magic == 0x20b ? 112u : 96u;
  cli_rva = r32(opt + dd + 14 * 8);
  cli = pe_rva(d, len, cli_rva);
  if (!cli) return -1;
  meta_rva = r32(cli + 8);
  meta = pe_rva(d, len, meta_rva);
  if (!meta || r32(meta) != 0x424A5342) return -1;
  ver_len = r32(meta + 12);
  p = meta + 16 + ver_len + 2;
  ns = (uint16_t)r16(p); p += 2;
  for (i = 0; i < ns; i++) {
    uint32_t off = r32(p), sz = r32(p + 4);
    const char *name = (const char *)(p + 8);
    size_t nlen = (strlen(name) + 1 + 3) & ~(size_t)3;
    if (!strcmp(name, "#~") || !strcmp(name, "#-")) t = meta + off;
    else if (!strcmp(name, "#Strings")) { m->strings = meta + off; m->strings_sz = sz; }
    else if (!strcmp(name, "#Blob")) { m->blob = meta + off; m->blob_sz = sz; }
    p += 8 + nlen;
  }
  if (!t || !m->strings || !m->blob) return -1;
  m->heap_sizes = t[6];
  m->valid = (uint64_t)r32(t + 8) | ((uint64_t)r32(t + 12) << 32);
  rc = t + 24;
  for (i = 0; i < 64; i++)
    if ((m->valid >> i) & 1ull) m->rows[i] = r32(rc + (size_t)(present++) * 4);
  cur = rc + (size_t)present * 4;
  if (m->heap_sizes & 0x40) cur += 4; /* extra data */
  m->S = (m->heap_sizes & 1) ? 4u : 2u;
  m->G = (m->heap_sizes & 2) ? 4u : 2u;
  m->B = (m->heap_sizes & 4) ? 4u : 2u;
  {
    static const int tdor[] = {RT_TypeDef, RT_TypeRef, RT_TypeSpec};
    static const int rscope[] = {RT_Module, RT_ModuleRef, RT_AssemblyRef, RT_TypeRef};
    static const int hca[] = {RT_MethodDef, RT_Field, RT_TypeRef, RT_TypeDef, RT_Param,
      RT_InterfaceImpl, RT_MemberRef, RT_Module, RT_DeclSecurity, RT_Property, RT_Event,
      RT_StandAloneSig, RT_ModuleRef, RT_TypeSpec, RT_Assembly, RT_AssemblyRef, RT_File,
      RT_ExportedType, RT_ManifestResource, RT_GenericParam, RT_GenericParamConstraint,
      RT_MethodSpec};
    static const int catype[] = {-1, -1, RT_MethodDef, RT_MemberRef, -1};
    static const int mrp[] = {RT_TypeDef, RT_TypeRef, RT_ModuleRef, RT_MethodDef, RT_TypeSpec};
    static const int hconst[] = {RT_Field, RT_Param, RT_Property};
    static const int hfm[] = {RT_Field, RT_Param};
    static const int hds[] = {RT_TypeDef, RT_MethodDef, RT_Assembly};
    static const int hsem[] = {RT_Event, RT_Property};
    static const int mdor[] = {RT_MethodDef, RT_MemberRef};
    static const int mfwd[] = {RT_Field, RT_MethodDef};
    static const int impl[] = {RT_File, RT_AssemblyRef, RT_ExportedType};
    static const int tomd[] = {RT_TypeDef, RT_MethodDef};
    uint32_t S = m->S, G = m->G, B = m->B;
    uint32_t c_tdor = csz(m, tdor, 3, 2), c_rs = csz(m, rscope, 4, 2);
    uint32_t c_hca = csz(m, hca, 22, 5), c_cat = csz(m, catype, 5, 3);
    uint32_t c_mrp = csz(m, mrp, 5, 3), c_hc = csz(m, hconst, 3, 2);
    uint32_t c_hfm = csz(m, hfm, 2, 1), c_hds = csz(m, hds, 3, 2);
    uint32_t c_hsem = csz(m, hsem, 2, 1), c_mdor = csz(m, mdor, 2, 1);
    uint32_t c_mfwd = csz(m, mfwd, 2, 1), c_impl = csz(m, impl, 3, 2);
    uint32_t c_tomd = csz(m, tomd, 2, 1);
    m->c_tdor = c_tdor; m->c_rscope = c_rs; m->c_hca = c_hca; m->c_catype = c_cat;
    m->c_mrp = c_mrp; m->c_hconst = c_hc;
    m->i_field = isz(m, RT_Field); m->i_method = isz(m, RT_MethodDef);
    m->i_param = isz(m, RT_Param); m->i_typedef = isz(m, RT_TypeDef);
    m->rsz[RT_Module] = 2 + S + G * 3;
    m->rsz[RT_TypeRef] = c_rs + S * 2;
    m->rsz[RT_TypeDef] = 4 + S * 2 + c_tdor + m->i_field + m->i_method;
    m->rsz[RT_FieldPtr] = m->i_field;
    m->rsz[RT_Field] = 2 + S + B;
    m->rsz[RT_MethodPtr] = m->i_method;
    m->rsz[RT_MethodDef] = 4 + 2 + 2 + S + B + m->i_param;
    m->rsz[RT_ParamPtr] = m->i_param;
    m->rsz[RT_Param] = 2 + 2 + S;
    m->rsz[RT_InterfaceImpl] = m->i_typedef + c_tdor;
    m->rsz[RT_MemberRef] = c_mrp + S + B;
    m->rsz[RT_Constant] = 2 + c_hc + B;
    m->rsz[RT_CustomAttribute] = c_hca + c_cat + B;
    m->rsz[RT_FieldMarshal] = c_hfm + B;
    m->rsz[RT_DeclSecurity] = 2 + c_hds + B;
    m->rsz[RT_ClassLayout] = 2 + 4 + m->i_typedef;
    m->rsz[RT_FieldLayout] = 4 + m->i_field;
    m->rsz[RT_StandAloneSig] = B;
    m->rsz[RT_EventMap] = m->i_typedef + isz(m, RT_Event);
    m->rsz[RT_EventPtr] = isz(m, RT_Event);
    m->rsz[RT_Event] = 2 + S + c_tdor;
    m->rsz[RT_PropertyMap] = m->i_typedef + isz(m, RT_Property);
    m->rsz[RT_PropertyPtr] = isz(m, RT_Property);
    m->rsz[RT_Property] = 2 + S + B;
    m->rsz[RT_MethodSemantics] = 2 + m->i_method + c_hsem;
    m->rsz[RT_MethodImpl] = m->i_typedef + c_mdor * 2;
    m->rsz[RT_ModuleRef] = S;
    m->rsz[RT_TypeSpec] = B;
    m->rsz[RT_ImplMap] = 2 + c_mfwd + S + isz(m, RT_ModuleRef);
    m->rsz[RT_FieldRVA] = 4 + m->i_field;
    m->rsz[RT_ENCLog] = 8;
    m->rsz[RT_ENCMap] = 4;
    m->rsz[RT_Assembly] = 4 + 2 * 4 + 4 + B + S * 2;
    m->rsz[RT_AssemblyProcessor] = 4;
    m->rsz[RT_AssemblyOS] = 12;
    m->rsz[RT_AssemblyRef] = 2 * 4 + 4 + B + S * 2 + B;
    m->rsz[RT_AssemblyRefProcessor] = 4 + isz(m, RT_AssemblyRef);
    m->rsz[RT_AssemblyRefOS] = 12 + isz(m, RT_AssemblyRef);
    m->rsz[RT_File] = 4 + S + B;
    m->rsz[RT_ExportedType] = 8 + S * 2 + c_impl;
    m->rsz[RT_ManifestResource] = 8 + S + c_impl;
    m->rsz[RT_NestedClass] = m->i_typedef * 2;
    m->rsz[RT_GenericParam] = 4 + c_tomd + S;
    m->rsz[RT_MethodSpec] = c_mdor + B;
    m->rsz[RT_GenericParamConstraint] = isz(m, RT_GenericParam) + c_tdor;
  }
  for (i = 0; i < 64; i++) {
    if (!((m->valid >> i) & 1ull)) continue;
    if (m->rsz[i] == 0) return -2;
    m->tdata[i] = cur;
    cur += (size_t)m->rsz[i] * m->rows[i];
  }
  if ((size_t)(cur - d) > len) return -3;
  return 0;
}

static const uint8_t *row(const Md *m, int t, uint32_t idx1) {
  return m->tdata[t] + (size_t)(idx1 - 1) * m->rsz[t];
}
static const char *mstr(const Md *m, uint32_t idx) {
  if (!idx || idx >= m->strings_sz) return "";
  return (const char *)(m->strings + idx);
}
static const uint8_t *mblob(const Md *m, uint32_t idx, uint32_t *len) {
  const uint8_t *p;
  *len = 0;
  if (idx >= m->blob_sz) return NULL;
  p = m->blob + idx;
  if ((p[0] & 0x80) == 0) { *len = p[0]; return p + 1; }
  if ((p[0] & 0x40) == 0) { *len = ((p[0] & 0x3f) << 8) | p[1]; return p + 2; }
  *len = ((p[0] & 0x1f) << 24) | (p[1] << 16) | (p[2] << 8) | p[3];
  return p + 4;
}
static int dcu(const uint8_t **pp, const uint8_t *end, uint32_t *o) {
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

static uint32_t td_flags(const Md *m, uint32_t i) { return r32(row(m, RT_TypeDef, i)); }
static const char *td_name(const Md *m, uint32_t i) { return mstr(m, rix(row(m, RT_TypeDef, i) + 4, m->S)); }
static const char *td_ns(const Md *m, uint32_t i) { return mstr(m, rix(row(m, RT_TypeDef, i) + 4 + m->S, m->S)); }
static uint32_t td_extends(const Md *m, uint32_t i) { return rix(row(m, RT_TypeDef, i) + 4 + 2 * m->S, m->c_tdor); }
/* which 0: field list, 1: method list -> [s, e) */
static void td_range(const Md *m, uint32_t i, int which, uint32_t *s, uint32_t *e) {
  uint32_t off = 4 + 2 * m->S + m->c_tdor + (which ? m->i_field : 0);
  uint32_t sz = which ? m->i_method : m->i_field;
  uint32_t total = nrows(m, which ? RT_MethodDef : RT_Field);
  *s = rix(row(m, RT_TypeDef, i) + off, sz);
  *e = i < nrows(m, RT_TypeDef) ? rix(row(m, RT_TypeDef, i + 1) + off, sz) : total + 1;
}
static const char *tr_name(const Md *m, uint32_t i) { return mstr(m, rix(row(m, RT_TypeRef, i) + m->c_rscope, m->S)); }
static const char *tr_ns(const Md *m, uint32_t i) { return mstr(m, rix(row(m, RT_TypeRef, i) + m->c_rscope + m->S, m->S)); }

/* ---------- context ---------- */

typedef struct { uint32_t td; int kind; char *name; } AttrEnt; /* kind 0 activatable, 1 static */

typedef struct {
  Md m;
  uint32_t ntd;
  uint32_t *by_name;       /* TypeDef indices sorted by (ns, name) */
  uint8_t (*guid)[16];
  uint8_t *has_guid;
  uint8_t *impl_default;   /* per InterfaceImpl row (1-based) */
  char **overload;         /* per MethodDef row (1-based), malloc'd or NULL */
  uint32_t *method_owner;  /* per MethodDef row -> TypeDef */
  AttrEnt *attrs; uint32_t nattrs, cap_attrs;
  uint32_t *work; uint32_t nwork, cap_work;
  uint8_t *in_work;
  const char *ns;
  char **contract;         /* per TypeDef: [ContractVersion] contract name (malloc'd) or NULL */
  uint32_t *contract_ver;  /* per TypeDef: [ContractVersion] version (major << 16 | minor) */
} Ctx;

static int full_cmp(const Md *m, uint32_t a, const char *ns, const char *name) {
  int c = strcmp(td_ns(m, a), ns);
  return c ? c : strcmp(td_name(m, a), name);
}
static const Md *g_sort_md;
static int cmp_td(const void *x, const void *y) {
  uint32_t a = *(const uint32_t *)x, b = *(const uint32_t *)y;
  int r = full_cmp(g_sort_md, a, td_ns(g_sort_md, b), td_name(g_sort_md, b));
  return r ? r : (a < b ? -1 : a > b);
}
static uint32_t find_td(const Ctx *c, const char *ns, const char *name) {
  uint32_t lo = 0, hi = c->ntd;
  while (lo < hi) {
    uint32_t mid = (lo + hi) / 2;
    int r = full_cmp(&c->m, c->by_name[mid], ns, name);
    if (r == 0) {
      while (mid > 0 && full_cmp(&c->m, c->by_name[mid - 1], ns, name) == 0) mid--;
      return c->by_name[mid];
    }
    if (r < 0) lo = mid + 1; else hi = mid;
  }
  return 0;
}
static uint32_t find_full(const Ctx *c, const char *full) {
  const char *dot = strrchr(full, '.');
  char ns[512];
  size_t n;
  if (!dot) return 0;
  n = (size_t)(dot - full);
  if (n >= sizeof ns) return 0;
  memcpy(ns, full, n); ns[n] = 0;
  return find_td(c, ns, dot + 1);
}

/* TypeDefOrRef coded index -> TypeDef (0 if not in this winmd) + names. */
static uint32_t resolve_tdor(const Ctx *c, uint32_t coded, const char **ns, const char **name) {
  uint32_t tag = coded & 3u, idx = coded >> 2;
  *ns = ""; *name = "";
  if (tag == 0 && idx >= 1 && idx <= c->ntd) {
    *ns = td_ns(&c->m, idx); *name = td_name(&c->m, idx);
    return idx;
  }
  if (tag == 1 && idx >= 1 && idx <= nrows(&c->m, RT_TypeRef)) {
    *ns = tr_ns(&c->m, idx); *name = tr_name(&c->m, idx);
    return find_td(c, *ns, *name);
  }
  return 0;
}

enum { K_OTHER = 0, K_IFACE, K_CLASS, K_ENUM, K_STRUCT, K_DELEGATE, K_ATTR };
static int td_kind(const Ctx *c, uint32_t i) {
  const char *ns, *name;
  if (td_flags(&c->m, i) & 0x20u) return K_IFACE;
  resolve_tdor(c, td_extends(&c->m, i), &ns, &name);
  if (!strcmp(ns, "System")) {
    if (!strcmp(name, "Enum")) return K_ENUM;
    if (!strcmp(name, "ValueType")) return K_STRUCT;
    if (!strcmp(name, "MulticastDelegate")) return K_DELEGATE;
    if (!strcmp(name, "Attribute")) return K_ATTR;
  }
  return K_CLASS;
}
static const char *kind_name(int k) {
  switch (k) {
    case K_IFACE: return "interface"; case K_CLASS: return "class";
    case K_ENUM: return "enum"; case K_STRUCT: return "struct";
    case K_DELEGATE: return "delegate"; default: return "other";
  }
}

static void put_guid(RtBuf *b, const uint8_t *g) {
  char t[48];
  snprintf(t, sizeof t, "%08x-%04x-%04x-%02x%02x-%02x%02x%02x%02x%02x%02x",
           r32(g), r16(g + 4), r16(g + 6), g[8], g[9], g[10], g[11], g[12], g[13], g[14], g[15]);
  rb_puts(b, t);
}

static void work_push(Ctx *c, uint32_t td) {
  if (!td || c->in_work[td]) return;
  if (c->nwork == c->cap_work) {
    uint32_t nc = c->cap_work ? c->cap_work * 2 : 64;
    uint32_t *n = (uint32_t *)realloc(c->work, nc * sizeof(uint32_t));
    if (!n) return;
    c->work = n; c->cap_work = nc;
  }
  c->work[c->nwork++] = td;
  c->in_work[td] = 1;
}

/* InterfaceImpl row of a class's [Default] interface (0 if none). */
static uint32_t class_default_impl(const Ctx *c, uint32_t td) {
  uint32_t n = nrows(&c->m, RT_InterfaceImpl), i;
  for (i = 1; i <= n; i++) {
    const uint8_t *r = row(&c->m, RT_InterfaceImpl, i);
    if (rix(r, c->m.i_typedef) == td && c->impl_default[i]) return i;
  }
  return 0;
}
static uint32_t impl_iface(const Ctx *c, uint32_t impl_row) {
  return rix(row(&c->m, RT_InterfaceImpl, impl_row) + c->m.i_typedef, c->m.c_tdor);
}

/* Underlying enum element type (instance field value__). */
static uint8_t enum_et(const Ctx *c, uint32_t td) {
  uint32_t fs, fe, fi;
  td_range(&c->m, td, 0, &fs, &fe);
  for (fi = fs; fi < fe && fi <= nrows(&c->m, RT_Field); fi++) {
    const uint8_t *r = row(&c->m, RT_Field, fi);
    uint32_t len; const uint8_t *b;
    if (r16(r) & 0x10u) continue;
    b = mblob(&c->m, rix(r + 2 + c->m.S, c->m.B), &len);
    if (b && len >= 2 && b[0] == 0x06) return b[1];
  }
  return 0x08;
}

static const char *prim_sig(uint8_t et) {
  switch (et) {
    case 0x02: return "b1"; case 0x03: return "c2"; case 0x04: return "i1";
    case 0x05: return "u1"; case 0x06: return "i2"; case 0x07: return "u2";
    case 0x08: return "i4"; case 0x09: return "u4"; case 0x0a: return "i8";
    case 0x0b: return "u8"; case 0x0c: return "f4"; case 0x0d: return "f8";
    default: return NULL;
  }
}

static int type_sig(Ctx *c, const uint8_t **pp, const uint8_t *end, RtBuf *json, RtBuf *sig, int depth);

/* WinRT signature string of a non-generic named TypeDef. */
static void named_sig(Ctx *c, uint32_t td, RtBuf *sig, int depth) {
  int k = td_kind(c, td);
  const char *ns = td_ns(&c->m, td), *name = td_name(&c->m, td);
  if (k == K_ENUM) {
    rb_puts(sig, "enum("); rb_puts(sig, ns); rb_putc(sig, '.'); rb_puts(sig, name);
    rb_putc(sig, ';'); rb_puts(sig, enum_et(c, td) == 0x09 ? "u4" : "i4"); rb_putc(sig, ')');
  } else if (k == K_STRUCT) {
    uint32_t fs, fe, fi;
    rb_puts(sig, "struct("); rb_puts(sig, ns); rb_putc(sig, '.'); rb_puts(sig, name);
    td_range(&c->m, td, 0, &fs, &fe);
    for (fi = fs; fi < fe && fi <= nrows(&c->m, RT_Field); fi++) {
      const uint8_t *r = row(&c->m, RT_Field, fi);
      uint32_t len; const uint8_t *b;
      RtBuf j = {0}, s = {0};
      if (r16(r) & 0x10u) continue;
      b = mblob(&c->m, rix(r + 2 + c->m.S, c->m.B), &len);
      if (b && len >= 2 && b[0] == 0x06 && depth < 8) {
        const uint8_t *q = b + 1;
        type_sig(c, &q, b + len, &j, &s, depth + 1);
      }
      rb_putc(sig, ';'); rb_puts(sig, rb_str(&s));
      free(j.data); free(s.data);
    }
    rb_putc(sig, ')');
  } else if (k == K_DELEGATE) {
    rb_puts(sig, "delegate({"); put_guid(sig, c->guid[td]); rb_puts(sig, "})");
  } else if (k == K_IFACE) {
    rb_putc(sig, '{'); put_guid(sig, c->guid[td]); rb_putc(sig, '}');
  } else if (k == K_CLASS) {
    uint32_t di = class_default_impl(c, td);
    rb_puts(sig, "rc("); rb_puts(sig, ns); rb_putc(sig, '.'); rb_puts(sig, name); rb_putc(sig, ';');
    if (di) {
      uint32_t coded = impl_iface(c, di);
      const char *ins, *iname;
      uint32_t itd = resolve_tdor(c, coded, &ins, &iname);
      if (itd) { rb_putc(sig, '{'); put_guid(sig, c->guid[itd]); rb_putc(sig, '}'); }
      else if ((coded & 3u) == 2u && (coded >> 2) >= 1 && (coded >> 2) <= nrows(&c->m, RT_TypeSpec)) {
        uint32_t len;
        const uint8_t *b = mblob(&c->m, rix(row(&c->m, RT_TypeSpec, coded >> 2), c->m.B), &len);
        const uint8_t *q = b;
        RtBuf j = {0};
        if (b && depth < 8) type_sig(c, &q, b + len, &j, sig, depth + 1);
        free(j.data);
      }
    }
    rb_putc(sig, ')');
  } else {
    rb_putc(sig, '?');
  }
}

static void put_full(RtBuf *b, const char *ns, const char *name) {
  rb_putc(b, '"'); rb_puts(b, ns); rb_putc(b, '.'); rb_puts(b, name); rb_putc(b, '"');
}

static void put_named_json(Ctx *c, uint32_t td, const char *ns, const char *name, RtBuf *json, RtBuf *sig, int depth) {
  int k;
  RtBuf s = {0};
  if (!strcmp(ns, "System") && !strcmp(name, "Guid")) {
    rb_puts(json, "{\"k\":\"guid\",\"sig\":\"g16\"}"); rb_puts(sig, "g16"); return;
  }
  if (!td) {
    rb_puts(json, "{\"k\":\"unknown\",\"n\":"); put_full(json, ns, name);
    rb_puts(json, ",\"sig\":\"?\"}"); rb_putc(sig, '?');
    return;
  }
  k = td_kind(c, td);
  named_sig(c, td, &s, depth);
  rb_puts(sig, rb_str(&s));
  rb_puts(json, "{\"k\":");
  switch (k) {
    case K_ENUM: rb_puts(json, "\"enum\""); break;
    case K_STRUCT: rb_puts(json, "\"struct\""); break;
    case K_DELEGATE: rb_puts(json, "\"delegate\""); break;
    case K_IFACE: rb_puts(json, "\"iface\""); break;
    case K_CLASS: rb_puts(json, "\"class\""); break;
    default: rb_puts(json, "\"unknown\""); break;
  }
  rb_puts(json, ",\"n\":"); put_full(json, ns, name);
  rb_puts(json, ",\"sig\":"); rb_putj(json, rb_str(&s));
  free(s.data);
  if (k == K_ENUM) {
    rb_puts(json, enum_et(c, td) == 0x09 ? ",\"u\":\"u4\"" : ",\"u\":\"i4\"");
    if (!strcmp(ns, c->ns)) work_push(c, td);
  } else if (k == K_STRUCT) {
    /* single primitive instance field => ABI-identical to that scalar */
    uint32_t fs, fe, fi, nf = 0; uint8_t et = 0;
    td_range(&c->m, td, 0, &fs, &fe);
    for (fi = fs; fi < fe && fi <= nrows(&c->m, RT_Field); fi++) {
      const uint8_t *r = row(&c->m, RT_Field, fi);
      uint32_t len; const uint8_t *b;
      if (r16(r) & 0x10u) continue;
      nf++;
      b = mblob(&c->m, rix(r + 2 + c->m.S, c->m.B), &len);
      et = (b && len >= 2 && b[0] == 0x06) ? b[1] : 0;
    }
    if (nf == 1 && prim_sig(et)) { rb_puts(json, ",\"scalar\":\""); rb_puts(json, prim_sig(et)); rb_putc(json, '"'); }
    /* instance fields in layout (declaration) order */
    rb_puts(json, ",\"fields\":[");
    nf = 0;
    for (fi = fs; fi < fe && fi <= nrows(&c->m, RT_Field); fi++) {
      const uint8_t *r = row(&c->m, RT_Field, fi);
      uint32_t len; const uint8_t *b;
      RtBuf fj = {0}, fsg = {0};
      if (r16(r) & 0x10u) continue;
      b = mblob(&c->m, rix(r + 2 + c->m.S, c->m.B), &len);
      if (nf++) rb_putc(json, ',');
      rb_puts(json, "{\"name\":"); rb_putj(json, mstr(&c->m, rix(r + 2, c->m.S)));
      rb_puts(json, ",\"t\":");
      if (b && len >= 2 && b[0] == 0x06 && depth < 8) {
        const uint8_t *q = b + 1;
        type_sig(c, &q, b + len, &fj, &fsg, depth + 1);
      }
      rb_puts(json, fj.data ? fj.data : "{\"k\":\"unknown\",\"sig\":\"?\"}");
      rb_putc(json, '}');
      free(fj.data); free(fsg.data);
    }
    rb_putc(json, ']');
  } else if (k == K_CLASS) {
    uint32_t di = class_default_impl(c, td);
    if (di) {
      const char *ins, *iname;
      if (resolve_tdor(c, impl_iface(c, di), &ins, &iname)) {
        rb_puts(json, ",\"default\":"); put_full(json, ins, iname);
      }
    }
  }
  if ((k == K_IFACE || k == K_DELEGATE) && c->has_guid[td]) {
    rb_puts(json, ",\"guid\":\""); put_guid(json, c->guid[td]); rb_putc(json, '"');
  }
  if (k == K_IFACE) {
    uint32_t htd = 0;
    if (!strcmp(ns, "Windows.Foundation") && !strcmp(name, "IAsyncAction"))
      htd = find_td(c, ns, "AsyncActionCompletedHandler");
    if (htd && c->has_guid[htd]) { rb_puts(json, ",\"handler_guid\":\""); put_guid(json, c->guid[htd]); rb_putc(json, '"'); }
  }
  rb_putc(json, '}');
}

/* Completion-handler generic for a generic async interface (by metadata name). */
static uint32_t async_handler_td(const Ctx *c, const char *ns, const char *name) {
  static const char *pairs[][2] = {
    {"IAsyncOperation\x60" "1", "AsyncOperationCompletedHandler\x60" "1"},
    {"IAsyncOperationWithProgress\x60" "2", "AsyncOperationWithProgressCompletedHandler\x60" "2"},
    {"IAsyncActionWithProgress\x60" "1", "AsyncActionWithProgressCompletedHandler\x60" "1"},
  };
  int i;
  if (strcmp(ns, "Windows.Foundation")) return 0;
  for (i = 0; i < 3; i++)
    if (!strcmp(name, pairs[i][0])) return find_td(c, ns, pairs[i][1]);
  return 0;
}

static int type_sig(Ctx *c, const uint8_t **pp, const uint8_t *end, RtBuf *json, RtBuf *sig, int depth) {
  uint8_t et;
  const char *ps;
  if (*pp >= end || depth > 16) return -1;
  et = *(*pp)++;
  while (et == 0x1f || et == 0x20) { /* custom modifiers (IsConst, ...) */
    uint32_t tok;
    if (dcu(pp, end, &tok)) return -1;
    if (*pp >= end) return -1;
    et = *(*pp)++;
  }
  if (et == 0x01) { rb_puts(json, "{\"k\":\"void\",\"sig\":\"\"}"); return 0; }
  if ((ps = prim_sig(et)) != NULL) {
    rb_puts(json, "{\"k\":\"prim\",\"t\":\""); rb_puts(json, ps);
    rb_puts(json, "\",\"sig\":\""); rb_puts(json, ps); rb_puts(json, "\"}");
    rb_puts(sig, ps); return 0;
  }
  if (et == 0x0e) { rb_puts(json, "{\"k\":\"string\",\"sig\":\"string\"}"); rb_puts(sig, "string"); return 0; }
  if (et == 0x1c) {
    rb_puts(json, "{\"k\":\"object\",\"sig\":\"cinterface(IInspectable)\"}");
    rb_puts(sig, "cinterface(IInspectable)"); return 0;
  }
  if (et == 0x10 || et == 0x1d || et == 0x0f) {
    RtBuf s = {0};
    int r;
    rb_puts(json, et == 0x10 ? "{\"k\":\"byref\",\"t\":" : et == 0x1d ? "{\"k\":\"array\",\"t\":" : "{\"k\":\"ptr\",\"t\":");
    r = type_sig(c, pp, end, json, &s, depth + 1);
    rb_puts(sig, et == 0x10 ? rb_str(&s) : "?");
    free(s.data);
    if (r) return r;
    rb_puts(json, ",\"sig\":\"?\"}");
    return 0;
  }
  if (et == 0x13 || et == 0x1e) {
    uint32_t n;
    if (dcu(pp, end, &n)) return -1;
    rb_puts(json, "{\"k\":\"var\",\"i\":"); rb_putu(json, n); rb_puts(json, ",\"sig\":\"?\"}");
    rb_putc(sig, '?'); return 0;
  }
  if (et == 0x11 || et == 0x12) {
    uint32_t coded, td; const char *ns, *name;
    if (dcu(pp, end, &coded)) return -1;
    td = resolve_tdor(c, coded, &ns, &name);
    put_named_json(c, td, ns, name, json, sig, depth);
    return 0;
  }
  if (et == 0x15) {
    uint32_t coded, n, i, td, htd; const char *ns, *name;
    RtBuf args = {0}, s = {0}, argsigs = {0};
    int bad = 0;
    if (*pp >= end) return -1;
    (*pp)++; /* CLASS / VALUETYPE */
    if (dcu(pp, end, &coded) || dcu(pp, end, &n)) return -1;
    td = resolve_tdor(c, coded, &ns, &name);
    rb_puts(&s, "pinterface({");
    if (td && c->has_guid[td]) put_guid(&s, c->guid[td]); else rb_putc(&s, '?');
    rb_putc(&s, '}');
    for (i = 0; i < n && !bad; i++) {
      RtBuf as = {0};
      if (i) { rb_putc(&args, ','); rb_putc(&argsigs, ','); }
      if (type_sig(c, pp, end, &args, &as, depth + 1)) bad = 1;
      rb_putc(&s, ';'); rb_puts(&s, rb_str(&as));
      rb_putj(&argsigs, rb_str(&as));
      free(as.data);
    }
    rb_putc(&s, ')');
    rb_puts(sig, rb_str(&s));
    rb_puts(json, "{\"k\":\"ginst\",\"n\":"); put_full(json, ns, name);
    rb_puts(json, ",\"guid\":\"");
    if (td && c->has_guid[td]) put_guid(json, c->guid[td]);
    rb_puts(json, "\",\"args\":["); rb_puts(json, rb_str(&args));
    rb_puts(json, "],\"argsigs\":["); rb_puts(json, rb_str(&argsigs));
    rb_puts(json, "],\"sig\":"); rb_putj(json, rb_str(&s));
    htd = async_handler_td(c, ns, name);
    if (htd && c->has_guid[htd]) { rb_puts(json, ",\"handler_guid\":\""); put_guid(json, c->guid[htd]); rb_putc(json, '"'); }
    rb_putc(json, '}');
    free(args.data); free(s.data); free(argsigs.data);
    return bad ? -1 : 0;
  }
  rb_puts(json, "{\"k\":\"unknown\",\"et\":"); rb_putu(json, et); rb_puts(json, ",\"sig\":\"?\"}");
  rb_putc(sig, '?');
  return -1;
}

/* ---------- custom attributes ---------- */

/* attribute ctor -> attribute type name + ctor signature blob */
static int ca_ctor(const Ctx *c, uint32_t catype, const char **ns, const char **name,
                   const uint8_t **sig, uint32_t *sig_len) {
  uint32_t tag = catype & 7u, idx = catype >> 3;
  *ns = ""; *name = ""; *sig = NULL; *sig_len = 0;
  if (tag == 2 && idx >= 1 && idx <= nrows(&c->m, RT_MethodDef)) {
    uint32_t td = c->method_owner[idx];
    const uint8_t *r = row(&c->m, RT_MethodDef, idx);
    if (td) { *ns = td_ns(&c->m, td); *name = td_name(&c->m, td); }
    *sig = mblob(&c->m, rix(r + 8 + c->m.S, c->m.B), sig_len);
    return 0;
  }
  if (tag == 3 && idx >= 1 && idx <= nrows(&c->m, RT_MemberRef)) {
    const uint8_t *r = row(&c->m, RT_MemberRef, idx);
    uint32_t cls = rix(r, c->m.c_mrp), ctag = cls & 7u, cidx = cls >> 3;
    if (ctag == 0 && cidx >= 1 && cidx <= c->ntd) { *ns = td_ns(&c->m, cidx); *name = td_name(&c->m, cidx); }
    else if (ctag == 1 && cidx >= 1 && cidx <= nrows(&c->m, RT_TypeRef)) { *ns = tr_ns(&c->m, cidx); *name = tr_name(&c->m, cidx); }
    *sig = mblob(&c->m, rix(r + c->m.c_mrp + c->m.S, c->m.B), sig_len);
    return 0;
  }
  return -1;
}

static char *ser_string(const uint8_t **pp, const uint8_t *end) {
  uint32_t n;
  char *s, *comma;
  if (*pp >= end) return NULL;
  if (**pp == 0xff) { (*pp)++; return NULL; }
  if (dcu(pp, end, &n) || *pp + n > end) return NULL;
  s = (char *)malloc(n + 1);
  if (!s) return NULL;
  memcpy(s, *pp, n); s[n] = 0;
  *pp += n;
  comma = strchr(s, ',');
  if (comma) *comma = 0; /* drop assembly qualification */
  return s;
}

/* Decode fixed ctor args; return the first System.Type argument (or the first
 * string argument when want_string), malloc'd; NULL if none. */
static char *ca_first_arg(const Ctx *c, const uint8_t *sig, uint32_t sig_len,
                          const uint8_t *val, uint32_t val_len, int want_string) {
  const uint8_t *sp = sig, *se = sig + sig_len, *vp = val, *ve = val + val_len;
  uint32_t n, i;
  char *found = NULL;
  if (!sig || !val || val_len < 2 || val[0] != 1 || val[1] != 0) return NULL;
  vp += 2;
  if (sp >= se) return NULL;
  sp++; /* calling convention */
  if (dcu(&sp, se, &n)) return NULL;
  if (sp >= se) return NULL;
  sp++; /* return type: void */
  for (i = 0; i < n && sp < se; i++) {
    uint8_t et = *sp++;
    if (et == 0x12 || et == 0x11) {
      uint32_t coded; const char *ns, *name;
      if (dcu(&sp, se, &coded)) break;
      resolve_tdor(c, coded, &ns, &name);
      if (et == 0x12 && !strcmp(ns, "System") && !strcmp(name, "Type")) {
        char *s = ser_string(&vp, ve);
        if (!want_string && !found && s) { found = s; s = NULL; }
        free(s);
      } else {
        vp += 4; /* enum (Platform, ...): int32 */
      }
    } else if (et == 0x0e) {
      char *s = ser_string(&vp, ve);
      if (want_string && !found && s) { found = s; s = NULL; }
      free(s);
    } else if (et == 0x02 || et == 0x04 || et == 0x05) vp += 1;
    else if (et == 0x06 || et == 0x07) vp += 2;
    else if (et == 0x08 || et == 0x09) vp += 4;
    else if (et == 0x0a || et == 0x0b) vp += 8;
    else break;
    if (vp > ve) break;
  }
  return found;
}

/* [ContractVersion(typeof(C) | "C", UInt32 version)]: contract name
 * (malloc'd, NULL for the (UInt32) form on contract types) + version. */
static int ca_contract(const Ctx *c, const uint8_t *sig, uint32_t sig_len,
                       const uint8_t *val, uint32_t val_len, char **name, uint32_t *ver) {
  const uint8_t *sp = sig, *se = sig + sig_len, *vp = val, *ve = val + val_len;
  uint32_t n, i;
  int got_ver = 0;
  *name = NULL; *ver = 0;
  if (!sig || !val || val_len < 2 || val[0] != 1 || val[1] != 0) return -1;
  vp += 2;
  if (sp >= se) return -1;
  sp++;
  if (dcu(&sp, se, &n)) return -1;
  if (sp >= se) return -1;
  sp++;
  for (i = 0; i < n && sp < se; i++) {
    uint8_t et = *sp++;
    if (et == 0x12 || et == 0x11) {
      uint32_t coded; const char *ns, *tn;
      if (dcu(&sp, se, &coded)) break;
      resolve_tdor(c, coded, &ns, &tn);
      if (et == 0x12 && !strcmp(ns, "System") && !strcmp(tn, "Type")) {
        char *s = ser_string(&vp, ve);
        if (!*name) *name = s; else free(s);
      } else {
        vp += 4;
      }
    } else if (et == 0x0e) {
      char *s = ser_string(&vp, ve);
      if (!*name) *name = s; else free(s);
    } else if (et == 0x09 || et == 0x08) {
      if (vp + 4 > ve) break;
      if (!got_ver) { *ver = r32(vp); got_ver = 1; }
      vp += 4;
    } else if (et == 0x02 || et == 0x04 || et == 0x05) vp += 1;
    else if (et == 0x06 || et == 0x07) vp += 2;
    else if (et == 0x0a || et == 0x0b) vp += 8;
    else break;
    if (vp > ve) break;
  }
  return got_ver ? 0 : -1;
}

static void attrs_push(Ctx *c, uint32_t td, int kind, char *name) {
  if (!name) return;
  if (c->nattrs == c->cap_attrs) {
    uint32_t nc = c->cap_attrs ? c->cap_attrs * 2 : 256;
    AttrEnt *n = (AttrEnt *)realloc(c->attrs, nc * sizeof(AttrEnt));
    if (!n) { free(name); return; }
    c->attrs = n; c->cap_attrs = nc;
  }
  c->attrs[c->nattrs].td = td; c->attrs[c->nattrs].kind = kind; c->attrs[c->nattrs].name = name;
  c->nattrs++;
}

static char *dup_str(const char *s) {
  size_t n = strlen(s);
  char *d = (char *)malloc(n + 1);
  if (d) memcpy(d, s, n + 1);
  return d;
}

static void scan_attrs(Ctx *c) {
  uint32_t n = nrows(&c->m, RT_CustomAttribute), i;
  for (i = 1; i <= n; i++) {
    const uint8_t *r = row(&c->m, RT_CustomAttribute, i);
    uint32_t parent = rix(r, c->m.c_hca), ptag = parent & 0x1fu, pidx = parent >> 5;
    uint32_t catype = rix(r + c->m.c_hca, c->m.c_catype);
    uint32_t vlen = 0, slen = 0;
    const uint8_t *val = mblob(&c->m, rix(r + c->m.c_hca + c->m.c_catype, c->m.B), &vlen);
    const char *ns, *name; const uint8_t *sig;
    if (ptag != 3 && ptag != 5 && ptag != 0) continue;
    if (ca_ctor(c, catype, &ns, &name, &sig, &slen)) continue;
    if (strcmp(ns, "Windows.Foundation.Metadata")) continue;
    if (ptag == 3 && pidx >= 1 && pidx <= c->ntd) {
      if (!strcmp(name, "GuidAttribute")) {
        if (val && vlen >= 18 && val[0] == 1 && val[1] == 0) {
          memcpy(c->guid[pidx], val + 2, 16);
          c->has_guid[pidx] = 1;
        }
      } else if (!strcmp(name, "ActivatableAttribute")) {
        char *f = ca_first_arg(c, sig, slen, val, vlen, 0);
        attrs_push(c, pidx, 0, f ? f : dup_str(""));
      } else if (!strcmp(name, "StaticAttribute")) {
        attrs_push(c, pidx, 1, ca_first_arg(c, sig, slen, val, vlen, 0));
      } else if (!strcmp(name, "ContractVersionAttribute") && !c->contract[pidx]) {
        char *cn = NULL; uint32_t cv = 0;
        if (ca_contract(c, sig, slen, val, vlen, &cn, &cv) == 0 && cn) {
          c->contract[pidx] = cn;
          c->contract_ver[pidx] = cv;
        } else {
          free(cn);
        }
      }
    } else if (ptag == 5 && pidx >= 1 && pidx <= nrows(&c->m, RT_InterfaceImpl)) {
      if (!strcmp(name, "DefaultAttribute")) c->impl_default[pidx] = 1;
    } else if (ptag == 0 && pidx >= 1 && pidx <= nrows(&c->m, RT_MethodDef)) {
      if (!strcmp(name, "OverloadAttribute")) {
        char *s = ca_first_arg(c, sig, slen, val, vlen, 1);
        if (s) { free(c->overload[pidx]); c->overload[pidx] = s; }
      }
    }
  }
}

/* ---------- emit ---------- */

static const char *param_name(const Ctx *c, uint32_t ps, uint32_t pe, uint32_t seq, uint32_t *flags) {
  uint32_t pi;
  *flags = 0;
  for (pi = ps; pi < pe && pi <= nrows(&c->m, RT_Param); pi++) {
    const uint8_t *r = row(&c->m, RT_Param, pi);
    if (r16(r + 2) == seq) { *flags = r16(r); return mstr(&c->m, rix(r + 4, c->m.S)); }
  }
  return "";
}

static void emit_methods(Ctx *c, uint32_t td, RtBuf *o) {
  uint32_t ms, me, mi, nm = nrows(&c->m, RT_MethodDef);
  uint32_t poff = 8 + c->m.S + c->m.B;
  int first = 1;
  td_range(&c->m, td, 1, &ms, &me);
  rb_puts(o, ",\"methods\":[");
  for (mi = ms; mi < me && mi <= nm; mi++) {
    const uint8_t *r = row(&c->m, RT_MethodDef, mi);
    uint32_t flags = r16(r + 6);
    const char *name = mstr(&c->m, rix(r + 8, c->m.S));
    uint32_t slen; const uint8_t *sig = mblob(&c->m, rix(r + 8 + c->m.S, c->m.B), &slen);
    uint32_t ps = rix(r + poff, c->m.i_param);
    uint32_t pe = mi < nm ? rix(row(&c->m, RT_MethodDef, mi + 1) + poff, c->m.i_param)
                          : nrows(&c->m, RT_Param) + 1;
    const uint8_t *sp = sig, *se = sig + slen;
    uint32_t np = 0, k, pf;
    RtBuf rj = {0}, rs = {0};
    int bad = 0;
    if (!first) rb_putc(o, ',');
    first = 0;
    rb_puts(o, "{\"name\":"); rb_putj(o, c->overload[mi] ? c->overload[mi] : name);
    rb_puts(o, ",\"abi\":"); rb_putj(o, name);
    rb_puts(o, ",\"special\":"); rb_puts(o, (flags & 0x0800u) ? "1" : "0");
    rb_puts(o, ",\"slot\":"); rb_putu(o, 6u + (mi - ms));
    rb_puts(o, ",\"params\":[");
    if (!sig || slen == 0) bad = 1;
    else {
      uint8_t cc = *sp++;
      if (cc & 0x10) { uint32_t gc; if (dcu(&sp, se, &gc)) bad = 1; }
      if (!bad && dcu(&sp, se, &np)) bad = 1;
      if (!bad) bad = type_sig(c, &sp, se, &rj, &rs, 0);
    }
    for (k = 1; k <= np; k++) {
      RtBuf pj = {0}, psg = {0};
      const char *pn = param_name(c, ps, pe, k, &pf);
      if (!bad) bad = type_sig(c, &sp, se, &pj, &psg, 0);
      if (k > 1) rb_putc(o, ',');
      rb_puts(o, "{\"name\":"); rb_putj(o, pn);
      rb_puts(o, ",\"in\":"); rb_puts(o, (pf & 1u) ? "1" : "0");
      rb_puts(o, ",\"out\":"); rb_puts(o, (pf & 2u) ? "1" : "0");
      rb_puts(o, ",\"t\":"); rb_puts(o, pj.data ? pj.data : "{\"k\":\"unknown\",\"sig\":\"?\"}");
      rb_putc(o, '}');
      free(pj.data); free(psg.data);
    }
    rb_puts(o, "],\"ret\":"); rb_puts(o, rj.data ? rj.data : "{\"k\":\"unknown\",\"sig\":\"?\"}");
    free(rj.data); free(rs.data);
    rb_putc(o, '}');
  }
  rb_putc(o, ']');
}

static void emit_type(Ctx *c, uint32_t td, RtBuf *o) {
  int k = td_kind(c, td);
  const char *ns = td_ns(&c->m, td), *name = td_name(&c->m, td);
  rb_puts(o, "{\"kind\":\""); rb_puts(o, kind_name(k));
  rb_puts(o, "\",\"ns\":"); rb_putj(o, ns);
  rb_puts(o, ",\"name\":"); rb_putj(o, name);
  rb_puts(o, ",\"guid\":\"");
  if (c->has_guid[td]) put_guid(o, c->guid[td]);
  rb_putc(o, '"');
  if (c->contract[td]) {
    rb_puts(o, ",\"contract\":"); rb_putj(o, c->contract[td]);
    rb_puts(o, ",\"contract_ver\":"); rb_putu(o, c->contract_ver[td]);
  }
  if (k == K_IFACE || k == K_DELEGATE) {
    uint32_t htd = k == K_IFACE ? async_handler_td(c, ns, name) : 0;
    rb_puts(o, ",\"generic\":"); rb_puts(o, strchr(name, '\x60') ? "1" : "0");
    if (htd && c->has_guid[htd]) { rb_puts(o, ",\"handler_guid\":\""); put_guid(o, c->guid[htd]); rb_putc(o, '"'); }
    emit_methods(c, td, o);
  } else if (k == K_ENUM) {
    uint32_t fs, fe, fi, nconst = nrows(&c->m, RT_Constant);
    int first = 1;
    rb_puts(o, enum_et(c, td) == 0x09 ? ",\"u\":\"u4\"" : ",\"u\":\"i4\"");
    rb_puts(o, ",\"values\":[");
    td_range(&c->m, td, 0, &fs, &fe);
    for (fi = fs; fi < fe && fi <= nrows(&c->m, RT_Field); fi++) {
      const uint8_t *r = row(&c->m, RT_Field, fi);
      uint32_t ci;
      if (!(r16(r) & 0x10u)) continue; /* literals are static */
      for (ci = 1; ci <= nconst; ci++) {
        const uint8_t *cr = row(&c->m, RT_Constant, ci);
        uint32_t parent = rix(cr + 2, c->m.c_hconst);
        if ((parent & 3u) == 0 && (parent >> 2) == fi) {
          uint32_t vl;
          const uint8_t *v = mblob(&c->m, rix(cr + 2 + c->m.c_hconst, c->m.B), &vl);
          int64_t val = 0;
          if (v && vl >= 4) val = cr[0] == 0x09 ? (int64_t)r32(v) : (int64_t)(int32_t)r32(v);
          if (!first) rb_putc(o, ',');
          first = 0;
          rb_puts(o, "{\"name\":"); rb_putj(o, mstr(&c->m, rix(r + 2, c->m.S)));
          rb_puts(o, ",\"value\":"); rb_puti(o, val); rb_putc(o, '}');
          break;
        }
      }
    }
    rb_putc(o, ']');
  } else if (k == K_CLASS) {
    uint32_t di = class_default_impl(c, td), i;
    int first = 1;
    RtBuf s = {0};
    if (di) {
      const char *ins, *iname;
      uint32_t itd = resolve_tdor(c, impl_iface(c, di), &ins, &iname);
      if (itd) {
        rb_puts(o, ",\"default\":"); put_full(o, ins, iname);
        rb_puts(o, ",\"default_guid\":\""); put_guid(o, c->guid[itd]); rb_putc(o, '"');
      }
    }
    named_sig(c, td, &s, 0);
    rb_puts(o, ",\"sig\":"); rb_putj(o, rb_str(&s));
    free(s.data);
    rb_puts(o, ",\"activatable\":[");
    for (i = 0; i < c->nattrs; i++) {
      if (c->attrs[i].td != td || c->attrs[i].kind != 0) continue;
      if (!first) rb_putc(o, ',');
      first = 0;
      rb_putj(o, c->attrs[i].name);
    }
    rb_puts(o, "],\"statics\":[");
    first = 1;
    for (i = 0; i < c->nattrs; i++) {
      if (c->attrs[i].td != td || c->attrs[i].kind != 1) continue;
      if (!first) rb_putc(o, ',');
      first = 0;
      rb_putj(o, c->attrs[i].name);
    }
    rb_putc(o, ']');
  }
  rb_putc(o, '}');
}

/* Pull in a class's default / factory / statics interfaces. */
static void expand_class(Ctx *c, uint32_t td) {
  uint32_t di = class_default_impl(c, td), i;
  if (di) {
    const char *ins, *iname;
    work_push(c, resolve_tdor(c, impl_iface(c, di), &ins, &iname));
  }
  for (i = 0; i < c->nattrs; i++)
    if (c->attrs[i].td == td && c->attrs[i].name[0]) work_push(c, find_full(c, c->attrs[i].name));
}

typedef struct {
  char *path;
  uint8_t *data;
  Ctx c;
  uint32_t nm;
  int ready;
} RtCache;

static RtCache g_rt_cache;

static void rt_cache_clear(void) {
  uint32_t i;
  if (!g_rt_cache.ready) return;
  for (i = 0; i < g_rt_cache.c.nattrs; i++) free(g_rt_cache.c.attrs[i].name);
  if (g_rt_cache.c.overload)
    for (i = 0; i <= g_rt_cache.nm; i++) free(g_rt_cache.c.overload[i]);
  if (g_rt_cache.c.contract)
    for (i = 0; i <= g_rt_cache.c.ntd; i++) free(g_rt_cache.c.contract[i]);
  free(g_rt_cache.c.contract);
  free(g_rt_cache.c.contract_ver);
  free(g_rt_cache.c.attrs);
  free(g_rt_cache.c.overload);
  free(g_rt_cache.c.method_owner);
  free(g_rt_cache.c.by_name);
  free(g_rt_cache.c.guid);
  free(g_rt_cache.c.has_guid);
  free(g_rt_cache.c.in_work);
  free(g_rt_cache.c.impl_default);
  free(g_rt_cache.c.work);
  free(g_rt_cache.data);
  free(g_rt_cache.path);
  memset(&g_rt_cache, 0, sizeof g_rt_cache);
}

static Ctx *rt_cache_get(const char *path) {
  FILE *f;
  long n;
  uint8_t *data;
  uint32_t i, nm;
  if (g_rt_cache.ready && g_rt_cache.path && strcmp(g_rt_cache.path, path) == 0) {
    memset(g_rt_cache.c.in_work, 0, g_rt_cache.c.ntd + 1);
    g_rt_cache.c.nwork = 0;
    return &g_rt_cache.c;
  }
  rt_cache_clear();
  f = fopen(path, "rb");
  if (!f) return NULL;
  fseek(f, 0, SEEK_END); n = ftell(f); rewind(f);
  if (n <= 0) { fclose(f); return NULL; }
  data = (uint8_t *)malloc((size_t)n);
  if (!data || fread(data, 1, (size_t)n, f) != (size_t)n) { fclose(f); free(data); return NULL; }
  fclose(f);
  memset(&g_rt_cache, 0, sizeof g_rt_cache);
  if (md_open(data, (size_t)n, &g_rt_cache.c.m) != 0) { free(data); return NULL; }
  g_rt_cache.path = strdup(path);
  g_rt_cache.data = data;
  g_rt_cache.c.ntd = nrows(&g_rt_cache.c.m, RT_TypeDef);
  nm = nrows(&g_rt_cache.c.m, RT_MethodDef);
  g_rt_cache.nm = nm;
  g_rt_cache.c.by_name = (uint32_t *)malloc((g_rt_cache.c.ntd + 1) * sizeof(uint32_t));
  g_rt_cache.c.guid = (uint8_t (*)[16])calloc(g_rt_cache.c.ntd + 1, 16);
  g_rt_cache.c.has_guid = (uint8_t *)calloc(g_rt_cache.c.ntd + 1, 1);
  g_rt_cache.c.in_work = (uint8_t *)calloc(g_rt_cache.c.ntd + 1, 1);
  g_rt_cache.c.impl_default = (uint8_t *)calloc(nrows(&g_rt_cache.c.m, RT_InterfaceImpl) + 1, 1);
  g_rt_cache.c.overload = (char **)calloc(nm + 1, sizeof(char *));
  g_rt_cache.c.method_owner = (uint32_t *)calloc(nm + 1, sizeof(uint32_t));
  g_rt_cache.c.contract = (char **)calloc(g_rt_cache.c.ntd + 1, sizeof(char *));
  g_rt_cache.c.contract_ver = (uint32_t *)calloc(g_rt_cache.c.ntd + 1, sizeof(uint32_t));
  if (!g_rt_cache.path || !g_rt_cache.c.by_name || !g_rt_cache.c.guid || !g_rt_cache.c.has_guid ||
      !g_rt_cache.c.in_work || !g_rt_cache.c.impl_default || !g_rt_cache.c.overload ||
      !g_rt_cache.c.method_owner || !g_rt_cache.c.contract || !g_rt_cache.c.contract_ver) {
    g_rt_cache.ready = 1;
    rt_cache_clear();
    return NULL;
  }
  for (i = 0; i < g_rt_cache.c.ntd; i++) g_rt_cache.c.by_name[i] = i + 1;
  g_sort_md = &g_rt_cache.c.m;
  qsort(g_rt_cache.c.by_name, g_rt_cache.c.ntd, sizeof(uint32_t), cmp_td);
  for (i = 1; i <= g_rt_cache.c.ntd; i++) {
    uint32_t s, e, k;
    td_range(&g_rt_cache.c.m, i, 1, &s, &e);
    for (k = s; k < e && k <= nm; k++) g_rt_cache.c.method_owner[k] = i;
  }
  scan_attrs(&g_rt_cache.c);
  g_rt_cache.ready = 1;
  return &g_rt_cache.c;
}

static char *winrt_json(const char *path, const char *ns, char *types_csv) {
  Ctx *cp = rt_cache_get(path);
  RtBuf o = {0}, missing = {0}, refs = {0};
  uint32_t i;
  char *tok;
  int first = 1, nmiss = 0, nrefs = 0;
  if (!cp) return NULL;
  cp->ns = ns;
  for (tok = strtok(types_csv, ","); tok; tok = strtok(NULL, ",")) {
    uint32_t td;
    while (*tok == ' ') tok++;
    if (!*tok) continue;
    if (*tok == '=') { /* "=Full.Name": resolve a type reference only */
      const char *rn = tok + 1;
      RtBuf rj = {0}, rs = {0};
      td = find_full(cp, rn);
      if (!td) {
        if (nmiss++) rb_putc(&missing, ',');
        rb_putj(&missing, rn);
        continue;
      }
      put_named_json(cp, td, td_ns(&cp->m, td), td_name(&cp->m, td), &rj, &rs, 0);
      if (nrefs++) rb_putc(&refs, ',');
      rb_puts(&refs, "{\"name\":"); rb_putj(&refs, rn);
      rb_puts(&refs, ",\"t\":"); rb_puts(&refs, rb_str(&rj)); rb_putc(&refs, '}');
      free(rj.data); free(rs.data);
      continue;
    }
    td = strchr(tok, '.') ? find_full(cp, tok) : find_td(cp, ns, tok);
    if (!td) {
      if (nmiss++) rb_putc(&missing, ',');
      rb_putj(&missing, tok);
      continue;
    }
    work_push(cp, td);
  }
  rb_puts(&o, "{\"types\":[");
  for (i = 0; i < cp->nwork; i++) { /* worklist grows while emitting */
    uint32_t td = cp->work[i];
    if (td_kind(cp, td) == K_CLASS) expand_class(cp, td);
    if (!first) rb_putc(&o, ',');
    first = 0;
    emit_type(cp, td, &o);
  }
  rb_puts(&o, "],\"missing\":[");
  rb_puts(&o, rb_str(&missing));
  rb_puts(&o, "],\"refs\":[");
  rb_puts(&o, rb_str(&refs));
  rb_puts(&o, "]}");
  free(missing.data); free(refs.data);
  return o.data;
}

MOONBIT_FFI_EXPORT
moonbit_string_t win32_winrt_ir_json(moonbit_string_t path, moonbit_string_t ns,
                                     moonbit_string_t types_csv) {
  char *p = rt_from_mbt(path), *n = rt_from_mbt(ns), *t = rt_from_mbt(types_csv);
  char *json = NULL;
  moonbit_string_t out;
  if (p && n && t) json = winrt_json(p, n, t);
  free(p); free(n); free(t);
  if (!json) return rt_to_mbt("", 0);
  out = rt_to_mbt(json, strlen(json));
  free(json);
  return out;
}