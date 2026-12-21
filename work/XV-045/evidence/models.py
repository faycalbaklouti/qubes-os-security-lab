
import json, os, sys, collections, datetime
lanes = sys.argv[1:]
for l in lanes:
    d = f"/srv/lanes/{l}"
    if not os.path.isdir(d):
        print(l, "NO LANE DIR"); continue
    files = sorted(os.listdir(d))
    started = open(f"{d}/started.at").read().strip() if os.path.exists(f"{d}/started.at") else "?"
    ex = None
    for name in ("exit.code",):
        p = f"{d}/{name}"
        if os.path.exists(p):
            ex = (open(p).read().strip(), datetime.datetime.utcfromtimestamp(os.path.getmtime(p)).strftime("%Y-%m-%dT%H:%M:%SZ"))
    models = collections.Counter()
    first_ts = last_ts = None
    n = 0
    p = f"{d}/out.jsonl"
    if os.path.exists(p):
        for line in open(p, errors="replace"):
            line=line.strip()
            if not line: continue
            try: o = json.loads(line)
            except Exception: continue
            n += 1
            def walk(x):
                if isinstance(x, dict):
                    if x.get("role") == "assistant" and ("model" in x or "provider" in x):
                        models[(x.get("provider"), x.get("model"))] += 1
                        return
                    for v in x.values(): walk(v)
                elif isinstance(x, list):
                    for v in x: walk(v)
            walk(o)
    conf = open(f"{d}/lane.conf").read().strip() if os.path.exists(f"{d}/lane.conf") else "?"
    fam = open(f"{d}/family.note").read().strip()[:200] if os.path.exists(f"{d}/family.note") else ""
    print(l, "| conf:", conf, "| started:", started, "| exit:", ex, "| jsonl lines:", n, "| models:", dict(models), "| files:", ",".join(files)[:300])
    if fam: print("   family.note:", fam)
