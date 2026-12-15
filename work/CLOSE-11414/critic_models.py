import collections, glob, json, os, sys

item, rnd = sys.argv[1], sys.argv[2]
base = "/root/.omo/agent/sessions"
for d in sorted(glob.glob("%s/--srv-lanes-council-%s-round-%s-work-*--" % (base, item, rnd))):
    tag = d.split("-work-", 1)[1].rstrip("-")
    counts = collections.Counter()
    stops = collections.Counter()
    for f in glob.glob(os.path.join(d, "*.jsonl")):
        for line in open(f, errors="replace"):
            try:
                ev = json.loads(line)
            except ValueError:
                continue
            msg = ev.get("message") if isinstance(ev, dict) else None
            if isinstance(msg, dict) and msg.get("role") == "assistant":
                counts["%s/%s" % (msg.get("provider"), msg.get("model"))] += 1
                stops[str(msg.get("stopReason"))] += 1
    print(tag, dict(counts), "stopReasons", dict(stops))
