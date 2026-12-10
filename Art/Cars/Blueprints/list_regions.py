# Lists a traced sheet's regions in studs, to pick parts by id. usage: python list_regions.py sedan 7.2
import sys
from frames import load
F = load(sys.argv[1], float(sys.argv[2]))
print(f"length {F.length:.2f}  studs/px side {F.s:.4f} front {F.sf:.4f} rear {F.sr:.4f} top {F.st:.4f}")
for view in ("front", "rear", "side", "top"):
    print("==", view)
    for r in F.v[view]["regions"]:
        x, y, w, h = r["bbox"]
        a = F.poly(view, [(x, y), (x + w, y + h)])
        lo = [round(min(a[0][i], a[1][i]), 2) for i in (0, 1)]
        hi = [round(max(a[0][i], a[1][i]), 2) for i in (0, 1)]
        print(f"  {r['id']:>2} area {r['area']:>6}  {lo} .. {hi}")
