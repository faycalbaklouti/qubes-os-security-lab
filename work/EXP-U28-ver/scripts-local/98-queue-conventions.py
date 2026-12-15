import json, glob, collections
c = collections.Counter()
for d in ("items", "claimed", "done", "held"):
    for f in glob.glob(d + "/*.json"):
        try: m = json.load(open(f))
        except Exception as e: c[("unparsable", d)] += 1; continue
        v = m.get("not_before", "<absent>")
        k = "<absent>" if v == "<absent>" else ("null" if v is None else ("empty string" if v == "" else ("iso string" if isinstance(v, str) else type(v).__name__)))
        c[(k, d)] += 1
for k, n in sorted(c.items()): print("  %-14s %-8s %d" % (k[0], k[1], n))
keys = collections.Counter()
for f in glob.glob("items/*.json") + glob.glob("done/*.json"):
    try: keys.update(json.load(open(f)).keys())
    except Exception: pass
print("  keys seen:", ", ".join("%s=%d" % kv for kv in keys.most_common(24)))
