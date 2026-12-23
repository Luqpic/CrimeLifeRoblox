# python3 lab.py new|old KEY [KEY ...] | all    prints the lines dress.luau (ServerStorage.CrewLab in the lab place) reads
import json, os, re, sys
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here); import specs
ids = json.load(open(here+'/../ids.json')); order = list(specs.CREW); keys = order if sys.argv[2:] == ['all'] else sys.argv[2:]
j = lambda v: '-' if not v else '+'.join(map(str, v)) if isinstance(v, list) else str(v)
hexa = lambda c: '%02x%02x%02x' % tuple(c)
if sys.argv[1] == 'new':
    for k in keys:
        sp = specs.CREW[k]; l = sp['look']; skin = specs.SKIN[l['skin']]; c = {n: v for n, v in specs.body(sp).items() if v != skin}   # body colours that are not skin
        print(','.join(['N', str(order.index(k)), k, str(l['head']), str(l['skin']), str(l.get('width', 1)), str(l.get('height', 1)), *(j(l.get(s)) for s in ('h', 'hat', 'face', 'neck')), ids[k+'_mesh'], ';'.join(f'{a}:{hexa(v)}' for a, v in c.items()) or '-',
            ';'.join(f'{n}:{hexa(c)}' for n, c in l.get('tint', {}).items()) or '-', ';'.join(':'.join(map(str, (n, *v))) for n, v in l.get('fit', {}).items()) or '-', sp['name'], sp.get('of', '-')]))
else:                                                                  # today's looks, read from the game's Crew.Config
    src = open(here+'/../../../CityScripts/ReplicatedStorage.Crew.Config.luau').read()
    for k in keys:
        t = re.search(r'\n\t'+k+r' = \{(.*?)\}(?:,| --|\n)[^}]*?\n', src).group(1); g = lambda f, d='-': (lambda m: d if not m else '+'.join(re.findall(r'\d+', m.group(1))) if '{' in m.group(1) else m.group(1))(re.search(r'\b'+f+r' = (\{[^}]*\}|[\d.]+)', t+'}'))
        print(','.join(['O', str(order.index(k)), k, g('head'), g('skin'), g('width', '1'), g('height', '1'), g('h'), g('hat'), g('face'), g('neck'), '0', g('s'), g('p')]))
