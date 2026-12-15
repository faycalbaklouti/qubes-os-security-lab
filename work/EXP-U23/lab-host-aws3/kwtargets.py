#!/usr/bin/python3
"""List EXP-U23 calls whose target was a keyword (@dispvm..., @default) or an unknown name and were not refused by policy."""
import json
import sys
import xml.etree.ElementTree as ET

root = ET.parse("/var/lib/qubes/qubes.xml").getroot()
names = set()
for d in root.find("domains"):
    for p in d.findall("properties/property"):
        if p.get("name") == "name":
            names.add(p.text)
names.add("dom0")
for path in sys.argv[1:]:
    for line in open(path):
        r = json.loads(line)
        if "m" not in r or r.get("cls") in ("denied", "skipped-unsafe"):
            continue
        t = r["t"]
        if t.startswith("@") and t != "@adminvm" or (not t.startswith("uuid:") and not t.startswith("@") and t not in names):
            print(r["src"], r["phase"], r["m"], repr(t), repr(r.get("a")), r["cls"], repr(r.get("ohead", "")[:100]), repr(r.get("etail", "")[-80:]))
