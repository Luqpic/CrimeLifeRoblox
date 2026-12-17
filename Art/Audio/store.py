# Creator Store sound search, licensed libraries only (2026-12-17 later; developer: "You can also use sounds from creator
# store too if there's better sounds"). The public toolbox API (no key) lists Audio by keyword; only Roblox's licensed
# libraries are kept (creator ProSoundEffects or Roblox: free for every experience). Never user uploads: most are rips
# of other games' files. Prints id | seconds | category/subcategory | title | description line.
# (toolbox v2 assets:search; the v1 marketplace list leaves the licensed libraries out)
# usage: python3 store.py "bullet whiz" "bullet impact concrete" ...   [--max 6]
import json, re, sys, urllib.parse, urllib.request

LICENSED = {"ProSoundEffects", "Roblox"}
UA = {"User-Agent": "crimelife-sfx-tool/1.0"}


def get(url):
    return json.load(urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=30))


def search(keyword, pages=3):
    out, token = [], ""
    for _ in range(pages):
        q = urllib.parse.urlencode({"searchCategoryType": "Audio", "query": keyword, "maxPageSize": 100, "pageToken": token})
        r = get(f"https://apis.roblox.com/toolbox-service/v2/assets:search?{q}")
        out += [d for d in r.get("creatorStoreAssets", []) if d["creator"]["name"] in LICENSED]
        token = r.get("nextPageToken")
        if not token:
            break
    return out


def line(d):
    a = d["asset"]
    desc = (a.get("description") or "").split("\n")[0][:70]
    return f"{a['id']} | {a.get('durationSeconds')}s | {a['name']} | {desc}"


if __name__ == "__main__":
    args = sys.argv[1:]
    cap = int(args[args.index("--max") + 1]) if "--max" in args else 8
    words = [a for i, a in enumerate(args) if a != "--max" and (i == 0 or args[i - 1] != "--max")]
    for w in words:
        words_w = w.lower().split()
        def score(d):  # the query's words in the title and description (the library's labels are exact)
            text = (d["asset"]["name"] + " " + (d["asset"].get("description") or "")).lower()
            return sum(x in text for x in words_w)
        hits = sorted((d for d in search(w) if score(d) >= max(1, len(words_w) - 1)), key=lambda d: -score(d))
        print(f"## {w}: {len(hits)} licensed")
        for d in hits[:cap]:
            print("  " + line(d))
