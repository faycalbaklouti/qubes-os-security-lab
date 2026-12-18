#!/usr/bin/python3
"""Write a copy of qubes.xml with N qubes behind one firewall qube.

usage: synth-store2.py <qubes.xml> <source AppVM> <N> <out.xml>

Adds two halted clones of the source AppVM as a net qube (e2e-pqm-net,
provides_network, no netvm) and a firewall qube (e2e-pqm-fw, provides_network,
netvm e2e-pqm-net), makes the firewall qube default_netvm, then adds plain
AppVM clones (e2e-pqm-xml-NNN) that use the default netvm, up to N qubes in
all, like most qubes of a system behind sys-firewall. Clones get a new qid,
name, UUID and volume ids, and lose template_for_dispvms, netvm and features.
Domains are written in the order qubesd saves them (dom0 first, then by name).
Only for loading in offline mode: nothing is created on the system.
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
qid = 1 + max(int(n.findtext("properties/property[@name='qid']") or 0) for n in nodes)


def clone(name, props):
    global qid
    node = copy.deepcopy(source)
    node.set("id", "domain-%d" % qid)
    pnode = node.find("properties")
    for prop in list(pnode):
        key = prop.get("name")
        if key in ("template_for_dispvms", "netvm", "provides_network"):
            pnode.remove(prop)
        elif key == "name":
            prop.text = name
        elif key == "qid":
            prop.text = str(qid)
        elif key == "uuid":
            prop.text = str(uuid.uuid4())
    for key, value in props.items():
        prop = lxml.etree.SubElement(pnode, "property", name=key)
        prop.text = value
    features = node.find("features")
    if features is not None:
        for feature in list(features):
            features.remove(feature)
    for vol in node.iter("volume"):
        if vol.get("vid"):
            vol.set("vid", vol.get("vid").replace("vm-%s-" % source_name, "vm-%s-" % name))
    domains.append(node)
    qid += 1


clone("e2e-pqm-net", {"provides_network": "True", "netvm": ""})
clone("e2e-pqm-fw", {"provides_network": "True", "netvm": "e2e-pqm-net"})
glob = tree.find("properties")
for prop in glob.findall("property[@name='default_netvm']"):
    glob.remove(prop)
lxml.etree.SubElement(glob, "property", name="default_netvm").text = "e2e-pqm-fw"
for i in range(total - len(domains.findall("domain"))):
    clone("e2e-pqm-xml-%03d" % i, {})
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
