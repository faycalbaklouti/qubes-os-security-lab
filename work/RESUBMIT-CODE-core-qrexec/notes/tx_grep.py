#!/usr/bin/env python3
import datetime
import json
import re
import sys

path, pattern, first, last = sys.argv[1], re.compile(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
width = int(sys.argv[5]) if len(sys.argv) > 5 else 400

def iso(ms):
    return datetime.datetime.fromtimestamp(ms / 1000, datetime.timezone.utc).strftime("%H:%M:%SZ")

def texts(m):
    content = m.get("content")
    if isinstance(content, str):
        yield "text", content
        return
    for part in content or []:
        kind = part.get("type")
        if kind == "text":
            yield "text", part.get("text", "")
        elif kind == "thinking":
            yield "thinking", part.get("thinking") or ""
        elif kind in ("toolCall", "tool_use"):
            args = part.get("arguments") or part.get("input") or {}
            yield "call:" + str(part.get("name")), json.dumps(args)

with open(path, "r", errors="replace") as fh:
    for n, line in enumerate(fh, 1):
        if n < first:
            continue
        if n > last:
            break
        if '"message_end"' not in line[:60]:
            continue
        try:
            o = json.loads(line)
        except ValueError:
            continue
        if o.get("type") != "message_end":
            continue
        m = o.get("message") or {}
        ts = m.get("timestamp")
        for kind, text in texts(m):
            for hit in pattern.finditer(text):
                a, b = max(0, hit.start() - width), min(len(text), hit.end() + width)
                print(f"--- line {n} {iso(ts) if ts else '?'} {m.get('role')} {kind}")
                print(text[a:b].replace("\\n", "\n"))
                break
