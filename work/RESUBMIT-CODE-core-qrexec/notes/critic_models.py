#!/usr/bin/env python3
import collections
import glob
import json
import os

base = "/root/.omo/agent/sessions"
dirs = sorted(d for d in os.listdir(base) if "RESUBMIT-CODE-core-qrexec-263" in d)
print("critic session dirs:", len(dirs))
for d in dirs:
    for path in sorted(glob.glob(os.path.join(base, d, "*.jsonl"))):
        models = collections.Counter()
        stops = collections.Counter()
        first = last = None
        for line in open(path, errors="replace"):
            try:
                ev = json.loads(line)
            except ValueError:
                continue
            m = ev.get("message") if isinstance(ev.get("message"), dict) else None
            if not m or m.get("role") != "assistant":
                continue
            models[f"{m.get('provider')}/{m.get('model')}"] += 1
            stops[m.get("stopReason")] += 1
            ts = m.get("timestamp")
            first = first or ts
            last = ts
        print(d.replace("--srv-lanes-council-", "").strip("-"), dict(models), dict(stops))
