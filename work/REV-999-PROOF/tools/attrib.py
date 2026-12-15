import json
d = json.load(open("/srv/qubes-lab/runs/completion-20261212/RESUBMIT-ATTRIB/attribution.json"))
print(type(d).__name__, list(d)[:10] if isinstance(d, dict) else len(d))
def walk(o):
    if isinstance(o, dict):
        if o.get("item") == "QubesOS/qubes-core-admin#999" or o.get("url", "").endswith("qubes-core-admin/pull/999"):
            print(json.dumps(o, indent=1))
        else:
            for v in o.values(): walk(v)
    elif isinstance(o, list):
        for v in o: walk(v)
walk(d)
