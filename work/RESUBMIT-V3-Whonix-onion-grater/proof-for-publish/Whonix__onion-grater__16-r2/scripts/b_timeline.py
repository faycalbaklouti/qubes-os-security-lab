import collections
import json
import sys

for path in sys.argv[1:]:
    b = json.load(open(path))
    sid = b["service_id"]
    steps = {s["name"]: s["t"] for s in b["steps"] if s["name"] in ("add_onion", "del_onion")}
    own = [e for e in b["events"] if e["address"] == sid]
    c = collections.Counter(e["action"] for e in own)
    last = max((e["t"] for e in own), default=None)
    print(path.split("/")[-1], dict(c), "add_onion at", steps.get("add_onion"), "del_onion at", steps.get("del_onion"), "last own event at", last)
