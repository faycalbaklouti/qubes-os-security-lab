import json, collections, sys
c = collections.Counter(); first = {}; last = {}
for line in open(sys.argv[1], errors="replace"):
    try:
        ev = json.loads(line)
    except ValueError:
        continue
    if ev.get("type") == "message_end":
        m = ev.get("message") or {}
        if m.get("role") == "assistant":
            k = "%s/%s" % (m.get("provider"), m.get("model"))
            c[k] += 1
            ts = m.get("timestamp")
            first.setdefault(k, ts); last[k] = ts
for k, n in c.items():
    print(k, n, "first", first[k], "last", last[k])
