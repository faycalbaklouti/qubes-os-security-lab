import json, collections, sys
c = collections.Counter()
for line in open(sys.argv[1], errors="replace"):
    try:
        ev = json.loads(line)
    except ValueError:
        continue
    if ev.get("type") == "message_end":
        m = ev.get("message") or {}
        if m.get("role") == "assistant":
            c[str(m.get("model") or m.get("provider") or "?")] += 1
print(dict(c))
