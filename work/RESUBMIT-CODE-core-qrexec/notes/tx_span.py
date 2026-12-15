#!/usr/bin/env python3
import json
import sys
import datetime

path, first, last = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
limit = int(sys.argv[4]) if len(sys.argv) > 4 else 1500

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
        if o.get("type") != "message_end":
            continue
        m = o.get("message") or {}
        role = m.get("role")
        ts = m.get("timestamp")
        head = f"--- line {n} {iso(ts) if ts else '?'} role={role} model={m.get('model')} stop={m.get('stopReason')} tool={m.get('toolName')}"
        print(head)
        content = m.get("content")
        if isinstance(content, str):
            print("  TEXT:", content[:limit])
            continue
        for part in content or []:
            kind = part.get("type")
            if kind == "text":
                print("  TEXT:", part.get("text", "")[:limit])
            elif kind in ("toolCall", "tool_use"):
                args = part.get("arguments") or part.get("input") or {}
                print("  CALL:", part.get("name"), json.dumps(args)[:limit])
            elif kind == "thinking":
                print("  THINKING:", (part.get("thinking") or "")[:300].replace("\n", " "))
