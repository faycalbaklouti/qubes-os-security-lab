#!/usr/bin/python3
"""Print the sha256 of qubes.xml files with the tags of each qube sorted.

usage: xml-canon.py <qubes.xml>...

qubesd writes a qube's tags from a set, so their order changes between
processes; everything else is compared as written.
"""
import hashlib
import sys

import lxml.etree

parser = lxml.etree.XMLParser(remove_blank_text=True)
for path in sys.argv[1:]:
    tree = lxml.etree.parse(path, parser)
    for tags in tree.iter("tags"):
        ordered = sorted(tags, key=lambda tag: tag.get("name"))
        for tag in ordered:
            tags.append(tag)
    canon = lxml.etree.tostring(tree, method="c14n")
    print(hashlib.sha256(canon).hexdigest(), path)
