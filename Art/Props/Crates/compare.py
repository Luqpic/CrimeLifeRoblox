"""renders/: the views on a plain ground, and compare_<name>.jpg = the reference beside the render at the same size.
Nothing is added to the renders: the black line is the model's own ink shells with back faces culled, as in the game.
usage: uv run -q --with pillow --with numpy python compare.py <standard|premium> <tmpdir>"""
import sys, os, glob
import numpy as np
from PIL import Image
NAME, TMP = sys.argv[1:3]; HERE = os.path.dirname(os.path.abspath(__file__)); os.makedirs(f'{HERE}/renders', exist_ok=True)
def dress(path, bg=(118, 112, 122)):
    a = np.array(Image.open(path).convert('RGBA')).astype(float); al = a[..., 3:] / 255
    im = np.ones(a.shape[:2] + (3,)) * bg
    return Image.fromarray((im * (1 - al) + a[..., :3] * al).round().astype(np.uint8))
for p in glob.glob(f'{TMP}/{NAME}_*.png'):
    v = os.path.basename(p)[len(NAME) + 1:-4]; dress(p).save(f'{HERE}/renders/{NAME}_{v}.png')
ref = {'standard': f'{HERE}/ref/standard_from_picture.png', 'premium': f'{HERE}/../../GUIIcons2/raw/CratePremium.jpg'}[NAME]
mine = dress(f'{TMP}/{NAME}_ref.png'); r = Image.open(ref).convert('RGB').resize(mine.size)
o = Image.new('RGB', (mine.width * 2 + 12, mine.height), 'white'); o.paste(r, (0, 0)); o.paste(mine, (mine.width + 12, 0)); o.save(f'{HERE}/renders/compare_{NAME}.jpg', quality=92)
Image.blend(r, mine, .5).save(f'{TMP}/blend_{NAME}.png')
