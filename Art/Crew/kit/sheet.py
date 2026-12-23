# python3 sheet.py out_prefix [per sheet]   the previews of everyone, tiled with names
import sys, os; from PIL import Image, ImageDraw; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import specs
K = sys.argv[3:] or list(specs.CREW); n = int(sys.argv[2]) if len(sys.argv) > 2 else 12; root = os.path.dirname(os.path.abspath(__file__))+'/../'
for p in range(0, len(K), n):
    S = Image.new('RGB', (1980, 330*((min(n, len(K)-p)+2)//3)), 'white'); d = ImageDraw.Draw(S)
    for i, k in enumerate(K[p:p+n]): x, y = i % 3*660, i//3*330; S.paste(Image.open(f'{root}{k}/preview.png').convert('RGB').resize((660, 293)), (x, y)); d.text((x+8, y+302), f"{specs.CREW[k]['name']}  ({k})", fill='black', font_size=20)
    S.save(f'{sys.argv[1]}{p//n}.png')
