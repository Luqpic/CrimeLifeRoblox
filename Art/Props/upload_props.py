# Uploads a prop model (Art/Props/<Name>/<file>.glb or .fbx) to the game's group as a Model asset through the Open Cloud
# Assets API (2026-12-17, the molotov; the same calls as Art/Cars/upload_cars.py). Records the id in Art/Props/ids.json.
# usage: python3 upload_props.py GROUP_ID Name path/to/model.glb   (API key from ~/.roblox_key; never printed)
import json, os, sys, time, uuid, urllib.error, urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
IDS = os.path.join(HERE, "ids.json")
ids = json.load(open(IDS)) if os.path.exists(IDS) else {}
group, name, path = sys.argv[1], sys.argv[2], sys.argv[3]
key = open(os.path.expanduser("~/.roblox_key")).read().strip()
MIME = {".glb": "model/gltf-binary", ".fbx": "model/fbx", ".obj": "model/obj"}


def call(method, url, body=None, ctype=None):
    for attempt in range(6):
        req = urllib.request.Request(url, data=body, method=method, headers={"x-api-key": key})
        if ctype:
            req.add_header("Content-Type", ctype)
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                return json.load(r)
        except urllib.error.HTTPError as e:
            msg = e.read().decode(errors="replace")[:400]
            if e.code == 429 or e.code >= 500:
                time.sleep(5 * (attempt + 1))
                continue
            raise SystemExit(f"HTTP {e.code}: {msg}")
        except (urllib.error.URLError, TimeoutError, ConnectionError):
            time.sleep(5 * (attempt + 1))
    raise SystemExit("gave up")


b = uuid.uuid4().hex
meta = {"assetType": "Model", "displayName": name, "description": f"CrimeLife prop: {name}",
        "creationContext": {"creator": {"groupId": group}}}
body = (f'--{b}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{json.dumps(meta)}\r\n'
        f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{os.path.basename(path)}"\r\n'
        f"Content-Type: {MIME[os.path.splitext(path)[1]]}\r\n\r\n").encode() + open(path, "rb").read() + f"\r\n--{b}--\r\n".encode()
op = call("POST", "https://apis.roblox.com/assets/v1/assets", body, f"multipart/form-data; boundary={b}")
for _ in range(150):
    if op.get("done"):
        if "error" in op:
            raise SystemExit(f"{name}: {op['error']}")
        r = op["response"]
        ids[name] = r["assetId"]
        json.dump(ids, open(IDS, "w"), indent=1, sort_keys=True)
        print("UPLOADED", name, r["assetId"], (r.get("moderationResult") or {}).get("moderationState"))
        break
    time.sleep(2)
    op = call("GET", "https://apis.roblox.com/assets/v1/" + op["path"])
