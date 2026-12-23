"""python3 motion_ids.py   -> writes the uploaded clips' ids (Blender/_enemies/ids.json) into CityScripts' Crew.Config: MOTION (idle,
walk, run) and CALM_WALK for every member whose own set was made in Blender (Civilians/crew_motion.py, from 2026-12-24 on), and
the crew ability clips in Combat.Clips that still say 0. Safe to run again: a row is replaced, never doubled."""
import json, os, re, sys
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here); import specs
root = os.path.normpath(here + '/../../..'); ids = json.load(open(root + '/../Blender/_enemies/ids.json'))
path = root + '/CityScripts/ReplicatedStorage.Crew.Config.luau'; src = open(path).read()


def table(name, rows):
    global src
    a = src.index('Config.' + name + ' = {'); b = src.index('\n}', a); body = src[a:b]
    for k, row in rows.items():
        body, n = re.subn(r'(\n\t)' + k + r' = [^\n]*', lambda m: m.group(1) + k + ' = ' + row, body)
        body += '' if n else '\n\t' + k + ' = ' + row
    src = src[:a] + body + src[b:]


keys = [k for k in specs.CREW if f'Player_Crew{k}Walk' in ids]
need = [f'Player_Crew{k}{p}' for k in keys for p in ('Idle', 'Walk', 'Run')] + [f'Player_CrewCalm{k}' for k in keys]
missing = [n for n in need if n not in ids]
if missing:
    sys.exit('not uploaded: ' + ', '.join(missing))
table('MOTION', {k: '{ ' + ', '.join(f'"{ids[f"Player_Crew{k}{p}"]}"' for p in ('Idle', 'Walk', 'Run')) + ' }, -- own set (Blender)' for k in keys})
table('CALM_WALK', {k: f'"{ids["Player_CrewCalm" + k]}",' for k in keys})
open(path, 'w').write(src)
path = root + '/CityScripts/ReplicatedStorage.Combat.Clips.luau'; clips = open(path).read()
clips = re.sub(r'(\t(Crew\w+) = "rbxassetid://)0"', lambda m: m.group(1) + ids['Player_' + m.group(2)] + '"', clips)
open(path, 'w').write(clips)
print(len(keys), 'members written;', clips.count('rbxassetid://0"'), 'clips still without an id')
