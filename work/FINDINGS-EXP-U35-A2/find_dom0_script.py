import json

with open("/srv/lanes/EXP-U35-ver/out.jsonl") as f:
    for line in f:
        try:
            o = json.loads(line)
        except ValueError:
            continue
        if o.get("type") != "message_end":
            continue
        content = (o.get("message") or {}).get("content")
        if not isinstance(content, list):
            continue
        for part in content:
            if not isinstance(part, dict) or part.get("type") != "toolCall":
                continue
            code = (part.get("arguments") or {}).get("code", "")
            start = code.find("dom0_sh = r'''")
            if start < 0:
                continue
            end = code.find("'''", start + 14)
            print(code[start + 14:end])
            raise SystemExit
