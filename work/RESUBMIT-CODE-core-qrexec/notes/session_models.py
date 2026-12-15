#!/usr/bin/env python3
import collections
import datetime
import glob
import json
import os
import sys

base = "/root/.omo/agent/sessions/--srv-lanes-RESUBMIT-CODE-core-qrexec--"
path = os.environ.get("PI_SESSION_FILE") or sorted(glob.glob(base + "/*.jsonl"))[-1]
if len(sys.argv) > 1:
    path = sys.argv[1]

def iso(ms):
    return datetime.datetime.fromtimestamp(ms / 1000, datetime.timezone.utc).strftime("%H:%M:%SZ")

spans = []
events = []
for line in open(path, errors="replace"):
    try:
        ev = json.loads(line)
    except ValueError:
        continue
    kind = ev.get("type")
    if kind in ("model_change", "model_changed") or ev.get("customType") in ("model_switch", "refusal-fallback.applied"):
        events.append((ev.get("timestamp"), kind or ev.get("customType"), json.dumps({k: v for k, v in ev.items() if k in ("provider", "modelId", "model", "data", "content")})[:260]))
    m = ev.get("message") if isinstance(ev.get("message"), dict) else None
    if not m or m.get("role") != "assistant":
        continue
    key = f"{m.get('provider')}/{m.get('model')}"
    ts = m.get("timestamp")
    stop = m.get("stopReason")
    if spans and spans[-1]["key"] == key:
        spans[-1]["last"] = ts
        spans[-1]["count"] += 1
        spans[-1]["stops"][stop] += 1
    else:
        spans.append({"key": key, "first": ts, "last": ts, "count": 1, "stops": collections.Counter({stop: 1})})

print("session file:", os.path.basename(path))
for s in spans:
    print("SPAN", s["key"], iso(s["first"]), "->", iso(s["last"]), "messages", s["count"], dict(s["stops"]))
for ts, kind, brief in events:
    print("EVENT", ts, kind, brief)
families = {s["key"].split("/")[-1] for s in spans}
print("models seen:", sorted(families))
print("ONLY_CLAUDE_FABLE" if all("claude-fable-5-2" in s["key"] for s in spans) else "OTHER_MODEL_PRESENT")
