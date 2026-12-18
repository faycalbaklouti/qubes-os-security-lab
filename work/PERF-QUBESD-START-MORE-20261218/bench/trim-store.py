#!/usr/bin/python3
"""Write a copy of qubes.xml that keeps every qube except the e2e-pqs-* clones
beyond the first ones, so that the copy holds N qubes.

usage: trim-store.py <qubes.xml> <N> <out.xml>

For the lab, whose 316 qubes are 16 of the image plus 300 halted clones: N=116
keeps 100 clones, N=16 keeps none. Only for loading in offline mode.
"""
import sys

import lxml.etree

src, total, out = sys.argv[1], int(sys.argv[2]), sys.argv[3]
tree = lxml.etree.parse(src)
domains = tree.find("domains")
nodes = domains.findall("domain")
clones = [n for n in nodes if (n.findtext("properties/property[@name='name']") or "").startswith("e2e-pqs-")]
keep = total - (len(nodes) - len(clones))
for node in sorted(clones, key=lambda n: n.findtext("properties/property[@name='name']"))[max(keep, 0):]:
    domains.remove(node)
tree.write(out, xml_declaration=True, encoding="utf-8")
print("WROTE", out, len(domains.findall("domain")), "qubes")
