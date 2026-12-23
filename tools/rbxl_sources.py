"""Write script Sources out of a binary Roblox place (.rbxl) without Studio.

usage: python3 rbxl_sources.py PLACE.rbxl "Full.Path.To.Script=out.luau" [...]
       python3 rbxl_sources.py PLACE.rbxl --list SUBSTRING
       python3 rbxl_sources.py PLACE.rbxl --all OUT_DIR      (every script, for searching)
Chunks are LZ4 or zstd (the `zstd` CLI); only INST, PRNT and the Name/Source PROP chunks are decoded.
"""
import struct, subprocess, sys

def lz4_block(src, limit=None):
    dst, i, n = bytearray(), 0, len(src)
    while i < n:
        tok = src[i]; i += 1
        lit = tok >> 4
        if lit == 15:
            while True:
                b = src[i]; i += 1; lit += b
                if b != 255: break
        dst += src[i:i + lit]; i += lit
        if i >= n or (limit and len(dst) >= limit): break
        off = src[i] | (src[i + 1] << 8); i += 2
        ml = tok & 15
        if ml == 15:
            while True:
                b = src[i]; i += 1; ml += b
                if b != 255: break
        ml += 4
        start = len(dst) - off
        if off >= ml: dst += dst[start:start + ml]
        else:
            for k in range(ml): dst.append(dst[start + k])
    return bytes(dst)

def decompress(raw, clen, ulen, limit=None):
    if clen == 0: return raw
    if raw[:4] == b"\x28\xb5\x2f\xfd":
        return subprocess.run(["zstd", "-d", "-c"], input=raw, capture_output=True, check=True).stdout
    return lz4_block(raw, limit)

def ints(buf, pos, count):  # interleaved, zigzag int32
    planes = [buf[pos + k * count: pos + (k + 1) * count] for k in range(4)]
    out = []
    for j in range(count):
        v = (planes[0][j] << 24) | (planes[1][j] << 16) | (planes[2][j] << 8) | planes[3][j]
        out.append((v >> 1) ^ -(v & 1))
    return out, pos + 4 * count

def refs(buf, pos, count):
    vals, pos = ints(buf, pos, count)
    acc, out = 0, []
    for v in vals: acc += v; out.append(acc)
    return out, pos

def string(buf, pos):
    (n,) = struct.unpack_from("<I", buf, pos)
    return buf[pos + 4:pos + 4 + n], pos + 4 + n

def load(path):
    data = open(path, "rb").read()
    assert data[:8] == b"<roblox!", "not a binary place"
    pos = 32
    classes, names, sources, parent = {}, {}, {}, {}
    while pos < len(data):
        cname = data[pos:pos + 4]; clen, ulen = struct.unpack_from("<II", data, pos + 4)
        raw = data[pos + 16: pos + 16 + (clen or ulen)]
        pos += 16 + (clen or ulen)
        if cname == b"END\0": break
        if cname == b"INST":
            b = decompress(raw, clen, ulen)
            cid, = struct.unpack_from("<I", b, 0)
            cls, p = string(b, 4)
            count, = struct.unpack_from("<I", b, p + 1)
            ids, _ = refs(b, p + 5, count)
            classes[cid] = (cls.decode(), ids)
        elif cname == b"PROP":
            head = decompress(raw, clen, ulen, limit=64)
            pname, _ = string(head, 4)
            if pname not in (b"Name", b"Source"): continue
            b = decompress(raw, clen, ulen)
            cid, = struct.unpack_from("<I", b, 0)
            _, p = string(b, 4)
            p += 1  # type byte
            target = names if pname == b"Name" else sources
            for ref in classes[cid][1]:
                s, p = string(b, p)
                target[ref] = s
        elif cname == b"PRNT":
            b = decompress(raw, clen, ulen)
            count, = struct.unpack_from("<I", b, 1)
            kids, p = refs(b, 5, count)
            pars, _ = refs(b, p, count)
            parent.update(zip(kids, pars))
    def full(ref):
        parts = []
        while ref in names and ref != -1:
            parts.append(names[ref].decode("utf-8", "replace"))
            ref = parent.get(ref, -1)
        return ".".join(reversed(parts))
    return {full(r): s for r, s in sources.items()}

if __name__ == "__main__":
    by_path = load(sys.argv[1])
    if sys.argv[2] == "--list":
        for k in sorted(by_path):
            if sys.argv[3] in k: print(k, len(by_path[k]))
        sys.exit(0)
    if sys.argv[2] == "--all":
        import os
        os.makedirs(sys.argv[3], exist_ok=True)
        for k, src in by_path.items():
            open(os.path.join(sys.argv[3], k.replace("/", "_")[:240] + ".luau"), "wb").write(src)
        print(len(by_path), "scripts"); sys.exit(0)
    for arg in sys.argv[2:]:
        path, out = arg.split("=", 1)
        src = by_path.get(path)
        if src is None: print("MISSING", path); continue
        open(out, "wb").write(src)
        print("wrote", out, len(src))
