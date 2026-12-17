import json, sys
d = json.load(open(sys.argv[1]))
items = d.get("items", d) if isinstance(d, dict) else d
print("taken_at", d.get("taken_at") if isinstance(d, dict) else "?", "items", len(items))
keys = ("xsa", "p2m", "iommu", "gfn", "physmap", "xen 4.22", "xen-4.22", "rdevel")
for i in items:
    t = (i.get("title") or "").lower()
    if any(k in t for k in keys):
        print(i.get("url"), "|", i.get("type"), "|", i.get("title"))
