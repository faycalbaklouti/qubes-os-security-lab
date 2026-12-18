import json
import sys

needle = sys.argv[2]
with open(sys.argv[1]) as f:
    for line in f:
        try:
            o = json.loads(line)
        except ValueError:
            continue
        if o.get("type") != "message_end":
            continue
        m = o.get("message") or {}
        if m.get("role") != "assistant":
            continue
        for part in m.get("content") or []:
            if isinstance(part, dict) and part.get("type") == "toolCall" and needle in json.dumps(part.get("arguments")):
                print(m.get("model"), part.get("name"), o.get("timestamp") or m.get("timestamp") or "")
