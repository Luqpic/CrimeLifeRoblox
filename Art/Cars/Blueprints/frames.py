# Blueprint pixels -> the car's frame in studs (2026-12-10). Shared by list_regions.py and gen_car.py.
# The car's frame: x right (the driver's side -X), y front, z up, ground z 0, the car centred on x and y.
# Side view: the front at the image's left. Front view: the car's left on the viewer's right. Rear view: the car's left
# on the viewer's left. Top view: the front at the image's left, the car's left at the image's bottom.
# Scale: the side view sets studs per pixel from the target height (ground to roof); the other views are matched to it
# (front and rear by their height, top by the side's length).
import json


class Frames:
    def __init__(self, views, height):
        self.v = views
        sd = views["side"]
        x0, y0, x1, y1 = sd["extent"]
        self.s = height / (sd["ground"] - y0)
        self.side_cx = (x0 + x1) / 2
        self.length = (x1 - x0) * self.s
        f = views["front"]
        self.sf = height / (f["ground"] - f["extent"][1])
        self.front_cx = (f["extent"][0] + f["extent"][2]) / 2
        r = views["rear"]
        self.sr = height / (r["ground"] - r["extent"][1])
        self.rear_cx = (r["extent"][0] + r["extent"][2]) / 2
        t = views["top"]
        tx0, ty0, tx1, ty1 = t["extent"]
        self.st = self.length / (tx1 - tx0)
        self.top_cx, self.top_cy = (tx0 + tx1) / 2, (ty0 + ty1) / 2

    # each returns the two in-plane coordinates of that view, in studs
    def side(self, px, py):  # -> (y, z)
        return ((self.side_cx - px) * self.s, (self.v["side"]["ground"] - py) * self.s)

    def front(self, px, py):  # -> (x, z)
        return (-(px - self.front_cx) * self.sf, (self.v["front"]["ground"] - py) * self.sf)

    def rear(self, px, py):  # -> (x, z)
        return ((px - self.rear_cx) * self.sr, (self.v["rear"]["ground"] - py) * self.sr)

    def top(self, px, py):  # -> (x, y)
        return (-(py - self.top_cy) * self.st, (self.top_cx - px) * self.st)

    def poly(self, view, pts):
        f = getattr(self, view)
        return [f(p[0], p[1]) for p in pts]


def load(stem, height):
    return Frames(json.load(open(stem + ".views.json")), height)
