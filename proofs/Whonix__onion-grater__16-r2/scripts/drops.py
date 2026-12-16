#!/usr/bin/python3
"""Count the HS_DESC events onion-grater (--debug) dropped per workstation, and any it dropped from B's own onion or lookups."""
import json
import re
import sys

DDG = "duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad"
NX = "am55b27ihv7cj2kdnv5wqkk4imdg6p6266u5exmhggroakarxzkaamid"
for tag in sys.argv[2:]:
    d = sys.argv[1]
    b = json.load(open(f"{d}/{tag}.B.json"))
    own = {b["service_id"]} | ({DDG, NX} if "fetch" in b else set())
    drops = {"10.152.152.11": 0, "10.152.152.12": 0}
    own_dropped = []
    for line in open(f"{d}/{tag}.onion-grater.journal", errors="replace"):
        m = re.search(r"(10\.152\.152\.1[12]):\d+ \(filter: [^)]*\): dropped restricted HS_DESC event: (.*)", line)
        if not m:
            continue
        drops[m.group(1)] += 1
        if m.group(1) == "10.152.152.12" and any(a in m.group(2) for a in own):
            own_dropped.append(m.group(2)[:120])
    print(f"{tag}: dropped for A (10.152.152.11): {drops['10.152.152.11']}, for B (10.152.152.12): "
          f"{drops['10.152.152.12']}, of those about B's own onion or lookups: {len(own_dropped)}")
    for x in own_dropped:
        print("   ", x)
