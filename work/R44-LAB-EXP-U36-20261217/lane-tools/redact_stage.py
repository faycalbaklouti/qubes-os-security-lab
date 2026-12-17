#!/usr/bin/env python3
import re
import sys
from pathlib import Path

root = Path(sys.argv[1])
RULES = [
    (re.compile(r"\bip-10-77-1-179\b"), "virt-host"),
    (re.compile(r"\(IP: [0-9a-fA-F:.]+\)"), "(IP: removed)"),
    (re.compile(r"\baws-u36v-mux\b"), "u36v-mux"),
    (re.compile(r"ssh-ed25519 AAAA[0-9A-Za-z+/=]+"), "ssh-ed25519 KEY-REMOVED"),
    (re.compile(r"audited upstream clones on aws\b"), "audited upstream clones on the lab host"),
]
changed = []
for f in sorted(p for p in root.rglob("*") if p.is_file() and p.suffix != ".png"):
    text = f.read_text(errors="surrogateescape")
    new = text
    for rx, repl in RULES:
        new = rx.sub(repl, new)
    if new != text:
        f.write_text(new, errors="surrogateescape")
        changed.append(str(f.relative_to(root)))
print("redacted:", changed)
