#!/usr/bin/env python3
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import build_proofs  # noqa: E402

SENSITIVE = re.compile(r"\bi-0[0-9a-f]{8,17}\b|\b(?:\d{1,3}\.){3}\d{1,3}\b|ghp_[A-Za-z0-9]{20,}|BEGIN [A-Z ]*PRIVATE KEY|syt_[A-Za-z0-9_]{20,}")

hits = 0
for root in sys.argv[1:]:
    paths = [Path(root)] if Path(root).is_file() else sorted(p for p in Path(root).rglob("*") if p.is_file())
    for path in paths:
        text = path.read_text(encoding="utf-8", errors="replace")
        for number, line in enumerate(text.splitlines(), 1):
            for match in SENSITIVE.finditer(line):
                token = match.group(0)
                if re.fullmatch(r"(?:\d{1,3}\.){3}\d{1,3}", token) and not build_proofs.looks_like_ip(line, match):
                    continue
                hits += 1
                print(f"{path}:{number}: {token}")
print(f"sensitive tokens: {hits}")
