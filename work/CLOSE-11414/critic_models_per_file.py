import collections, glob, json, os, sys, time

item, rnd = sys.argv[1], sys.argv[2]
base = "/root/.omo/agent/sessions"
def ts(ms):
    return time.strftime("%H:%M:%S", time.gmtime(ms / 1000)) if isinstance(ms, (int, float)) else "?"
for d in sorted(glob.glob("%s/--srv-lanes-council-%s-round-%s-work-*--" % (base, item, rnd))):
    tag = d.split("-work-", 1)[1].rstrip("-")
    for f in sorted(glob.glob(os.path.join(d, "*.jsonl"))):
        counts, stops, times = collections.Counter(), collections.Counter(), []
        for line in open(f, errors="replace"):
            try:
                ev = json.loads(line)
            except ValueError:
                continue
            msg = ev.get("message") if isinstance(ev, dict) else None
            if isinstance(msg, dict) and msg.get("role") == "assistant":
                counts["%s/%s" % (msg.get("provider"), msg.get("model"))] += 1
                stops[str(msg.get("stopReason"))] += 1
                if isinstance(msg.get("timestamp"), (int, float)):
                    times.append(msg["timestamp"])
        span = "%s-%s UTC" % (ts(min(times)), ts(max(times))) if times else "no assistant message"
        print(tag, "|", span, "|", dict(counts), "| stopReasons", dict(stops))
