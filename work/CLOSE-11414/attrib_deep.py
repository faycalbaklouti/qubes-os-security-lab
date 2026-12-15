import json
d = json.load(open("/srv/qubes-lab/runs/completion-20261212/RESUBMIT-ATTRIB/attribution.json"))
print("generated", d.get("generated"), "| lane", d.get("lane"))
print("items type", type(d["items"]).__name__, "len", len(d["items"]))
da = d["deep_attrib"]
print("deep_attrib type", type(da).__name__, "len", len(da))
if isinstance(da, dict):
    print("deep keys", list(da.keys())[:40])
    for k, v in da.items():
        s = json.dumps(v)
        print("--", k, type(v).__name__, len(s), "bytes")
        if isinstance(v, (str, int, float)) or len(s) < 600:
            print("   ", s[:600])
def find(o, path):
    hits = []
    if isinstance(o, dict):
        for k, v in o.items():
            if str(k) in ("234", "236"):
                hits.append((path + "/" + str(k), v))
            hits += find(v, path + "/" + str(k))
    elif isinstance(o, list):
        for i, v in enumerate(o):
            if isinstance(v, dict) and (v.get("index") in (234, 236) or v.get("idx") in (234, 236) or v.get("n") in (234, 236) or str(v.get("item", "")).endswith(("qubes-issues#11414", "qubes-core-admin#1033"))):
                hits.append((path + "[%d]" % i, v))
            hits += find(v, path + "[%d]" % i)
    return hits
for p, v in find(da, "/deep_attrib"):
    print("=====", p)
    print(json.dumps(v, indent=1, ensure_ascii=False)[:5000])
it = d["items"]
seq = it if isinstance(it, list) else list(it.values())
for i, v in enumerate(seq):
    s = json.dumps(v)
    if "11414" in s or "core-admin/pull/1033" in s or "qubes-core-admin#1033" in s:
        print("===== items", i)
        print(json.dumps(v, indent=1, ensure_ascii=False)[:3000])
print("notes:")
for n in d["notes"]:
    print(" -", n)
