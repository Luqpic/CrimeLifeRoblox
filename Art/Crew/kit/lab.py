# python3 lab.py new|old KEY [KEY ...] | all    prints the lines dress.luau (ServerStorage.CrewLab in the lab place) reads
import json, os, re, sys
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here); import specs
ids = json.load(open(here+'/../ids.json')); order = list(specs.CREW); keys = order if sys.argv[2:] == ['all'] else sys.argv[2:]
j = lambda v: '-' if not v else '+'.join(map(str, v)) if isinstance(v, list) else str(v)
if sys.argv[1] == 'new':
    for k in keys: l = specs.CREW[k]['look']; print(','.join(['N', str(order.index(k)), k, str(l['head']), str(l['skin']), str(l.get('width', 1)), str(l.get('height', 1)), *(j(l.get(s)) for s in ('h', 'hat', 'face', 'neck')), ids[k+'_mesh'], ids[k+'_shirt'], ids[k+'_pants'], ';'.join(':'.join(map(str, (n, *v))) for n, v in l.get('fit', {}).items()) or '-']))
else:                                                                  # today's looks, read from the game's Crew.Config
    src = open(here+'/../../../CityScripts/ReplicatedStorage.Crew.Config.luau').read()
    for k in keys:
        t = re.search(r'\n\t'+k+r' = \{(.*?)\}(?:,| --|\n)[^}]*?\n', src).group(1); g = lambda f, d='-': (lambda m: d if not m else '+'.join(re.findall(r'\d+', m.group(1))) if '{' in m.group(1) else m.group(1))(re.search(r'\b'+f+r' = (\{[^}]*\}|[\d.]+)', t+'}'))
        print(','.join(['O', str(order.index(k)), k, g('head'), g('skin'), g('width', '1'), g('height', '1'), g('h'), g('hat'), g('face'), g('neck'), '0', g('s'), g('p')]))
