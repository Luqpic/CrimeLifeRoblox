# Uploads the cars (Export/<Key>.fbx as Model assets) and their palettes (Palettes/<Name>.png as Image assets) to the
# game's group via the Open Cloud Assets API (2026-12-10). Resumable: Art/Cars/ids.json keeps "<kind>/<name>": id.
# usage: python3 upload_cars.py GROUP_ID [--only Name,Name]   (API key from ~/.roblox_key, as Art/Audio/upload_audio.py)
import glob, json, os, sys, time, uuid, urllib.error, urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
IDS = os.path.join(HERE, "ids.json")
ids = json.load(open(IDS)) if os.path.exists(IDS) else {}
group = sys.argv[1]
only = set(sys.argv[sys.argv.index("--only") + 1].split(",")) if "--only" in sys.argv else None
key = open(os.path.expanduser("~/.roblox_key")).read().strip()


def call(method, url, body=None, ctype=None):
    req = urllib.request.Request(url, data=body, method=method, headers={"x-api-key": key, **({"Content-Type": ctype} if ctype else {})})
    for attempt in range(6):
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                return json.load(r)
        except urllib.error.HTTPError as e:
            msg = e.read().decode(errors="replace")[:400]
            if e.code == 429 or e.code >= 500:
                time.sleep(5 * (attempt + 1))
                continue
            raise SystemExit(f"HTTP {e.code} {url}: {msg}")
        except (urllib.error.URLError, TimeoutError, ConnectionError):
            time.sleep(5 * (attempt + 1))
    raise SystemExit(f"gave up on {url}")


def upload(path, kind, name, mime):
    b = uuid.uuid4().hex
    meta = {"assetType": kind, "displayName": name, "description": f"CrimeLife car asset: {name}",
            "creationContext": {"creator": {"groupId": group}}}
    body = (f'--{b}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{json.dumps(meta)}\r\n'
            f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{os.path.basename(path)}"\r\n'
            f"Content-Type: {mime}\r\n\r\n").encode() + open(path, "rb").read() + f"\r\n--{b}--\r\n".encode()
    op = call("POST", "https://apis.roblox.com/assets/v1/assets", body, f"multipart/form-data; boundary={b}")
    for _ in range(150):
        if op.get("done"):
            if "error" in op:
                raise SystemExit(f"{name}: {op['error']}")
            r = op["response"]
            return r["assetId"], (r.get("moderationResult") or {}).get("moderationState")
        time.sleep(2)
        op = call("GET", "https://apis.roblox.com/assets/v1/" + op["path"])
    raise SystemExit(f"{name}: operation never finished")


jobs = [(f, "Model", "model/fbx") for f in sorted(glob.glob(os.path.join(HERE, "Export", "*.fbx")))]
jobs += [(f, "Image", "image/png") for f in sorted(glob.glob(os.path.join(HERE, "Palettes", "*.png")))]
for path, kind, mime in jobs:
    name = os.path.splitext(os.path.basename(path))[0]
    entry = f"{kind}/{name}"
    if (only and name not in only) or entry in ids:
        continue
    asset, state = upload(path, kind, f"CL_Car_{name}", mime)
    ids[entry] = str(asset)
    json.dump(ids, open(IDS, "w"), indent=1, sort_keys=True)
    print("UPLOADED", entry, asset, state, flush=True)
print("DONE", len(ids), "in ids.json")
