#!/usr/bin/env python3
import datetime
import json
import sys

path, first, last = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
width = int(sys.argv[4]) if len(sys.argv) > 4 else 260

def iso(ms):
    return datetime.datetime.fromtimestamp(ms / 1000, datetime.timezone.utc).strftime("%H:%M:%SZ")

with open(path, "r", errors="replace") as fh:
    for n, line in enumerate(fh, 1):
        if n < first:
            continue
        if n > last:
            break
        line = line.strip()
        if not line.startswith("{"):
            continue
        try:
            o = json.loads(line)
        except ValueError:
            continue
        t = o.get("type")
        if t in ("compaction_start", "compaction_end"):
            print(n, t, json.dumps({k: v for k, v in o.items() if k not in ("summary", "result")})[:300])
            continue
        if t != "message_end":
            continue
        m = o.get("message") or {}
        if m.get("role") != "assistant":
            continue
        ts = m.get("timestamp")
        for part in m.get("content") or []:
            if part.get("type") not in ("toolCall", "tool_use"):
                continue
            args = part.get("arguments") or part.get("input") or {}
            name = part.get("name")
            if name in ("read", "write", "edit"):
                brief = args.get("path", "")
                if name == "write":
                    brief += f" ({len(args.get('content', ''))} chars)"
            elif name == "eval":
                brief = (args.get("summary") or "") + " || " + (args.get("code") or "")[:width].replace("\n", " ")
            else:
                brief = json.dumps(args)[:width]
            print(n, iso(ts) if ts else "?", m.get("model"), name, "::", brief[:width + 200])
