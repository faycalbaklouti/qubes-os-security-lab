import json, hashlib, sys
p = "/srv/qubes-lab/runs/completion-20261212/RESUBMIT-ATTRIB/attribution.json"
raw = open(p, "rb").read()
print("sha256", hashlib.sha256(raw).hexdigest(), "bytes", len(raw))
d = json.loads(raw)
print("top type", type(d).__name__, "len", len(d))
if isinstance(d, dict):
    print("top keys", list(d.keys())[:20])
def walk(o, path, out):
    if isinstance(o, dict):
        s = json.dumps(o)
        if ("11414" in s or "qubes-core-admin#1033" in s or "pull/1033" in s) and not any(isinstance(v, (dict, list)) and ("11414" in json.dumps(v) or "pull/1033" in json.dumps(v) or "qubes-core-admin#1033" in json.dumps(v)) for v in o.values()):
            out.append((path, o))
        for k, v in o.items():
            walk(v, path + "/" + str(k), out)
    elif isinstance(o, list):
        for i, v in enumerate(o):
            walk(v, path + "[%d]" % i, out)
out = []
walk(d, "", out)
print("leaf objects mentioning either item:", len(out))
for path, o in out:
    print("=====", path)
    print(json.dumps(o, indent=1, ensure_ascii=False)[:6000])
