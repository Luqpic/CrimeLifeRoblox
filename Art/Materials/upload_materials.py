# Uploads the map-atmosphere textures (out/*.png from build_materials.py) as Image assets to the game's group via the
# Open Cloud Assets API (2026-12-11). Resumable: Art/Materials/ids.json keeps "<name>": id. Same route as
# Art/Cars/upload_cars.py. usage: python3 upload_materials.py GROUP_ID   (API key from ~/.roblox_key)
import glob, json, os, sys, time, uuid, urllib.error, urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
IDS = os.path.join(HERE, "ids.json")
ids = json.load(open(IDS)) if os.path.exists(IDS) else {}
group = sys.argv[1]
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


def upload(path, name):
    b = uuid.uuid4().hex
    meta = {"assetType": "Image", "displayName": name, "description": f"CrimeLife map texture: {name} (CC0 scan or drawn)",
            "creationContext": {"creator": {"groupId": group}}}
    body = (f'--{b}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{json.dumps(meta)}\r\n'
            f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{os.path.basename(path)}"\r\n'
            f"Content-Type: image/png\r\n\r\n").encode() + open(path, "rb").read() + f"\r\n--{b}--\r\n".encode()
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


for path in sorted(glob.glob(os.path.join(HERE, "out", "*.png"))):
    name = os.path.splitext(os.path.basename(path))[0]
    if name in ids:
        continue
    asset, state = upload(path, name)
    ids[name] = str(asset)
    json.dump(ids, open(IDS, "w"), indent=1, sort_keys=True)
    print("UPLOADED", name, asset, state, flush=True)
print("DONE", len(ids), "in ids.json")
