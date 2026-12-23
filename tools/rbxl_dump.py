"""Read the properties of instances out of a binary place (.rbxl) without Studio (2026-12-23: what a swap had thrown away).

usage: python3 rbxl_dump.py PLACE.rbxl "Path.Ending" [...]     e.g. "GoldPile1.Model.Part.CashBurstEmitter"
A 12 MB place takes about a minute (LZ4 in plain Python).
"""
import struct, sys
from rbxl_sources import decompress, refs, string, ints
def load(path):
    data = open(path, "rb").read(); pos = 32
    classes, cls, names, parent, props = {}, {}, {}, {}, []
    while pos < len(data):
        c = data[pos:pos+4]; clen, ulen = struct.unpack_from("<II", data, pos+4)
        raw = data[pos+16:pos+16+(clen or ulen)]; pos += 16+(clen or ulen)
        if c == b"END\0": break
        if c == b"INST":
            b = decompress(raw, clen, ulen); cid, = struct.unpack_from("<I", b, 0); k, p = string(b, 4)
            n, = struct.unpack_from("<I", b, p+1); ids, _ = refs(b, p+5, n); classes[cid] = (k.decode(), ids)
            for i in ids: cls[i] = k.decode()
        elif c == b"PROP": props.append((raw, clen, ulen))
        elif c == b"PRNT":
            b = decompress(raw, clen, ulen); n, = struct.unpack_from("<I", b, 1)
            kids, p = refs(b, 5, n); pars, _ = refs(b, p, n); parent.update(zip(kids, pars))
    head = []
    for raw, clen, ulen in props:
        h = decompress(raw, clen, ulen, limit=80) if raw[:4] != b"\x28\xb5\x2f\xfd" else None
        head.append(h)
    for (raw, clen, ulen), h in zip(props, head):
        if h is not None and string(h, 4)[0] != b"Name": continue
        b = decompress(raw, clen, ulen); cid, = struct.unpack_from("<I", b, 0); nm, p = string(b, 4)
        if nm != b"Name": continue
        p += 1
        for r in classes[cid][1]: s, p = string(b, p); names[r] = s.decode("utf-8", "replace")
    return classes, cls, names, parent, props
def planes(b, p, n, w): return [bytes(b[p+k*n+j] for k in range(w)) for j in range(n)], p+n*w
def flt(b, p, n):
    a, p = planes(b, p, n, 4); out = []
    for x in a:
        v, = struct.unpack(">I", x); v = (v >> 1) | ((v & 1) << 31); out.append(round(struct.unpack(">f", struct.pack(">I", v))[0], 5))
    return out, p
def values(b, p, n):
    t = b[p]; p += 1
    if t == 1:
        o = []
        for _ in range(n): s, p = string(b, p); o.append(s[:200])
        return o
    if t == 2: return [bool(x) for x in b[p:p+n]]
    if t == 3: return ints(b, p, n)[0]
    if t == 4: return flt(b, p, n)[0]
    if t == 5: return [struct.unpack_from("<d", b, p+8*i)[0] for i in range(n)]
    if t in (0x0C, 0x0E):
        x, p = flt(b, p, n); y, p = flt(b, p, n); z, p = flt(b, p, n); return list(zip(x, y, z))
    if t == 0x0D:
        x, p = flt(b, p, n); y, p = flt(b, p, n); return list(zip(x, y))
    if t == 0x12: return [struct.unpack(">I", a)[0] for a in planes(b, p, n, 4)[0]]
    if t in (0x15, 0x16):
        o = []; w = 3 if t == 0x15 else 5
        for _ in range(n):
            c, = struct.unpack_from("<I", b, p); p += 4
            o.append([tuple(round(v, 4) for v in struct.unpack_from("<%df" % w, b, p+4*w*i)) for i in range(c)]); p += 4*w*c
        return o
    if t == 0x17: return [struct.unpack_from("<2f", b, p+8*i) for i in range(n)]
    if t == 0x10:  # CFrame: ids then positions
        for _ in range(n):
            i = b[p]; p += 1
            if i == 0: p += 36
        x, p = flt(b, p, n); y, p = flt(b, p, n); z, p = flt(b, p, n); return list(zip(x, y, z))
    if t == 0x22:  # Content: source types, then the uris of those that have one
        kinds, p = ints(b, p, n); c, = struct.unpack_from("<I", b, p); p += 4; uris = []
        for _ in range(c): s, p = string(b, p); uris.append(s.decode("utf-8", "replace"))
        it = iter(uris)
        return [next(it, "") if k == 1 else "" for k in kinds]
    return ["type 0x%x" % t]*n

if __name__ == "__main__":
    classes, cls, names, parent, props = load(sys.argv[1])
    def full(r):
        a = []
        while r in names: a.append(names[r]); r = parent.get(r, -1)
        return ".".join(reversed(a))
    last = {q.split(".")[-1] for q in sys.argv[2:]}
    want = {r: full(r) for r, nm in names.items() if nm in last}
    want = {r: f for r, f in want.items() if any(f == q or f.endswith("." + q) for q in sys.argv[2:])}
    for raw, clen, ulen in props:
        cid = struct.unpack_from("<I", decompress(raw, clen, ulen, limit=8), 0)[0]
        hit = [(i, r) for i, r in enumerate(classes[cid][1]) if r in want]
        if hit:
            b = decompress(raw, clen, ulen); nm, p = string(b, 4); v = values(b, p, len(classes[cid][1]))
            for i, r in hit: print(classes[cid][0], want[r], nm.decode(), "=", v[i])
