#!/usr/bin/python3
"""Write a copy of qubes.xml with halted clones of one AppVM, up to N qubes.

usage: synth-store.py <qubes.xml> <source AppVM> <N> <out.xml>

Each clone is the source's <domain> node with a new qid, name
(e2e-pqs-xml-NNN), UUID and volume ids, without the source's explicit netvm
(so it uses the default net qube, as a qube made with qvm-create). The domains
are written in the order qubesd saves them (dom0 first, then by name). Only
for loading in offline mode: nothing is created on the system.
"""
import copy
import sys
import uuid

import lxml.etree

src, source_name, total, out = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4]
tree = lxml.etree.parse(src)
domains = tree.find("domains")
nodes = domains.findall("domain")
source = next(
    n for n in nodes if n.findtext("properties/property[@name='name']") == source_name
)
next_qid = 1 + max(
    int(n.findtext("properties/property[@name='qid']") or 0) for n in nodes
)
for i in range(total - len(nodes)):
    clone = copy.deepcopy(source)
    name = "e2e-pqs-xml-%03d" % i
    qid = next_qid + i
    clone.set("id", "domain-%d" % qid)
    props = clone.find("properties")
    for prop in list(props):
        key = prop.get("name")
        if key == "name":
            prop.text = name
        elif key == "qid":
            prop.text = str(qid)
        elif key == "uuid":
            prop.text = str(uuid.uuid4())
        elif key == "netvm":
            props.remove(prop)
    for vol in clone.iter("volume"):
        vol.set("vid", vol.get("vid").replace("vm-%s-" % source_name, "vm-%s-" % name))
    domains.append(clone)
ordered = sorted(
    domains.findall("domain"),
    key=lambda n: (
        n.get("class") != "AdminVM",
        n.findtext("properties/property[@name='name']") or "",
    ),
)
for node in ordered:
    domains.append(node)
tree.write(out, xml_declaration=True, encoding="utf-8")
print("WROTE", out, len(domains.findall("domain")), "qubes")
