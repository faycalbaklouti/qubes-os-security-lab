#!/usr/bin/python3
"""EXP-U28: same listing as the page's step 7 xmlstarlet command:
concat(.//property[@name="name"], " ", .//feature[@name="backup-path"]) for every //domain"""
import sys, xml.etree.ElementTree as E
root = E.parse(sys.argv[1]).getroot()
for d in root.iter("domain"):
    n = d.find(".//property[@name='name']")
    p = d.find(".//feature[@name='backup-path']")
    print(((n.text or "") if n is not None else "") + " " + ((p.text or "") if p is not None else ""))
