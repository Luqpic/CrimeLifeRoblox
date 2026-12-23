"""Crop the 4x sheet into tight PNG slices; write kit.json (name -> file, size at 1x, SliceCenter at 4x)."""
import json, sys
from PIL import Image
P = sys.argv[1] if len(sys.argv) > 1 else ''  # '' = kit.py, 'ui2' = ui2.py, 'ui3' = ui3.py
OUTD = {'': 'out', 'ui2': 'out2', 'ui3': 'out3'}[P]
meta = json.load(open((P + '_' if P else '') + 'slices.json'))
sheet = Image.open(f'{OUTD}/sheet.png').convert('RGBA')
k = meta['scale']
kit = {}
for m in meta['slices']:
    cell = sheet.crop((m['x'] * k, m['y'] * k, (m['x'] + m['w']) * k, (m['y'] + m['h']) * k))
    box = cell.getbbox()
    img = cell.crop(box) if box else cell
    img.save(f"{OUTD}/{m['name']}.png")
    w, h = img.size
    entry = {"file": f"{m['name']}.png", "w4": w, "h4": h, "note": m['note']}
    if m['slice']:
        l, t, r, b = m['slice']
        entry["slice"] = [l * k, t * k, w - r * k, h - b * k]
        assert entry["slice"][2] > entry["slice"][0] and entry["slice"][3] > entry["slice"][1], (m['name'], entry)
    kit[m['name']] = entry
json.dump(kit, open(f'{OUTD}/kit.json', 'w'), indent=1)
print(len(kit), "slices")
