import json, sys, collections
c = collections.Counter()
for line in open(sys.argv[1], errors="replace"):
    try:
        e = json.loads(line)
    except Exception:
        continue
    msg = e.get("message") if isinstance(e, dict) else None
    if isinstance(msg, dict) and msg.get("role") == "assistant":
        c[(msg.get("provider") or e.get("provider") or "?") + "/" + (msg.get("model") or e.get("model") or "?")] += 1
    elif isinstance(e, dict) and e.get("role") == "assistant":
        c[(e.get("provider") or "?") + "/" + (e.get("model") or "?")] += 1
for k, v in c.most_common():
    print(v, k)
