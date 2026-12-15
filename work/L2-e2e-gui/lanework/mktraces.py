#!/usr/bin/python3
"""mktraces.py <spec.json> : build traces.md from raw logs. spec: {"out": path, "intro": str,
 "blocks": [{"summary": str, "file": path, "start": marker, "end": marker-or-null, "cmd": "commands shown first"}]}"""
import json, sys, re
spec = json.load(open(sys.argv[1]))
ansi = re.compile(r'\x1b\[[0-9;]*[A-Za-z]')
out = [spec.get("intro", ""), ""]
for b in spec["blocks"]:
    text = ansi.sub('', open(b["file"], errors="replace").read())
    s = text.index(b["start"]) if b.get("start") else 0
    e = text.index(b["end"], s + 1) if b.get("end") else len(text)
    body = text[s:e].rstrip("\n")
    if b.get("cmd"):
        body = b["cmd"].rstrip("\n") + "\n\n" + body
    if b.get("save"):
        open(b["save"], "w").write(body + "\n")
    fence = "````" if "```" in body else "```"
    out += [f"<details><summary>{b['summary']}</summary>", "", fence, body, fence, "", "</details>", ""]
open(spec["out"], "w").write("\n".join(out))
print(spec["out"], len("\n".join(out)), "bytes")
