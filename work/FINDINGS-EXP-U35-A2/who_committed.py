import json
import sys

NEEDLES = sys.argv[2:]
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
            if not isinstance(part, dict) or part.get("type") != "toolCall":
                continue
            args = json.dumps(part.get("arguments"))
            if "commit" not in args:
                continue
            for needle in NEEDLES:
                if needle in args:
                    print(m.get("model"), "|", needle)
