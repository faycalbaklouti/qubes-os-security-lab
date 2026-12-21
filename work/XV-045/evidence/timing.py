
import json, os, sys, collections, datetime as dt
def ts(s): return dt.datetime.strptime(s.strip(), "%Y-%m-%dT%H:%M:%SZ")
for l in sys.argv[1:]:
    d = f"/srv/lanes/{l}"
    started = ts(open(f"{d}/started.at").read())
    ended = None
    if os.path.exists(f"{d}/ended.at"):
        try: ended = ts(open(f"{d}/ended.at").read())
        except Exception: ended = None
    if ended is None:
        ended = dt.datetime.fromtimestamp(os.path.getmtime(f"{d}/exit.code"), dt.UTC).replace(tzinfo=None)
    times = [ts(x.split("\t")[1]) for x in open(f"/srv/lanes/XV-045/scratch/lanes/{l}/LEDGER.times") if "\t" in x]
    first, last = min(times), max(times)
    distinct = len(set(times))
    types = collections.Counter(); models = collections.Counter()
    for line in open(f"{d}/out.jsonl", errors="replace"):
        try: o = json.loads(line)
        except Exception: continue
        t = o.get("type"); types[t] += 1
        if t == "message_end":
            m = o.get("message") or {}
            if m.get("role") == "assistant":
                models[(m.get("provider"), m.get("model"))] += 1
    print(f"{l}\trows={len(times)}\tdistinct={distinct}\tspan_s={(last-first).total_seconds():.0f}\tfirst={first:%H:%M:%S}Z\tlast={last:%H:%M:%S}Z\tsession={started:%H:%M:%S}Z-{ended:%H:%M:%S}Z\tsession_min={(ended-started).total_seconds()/60:.1f}\tinto_min={(first-started).total_seconds()/60:.1f}\tassistant_msgs={dict(models)}")
