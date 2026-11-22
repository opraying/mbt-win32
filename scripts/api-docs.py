#!/usr/bin/env python3
"""Convert API documentation into the TSV tables Win32Tools reads.

  api-docs.py win32 <apidocs.msgpack> <out.tsv>
      Microsoft.Windows.SDK.Win32Docs apidocs.msgpack (a MessagePack map
      name -> [HelpLink, Description, Remarks, Parameters, Fields, ReturnValue];
      COM members are "IFoo.Method") -> "name\tsummary\tlink" lines.
  api-docs.py winrt <out.tsv> <contract.xml> ...
      Windows SDK IntelliSense XML (References/<ver>/<Contract>/<v>/en/*.xml)
      -> "T:Ns.Type\tsummary" / "M:Ns.Type.Method\tsummary" (first overload
      wins; P:, E:, F: alike).

Output is sorted by key (byte order) so Win32Tools can binary-search it, and
deterministic for a given input. Stdlib only; run with python3 -I.
"""
import html
import re
import sys
import xml.etree.ElementTree as ET

MAX = 280


def clean(text):
    if not text:
        return ""
    t = re.sub(r"<[^>]+>", " ", text)
    t = html.unescape(t)
    t = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", t)  # [text](url) -> text
    t = re.sub(r"\\([_*\[\]()#<>`])", r"\1", t)  # markdown escapes
    t = t.replace("\u00a0", " ").replace("\t", " ")
    t = re.sub(r"\s+", " ", t).strip()
    if len(t) > MAX:
        cut = t.rfind(". ", 0, MAX)
        if cut >= 60:
            t = t[: cut + 1]
        else:
            cut = t.rfind(" ", 0, MAX)
            t = t[: cut if cut > 0 else MAX].rstrip(",;:") + "…"
    return t


class Reader:
    def __init__(self, data):
        self.d, self.i = data, 0

    def n(self, w):
        v = int.from_bytes(self.d[self.i : self.i + w], "big")
        self.i += w
        return v

    def s(self, n):
        v = self.d[self.i : self.i + n].decode("utf-8", "replace")
        self.i += n
        return v

    def read(self):
        b = self.d[self.i]
        self.i += 1
        if b <= 0x7F:
            return b
        if b >= 0xE0:
            return b - 256
        if 0x80 <= b <= 0x8F:
            return {self.read(): self.read() for _ in range(b & 0x0F)}
        if 0x90 <= b <= 0x9F:
            return [self.read() for _ in range(b & 0x0F)]
        if 0xA0 <= b <= 0xBF:
            return self.s(b & 0x1F)
        if b == 0xC0:
            return None
        if b in (0xC2, 0xC3):
            return b == 0xC3
        if b in (0xD9, 0xDA, 0xDB):
            return self.s(self.n({0xD9: 1, 0xDA: 2, 0xDB: 4}[b]))
        if b in (0xDC, 0xDD):
            return [self.read() for _ in range(self.n(2 if b == 0xDC else 4))]
        if b in (0xDE, 0xDF):
            return {self.read(): self.read() for _ in range(self.n(2 if b == 0xDE else 4))}
        if b in (0xCC, 0xCD, 0xCE, 0xCF):
            return self.n({0xCC: 1, 0xCD: 2, 0xCE: 4, 0xCF: 8}[b])
        raise ValueError("msgpack tag 0x%x at %d" % (b, self.i - 1))


def win32(src, out):
    top = Reader(open(src, "rb").read()).read()
    rows = []
    for name, v in top.items():
        if not isinstance(v, list) or "\t" in name or "\n" in name:
            continue
        link = v[0] if len(v) > 0 and isinstance(v[0], str) else ""
        summary = clean(v[1] if len(v) > 1 and isinstance(v[1], str) else "")
        if summary or link:
            rows.append((name, summary, link.strip()))
    rows.sort(key=lambda r: r[0].encode())
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        for r in rows:
            f.write("\t".join(r) + "\n")
    print("api-docs: %d Win32 entries -> %s" % (len(rows), out))


def winrt(out, xmls):
    seen = {}
    for x in xmls:
        for m in ET.parse(x).getroot().iter("member"):
            name = m.get("name") or ""
            key = name.split("(", 1)[0]
            if not key or key in seen:
                continue
            s = m.find("summary")
            text = clean("".join(s.itertext())) if s is not None else ""
            if text:
                seen[key] = text
    keys = sorted(seen, key=lambda k: k.encode())
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        for k in keys:
            f.write(k + "\t" + seen[k] + "\n")
    print("api-docs: %d WinRT entries -> %s" % (len(keys), out))


if __name__ == "__main__":
    if len(sys.argv) >= 4 and sys.argv[1] == "win32":
        win32(sys.argv[2], sys.argv[3])
    elif len(sys.argv) >= 4 and sys.argv[1] == "winrt":
        winrt(sys.argv[2], sys.argv[3:])
    else:
        sys.exit(__doc__)
