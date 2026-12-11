# Uploads CrimeLife's audio (Art/Audio/<Folder>/<Name>.wav) as Audio assets of the game's group, via the Open Cloud
# Assets API (2026-12-09 evening, the sound pass). Resumable: done uploads are kept in Art/Audio/ids.json as
# "<Folder>/<Name>": "rbxassetid://..." and skipped next time; --update uploads a changed file as a NEW asset (Open Cloud
# answers "Updating Audio is not supported yet", 2026-12-09) and keeps the old id in ids_replaced.json.
# usage: python3 upload_audio.py GROUP_ID FOLDER [--only Name,Name] [--update Name,Name]   (API key from ~/.roblox_key)
import glob, json, os, sys, time, uuid, urllib.error, urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
IDS = os.path.join(HERE, "ids.json")
ids = json.load(open(IDS)) if os.path.exists(IDS) else {}
group, folder = sys.argv[1], sys.argv[2]
only = set(sys.argv[sys.argv.index("--only") + 1].split(",")) if "--only" in sys.argv else None
update = set(sys.argv[sys.argv.index("--update") + 1].split(",")) if "--update" in sys.argv else set()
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


def upload(path, name, asset_id=None):
    b = uuid.uuid4().hex
    meta = ({"assetType": "Audio", "displayName": name, "description": f"CrimeLife sound: {name}",
             "creationContext": {"creator": {"groupId": group}}} if asset_id is None else {"assetId": asset_id})
    body = (f'--{b}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{json.dumps(meta)}\r\n'
            f'--{b}\r\nContent-Disposition: form-data; name="fileContent"; filename="{os.path.basename(path)}"\r\n'
            f"Content-Type: audio/wav\r\n\r\n").encode() + open(path, "rb").read() + f"\r\n--{b}--\r\n".encode()
    url = "https://apis.roblox.com/assets/v1/assets" + (f"/{asset_id}" if asset_id else "")
    op = call("PATCH" if asset_id else "POST", url, body, f"multipart/form-data; boundary={b}")
    for _ in range(90):
        if op.get("done"):
            if "error" in op:
                raise SystemExit(f"{name}: {op['error']}")
            return op["response"]["assetId"]
        time.sleep(2)
        op = call("GET", "https://apis.roblox.com/assets/v1/" + op["path"])
    raise SystemExit(f"{name}: operation never finished")


files = sorted(glob.glob(os.path.join(HERE, folder, "*.wav")))
done = 0
for f in files:
    name = os.path.basename(f)[:-4]
    entry = f"{folder}/{name}"
    if only and name not in only:
        continue
    if name in update and entry in ids:
        new = "rbxassetid://" + str(upload(f, f"CL_{folder}_{name}"))  # first: a failed upload records nothing
        old_path = os.path.join(HERE, "ids_replaced.json")
        old = json.load(open(old_path)) if os.path.exists(old_path) else {}
        old.setdefault(entry, []).append(ids[entry])
        json.dump(old, open(old_path, "w"), indent=1, sort_keys=True)
        ids[entry] = new
        json.dump(ids, open(IDS, "w"), indent=1, sort_keys=True)
        print("REPLACED", entry, ids[entry], flush=True)
        continue
    if entry in ids:
        continue
    ids[entry] = "rbxassetid://" + str(upload(f, f"CL_{folder}_{name}"))
    json.dump(ids, open(IDS, "w"), indent=1, sort_keys=True)
    done += 1
    print("UPLOADED", entry, ids[entry], flush=True)
print("DONE", done, "new;", sum(1 for k in ids if k.startswith(folder + "/")), "in", folder)
