# Uploads crew clothes to the game's group through the Open Cloud Assets API and records the id in ids.json.
# usage: python3 upload.py GROUP_ID Name file.fbx|file.png [Name file ...]   (all at once; API key from ~/.roblox_key, never printed)
import json, os, sys, time, uuid, urllib.error, urllib.request
from concurrent.futures import ThreadPoolExecutor
IDS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "ids.json")
KIND = {".fbx": ("Model", "model/fbx"), ".png": ("Image", "image/png")}
group, jobs = sys.argv[1], list(zip(sys.argv[2::2], sys.argv[3::2]))
key = open(os.path.expanduser("~/.roblox_key")).read().strip()
def call(method, url, body=None, ctype=None):
    for attempt in range(5):
        req = urllib.request.Request(url, data=body, method=method, headers={"x-api-key": key, **({"Content-Type": ctype} if ctype else {})})
        try:
            with urllib.request.urlopen(req, timeout=60) as r: return json.load(r)
        except urllib.error.HTTPError as e:
            if e.code != 429 and e.code < 500: raise RuntimeError(f"HTTP {e.code}: {e.read().decode(errors='replace')[:300]}")
        except (urllib.error.URLError, TimeoutError, ConnectionError): pass
        time.sleep(4*(attempt+1))
    raise RuntimeError("gave up")
def upload(job):
    name, path = job; kind, mime = KIND[os.path.splitext(path)[1]]; b = uuid.uuid4().hex
    meta = {"assetType": kind, "displayName": name, "description": f"CrimeLife crew clothes: {name}", "creationContext": {"creator": {"groupId": group}}}
    body = (f'--{b}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{json.dumps(meta)}\r\n--{b}\r\nContent-Disposition: form-data; name="fileContent"; '
            f'filename="{os.path.basename(path)}"\r\nContent-Type: {mime}\r\n\r\n').encode()+open(path, "rb").read()+f"\r\n--{b}--\r\n".encode()
    op = call("POST", "https://apis.roblox.com/assets/v1/assets", body, f"multipart/form-data; boundary={b}")
    for _ in range(60):
        if op.get("done"): break
        time.sleep(1.5); op = call("GET", "https://apis.roblox.com/assets/v1/"+op["path"])
    if "response" not in op: raise RuntimeError(f"{name}: {op.get('error', 'never finished')}")
    return name, str(op["response"]["assetId"]), (op["response"].get("moderationResult") or {}).get("moderationState")
ids = json.load(open(IDS)) if os.path.exists(IDS) else {}
with ThreadPoolExecutor(4) as pool:
    for name, f in [(j[0], pool.submit(upload, j)) for j in jobs]:
        try: _, asset, state = f.result()
        except Exception as e: print("FAILED", name, e, flush=True); continue          # one failure must not lose the ids of the rest
        ids[name] = asset; json.dump(ids, open(IDS, "w"), indent=1, sort_keys=True); print("UPLOADED", name, asset, state, flush=True)
