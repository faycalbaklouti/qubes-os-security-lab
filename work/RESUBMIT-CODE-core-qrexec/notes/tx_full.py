#!/usr/bin/env python3
import datetime
import json
import sys

path, first, last = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
limit = int(sys.argv[4]) if len(sys.argv) > 4 else 6000
skip_write_content = len(sys.argv) > 5 and sys.argv[5] == "brief"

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
        ts = m.get("timestamp")
        print(f"######## line {n} {iso(ts) if ts else '?'} role={m.get('role')} model={m.get('model')} stop={m.get('stopReason')} tool={m.get('toolName')} err={m.get('isError')}")
        content = m.get("content")
        if isinstance(content, str):
            print(content[:limit])
            continue
        for part in content or []:
            kind = part.get("type")
            if kind == "text":
                print("[TEXT]", part.get("text", "")[:limit])
            elif kind == "thinking":
                print("[THINKING]", (part.get("thinking") or "")[:limit])
            elif kind in ("toolCall", "tool_use"):
                args = dict(part.get("arguments") or part.get("input") or {})
                if skip_write_content and part.get("name") == "write":
                    args["content"] = f"<{len(args.get('content', ''))} chars>"
                print("[CALL]", part.get("name"))
                for k, v in args.items():
                    text = v if isinstance(v, str) else json.dumps(v, indent=1)
                    print(f"  <{k}>")
                    print(text[:limit])
