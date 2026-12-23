"""CrimeLife's bridge from disk to an open Studio window (2026-12-24), over the same official Studio MCP server Claude uses
(OBT's _tools/mcp.py and luau_check.py). The window is found by its name, never by a kept id.

  studio.py run FILE.luau [Edit|Server|Client]     runs a file, prints what it returns
  studio.py push NAME.luau ...                     CityScripts/NAME.luau into the place (Edit); a new one is made (a ModuleScript)
  studio.py pull DIR NAME.luau ...                 the live source into DIR (outside the mirror), to merge with: git merge-file
  studio.py drift NAME.luau ...                    same | theirs (Studio changed since the last commit) | ours | new

push refuses a script that does not compile, and one that somebody changed in Studio since the mirror's last commit: pull and
merge first, then MERGED=DIR studio.py push ... (a script counts as merged while Studio still has the source in DIR).
WINDOW="Crew Look Lab" studio.py ...               another window (default: Crimelife city)
"""
import json, os, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE); SCRIPTS = ROOT + "/CityScripts/"
OBT = ROOT + "/../studio-mirror/_tools"
sys.path.insert(0, OBT)


def mcp(name, args):
    r = subprocess.run([sys.executable, OBT + "/mcp.py", json.dumps([[name, args]])], capture_output=True, text=True, timeout=600)
    return r.stdout.strip()


def window():
    want = os.environ.get("WINDOW", "Crimelife city")
    found = [s for s in json.loads(mcp("list_roblox_studios", {}))["studios"] if want.lower() in (s.get("name") or s.get("file") or "").lower()]
    assert len(found) == 1, f"{len(found)} windows named {want}"
    return found[0]["id"]


def run(code, model="Edit"):
    return mcp("execute_luau", {"studio_id": window(), "datamodel_type": model, "code": code})


def quoted(text):
    eq = "=" * 8
    return f"[{eq}[\n{text}]{eq}]"


def path(name):  # "ReplicatedStorage.Crew.Config.luau" -> its segments
    return os.path.basename(name).removesuffix(".luau").split(".")


SUM = "local function sum(s) local a, b = 1, 0 for i = 1, #s do a = (a + s:byte(i)) % 65521 b = (b + a) % 65521 end return `{#s}:{b * 65536 + a}` end\n"


def adler(text):
    import zlib
    b = text.encode()
    return f"{len(b)}:{zlib.adler32(b)}"


def live(names):
    code = SUM + "local out = {}\n"
    for n in names:
        s = path(n)
        code += f"do local n = game:GetService({json.dumps(s[0])}) for _, x in {{{', '.join(map(json.dumps, s[1:]))}}} do n = n and n:FindFirstChild(x) end table.insert(out, if n then sum(n.Source) else 'none') end\n"
    return dict(zip(names, run(code + "return table.concat(out, '\\n')").split("\n")))


def drift(names):
    out = {}
    for n, there in live(names).items():
        ours = adler(open(SCRIPTS + n).read())
        base = subprocess.run(["git", "-C", ROOT, "show", "HEAD:CityScripts/" + n], capture_output=True, text=True)
        merged = os.path.join(os.environ.get("MERGED", ""), n)
        if os.environ.get("MERGED") and os.path.exists(merged) and there == adler(open(merged).read()):
            out[n] = "same" if there == ours else "ours"
            continue
        out[n] = "new" if there == "none" else "same" if there == ours else "ours" if base.returncode == 0 and there == adler(base.stdout) else "theirs"
    return out


def push(names):
    import luau_check
    os.environ["STUDIO_ID"] = window()  # (its default is OBT's window)
    bad = luau_check.check([SCRIPTS + n for n in names])
    if bad != "compiles":
        sys.exit("NOT pushed: " + bad)
    state = drift(names)
    theirs = [n for n, s in state.items() if s == "theirs"]
    if theirs:
        sys.exit("NOT pushed, changed in Studio since the last commit: " + ", ".join(theirs))
    code = "local CHS = game:GetService('ChangeHistoryService') local id = CHS:TryBeginRecording('push scripts')\n"
    for n in names:
        s = path(n)
        code += (f"do local n = game:GetService({json.dumps(s[0])}) for _, x in {{{', '.join(map(json.dumps, s[1:-1]))}}} do n = n:FindFirstChild(x) end\n"
                 f"local m = n:FindFirstChild({json.dumps(s[-1])}) or Instance.new('ModuleScript') m.Name = {json.dumps(s[-1])} m.Source = {quoted(open(SCRIPTS + n).read())} m.Parent = n end\n")
    print(run(code + "if id then CHS:FinishRecording(id, Enum.FinishRecordingOperation.Commit) end return 'pushed'"))
    print(drift(names))


if __name__ == "__main__":
    what, rest = sys.argv[1], sys.argv[2:]
    if what == "run":
        print(run(open(rest[0]).read(), rest[1] if len(rest) > 1 else "Edit"))
    elif what == "pull":
        for n in map(os.path.basename, rest[1:]):
            s = path(n)
            text = run(f"local n = game:GetService({json.dumps(s[0])}) for _, x in {{{', '.join(map(json.dumps, s[1:]))}}} do n = n:FindFirstChild(x) end return n.Source")
            if live([n])[n] != adler(text):
                text += "\n"  # (the bridge trims the last line end)
            assert live([n])[n] == adler(text), n
            open(os.path.join(rest[0], n), "w").write(text)
    elif what == "push":
        push([os.path.basename(n) for n in rest])
    elif what == "drift":
        for n, s in drift([os.path.basename(n) for n in rest]).items():
            print(f"{s:7}{n}")
