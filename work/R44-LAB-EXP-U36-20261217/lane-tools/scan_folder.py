#!/usr/bin/env python3
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import public_scan as ps

LAB_NAMES = re.compile(r"(?i)\b(?:ip-\d+-\d+-\d+-\d+|aws[234]?\b|e2e1|perf2bm|<local-dispvm>|qdb-test|qperf|lanes4|ns\d{6,8}|i-[0-9a-f]{8,17})")
root = Path(sys.argv[1])
allowed_names = set(sys.argv[2:])
hits = 0
for f in sorted(p for p in root.rglob("*") if p.is_file()):
    try:
        text = f.read_text(errors="replace")
    except OSError:
        continue
    for n, line in enumerate(text.splitlines(), 1):
        kinds = [k for k, rx in {**ps.SECRETS, **ps.IDENTIFIERS}.items() if re.search(rx, line)]
        for ip in ps.IPV4.findall(line):
            if ip not in ps.ALLOWED_VALUES and not ip.startswith(("0.", "127.")) and all(0 <= int(x) <= 255 for x in ip.split(".")):
                kinds.append(f"ipv4 {ps.masked(ip)}")
        for name in LAB_NAMES.findall(line):
            if name.lower() not in allowed_names:
                kinds.append(f"lab-name {name}")
        for k in kinds:
            hits += 1
            print(f"{k}\t{f.relative_to(root)}:{n}")
print(f"SCAN {root}: {hits} hits")
sys.exit(1 if hits else 0)
