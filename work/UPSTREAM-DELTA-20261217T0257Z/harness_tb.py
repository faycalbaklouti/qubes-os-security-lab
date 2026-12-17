import types, base64, importlib.util, io, json, os, struct, sys, tempfile, glob
spec = importlib.util.spec_from_file_location("host", "ud-host.py"); host = importlib.util.module_from_spec(spec); spec.loader.exec_module(host)
seen = []
stub = os.path.abspath("stub.sh")
open(stub, "w").write('#!/bin/sh\nfor a in "$@"; do printf "%s\\n" "$a"; done > "$STUB_OUT"; ls -A "$(dirname "$1")" >> "$STUB_OUT"\n'); os.chmod(stub, 0o755)
host.COMMANDS = {"open-in-dvm": [stub], "send-to-vm": [stub]}
def run(msg):
    raw = json.dumps(msg).encode()
    sys.stdin = types.SimpleNamespace(buffer=io.BytesIO(struct.pack("<I", len(raw)) + raw))
    out = io.BytesIO(); sys.stdout = types.SimpleNamespace(buffer=out)
    os.environ["STUB_OUT"] = os.path.abspath("stub.out")
    if os.path.exists("stub.out"): os.remove("stub.out")
    host.main(); sys.stdout = sys.__stdout__; sys.stdin = sys.__stdin__
    b = out.getvalue(); reply = json.loads(b[4:]) if b else None
    args = open("stub.out").read().splitlines() if os.path.exists("stub.out") else []
    return reply, args
d = base64.b64encode(b"x").decode()
names = ["../../../../tmp/ud-escape", "/etc/passwd", "..", ".bashrc", "-rf", "a\\b", "evil\nname.pdf", " .. ", "", None, "dup.txt", "dup.txt", "x"*300, "nul\x00byte", "\u202egnp.exe"]
before = set(glob.glob("/tmp/*"))
for n in names:
    r, a = run({"action": "open-in-dvm", "files": [{"name": n, "data": d}]})
    print(repr(n)[:40], "->", r, [x.split('/')[-1][:40] if x.startswith('/') else x[:40] for x in a][:3], "abs" if a and a[0].startswith('/') else "")
r, a = run({"action": "send-to-vm", "files": [{"name": "dup.txt", "data": d}, {"name": "dup.txt", "data": d}, {"name": "sub/dup.txt", "data": d}]}); print("dups ->", r, a)
for m in [{"action": "rm", "files": [{"name": "a", "data": d}]}, {"action": "__class__", "files": []}, {"action": "open-in-dvm", "files": []}, {"action": "open-in-dvm", "files": [{"name": "a", "data": "!!notb64"}]}, {"action": "open-in-dvm", "files": ["str"]}]:
    print(json.dumps(m)[:60], "->", run(m)[0])
after = set(glob.glob("/tmp/*"))
print("escaped files:", [p for p in after - before if "ud-escape" in p or "qubes-attachment-" in p])
