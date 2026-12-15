import json, sys, time
path, want = sys.argv[1], sys.argv[2]
def ts(ms):
    return time.strftime("%H:%M:%S", time.gmtime(ms / 1000)) if isinstance(ms, (int, float)) else str(ms)
prev = None
for line in open(path, errors="replace"):
    try:
        ev = json.loads(line)
    except ValueError:
        continue
    if ev.get("type") != "message_end":
        continue
    m = ev.get("message") or {}
    if m.get("role") != "assistant":
        continue
    key = "%s/%s" % (m.get("provider"), m.get("model"))
    if prev is not None and key != prev:
        print("== switch %s -> %s at %s UTC" % (prev, key, ts(m.get("timestamp"))))
    prev = key
    if want not in key:
        continue
    print("--", ts(m.get("timestamp")), key, "stop=%s" % m.get("stopReason"))
    for part in m.get("content") or []:
        if not isinstance(part, dict):
            continue
        t = part.get("type")
        if t == "text":
            print("   text:", (part.get("text") or "").strip().replace("\n", " ")[:400])
        elif t in ("toolCall", "tool_use", "tool_call"):
            args = part.get("arguments") or part.get("input") or {}
            s = json.dumps(args, ensure_ascii=False)
            print("   tool:", part.get("name"), "|", s[:700].replace("\\n", " "))
        elif t == "thinking":
            print("   thinking: %d chars" % len(part.get("thinking") or ""))
        else:
            print("   part:", t)
