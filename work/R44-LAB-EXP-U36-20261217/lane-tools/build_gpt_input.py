#!/usr/bin/env python3
import json
import re
import sys
from pathlib import Path

earlier_input, config_path, out_path = sys.argv[1:4]
config = json.loads(Path(config_path).read_text())


def rule_sections(text):
    rules, current, start = {}, None, None
    lines = text.splitlines()
    for i, line in enumerate(lines):
        heading = re.match(r"^## (EXP-U36-0\d)$", line)
        if heading:
            current = heading.group(1)
        elif current and line.startswith("### Decision rule"):
            start = i + 1
        elif current and line.startswith("### Recorded output"):
            rules[current] = "\n".join(lines[start:i]).strip()
    return rules


rules = rule_sections(Path(earlier_input).read_text())
parts = [f"# {config['title']}", "", config["instruction"], "", config["facts"], ""]
for item in config["items"]:
    parts += [f"## {item['id']}", ""]
    if item.get("questions"):
        parts += ["### Questions", "", item["questions"].strip(), ""]
    else:
        parts += ["### Decision rule (from the test plan)", "", rules[item["id"]], ""]
    parts += ["### Recorded output", ""]
    for label, path in item["logs"]:
        body = Path(path).read_text(errors="replace").rstrip("\n")
        parts += [f"#### {label}", "", "```text", body, "```", ""]
Path(out_path).write_text("\n".join(parts))
print(f"wrote {out_path}: {len(parts)} blocks, {Path(out_path).stat().st_size} bytes")
