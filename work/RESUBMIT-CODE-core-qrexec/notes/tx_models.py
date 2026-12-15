#!/usr/bin/env python3
import collections
import json
import sys

path = sys.argv[1]
spans = []
events = []
shapes = collections.Counter()
with open(path, "r", errors="replace") as fh:
    for n, line in enumerate(fh, 1):
        line = line.strip()
        if not line.startswith("{"):
            continue
        try:
            o = json.loads(line)
        except ValueError:
            continue
        t = o.get("type")
        if t in ("model_changed", "retry_fallback_applied", "retry_fallback_succeeded",
                 "auto_retry_start", "auto_retry_end", "agent_start", "agent_end",
                 "compaction_start", "compaction_end", "thinking_level_changed"):
            brief = {k: v for k, v in o.items() if k not in ("messages", "summary", "result")}
            events.append((n, json.dumps(brief)[:600]))
        if t != "message_end":
            continue
        m = o.get("message") or {}
        shapes[tuple(sorted(m.keys()))] += 1
        if m.get("role") != "assistant":
            continue
        key = (m.get("provider"), m.get("model"))
        ts = m.get("timestamp")
        stop = m.get("stopReason")
        if spans and spans[-1]["key"] == key:
            spans[-1]["last"] = (n, ts)
            spans[-1]["count"] += 1
            spans[-1]["stops"][stop] += 1
        else:
            spans.append({"key": key, "first": (n, ts), "last": (n, ts), "count": 1,
                          "stops": collections.Counter({stop: 1})})

for shape, count in shapes.most_common(6):
    print("message_end shape", count, shape)
for s in spans:
    print("SPAN", s["key"], "first", s["first"], "last", s["last"], "count", s["count"], dict(s["stops"]))
print("EVENTS")
for n, e in events:
    print(n, e)
