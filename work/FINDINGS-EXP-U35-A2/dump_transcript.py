import json
import sys

src, dst = sys.argv[1], sys.argv[2]
n = 0
with open(src) as f, open(dst, "w") as out:
    for line in f:
        try:
            o = json.loads(line)
        except ValueError:
            continue
        if o.get("type") != "message_end":
            continue
        m = o.get("message") or {}
        role = m.get("role")
        cont = m.get("content")
        if role == "assistant":
            out.write("[model=%s provider=%s]\n" % (m.get("model"), m.get("provider")))
        if not isinstance(cont, list):
            continue
        for part in cont:
            kind = part.get("type")
            if kind == "toolCall":
                n += 1
                out.write("\n=== CALL %d\n" % n)
                out.write(json.dumps(part.get("arguments"))[:8000] + "\n")
            elif kind == "text" and role == "toolResult":
                out.write("--- RESULT\n" + part.get("text", "")[:40000] + "\n")
            elif kind == "text" and role == "assistant":
                out.write("--- ASSISTANT TEXT\n" + part.get("text", "")[:4000] + "\n")
print(n)
