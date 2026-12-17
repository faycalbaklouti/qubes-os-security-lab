#!/usr/bin/python3
import sys

from lxml import etree


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else "/var/lib/qubes/qubes.xml"
    root = etree.parse(path).getroot()
    classes = {
        d.findtext("properties/property[@name='name']"): d.get("class")
        for d in root.iter("domain")
    }
    found = 0
    for domain in root.iter("domain"):
        stored = domain.find("properties/property[@name='active_template']")
        if stored is None:
            continue
        found += 1
        name = domain.findtext("properties/property[@name='name']")
        print(
            f"XML {path}: {domain.get('class')} {name} stores "
            f"active_template={stored.text} "
            f"(class of {stored.text}: {classes.get(stored.text)})"
        )
    if not found:
        print(f"XML {path}: no qube stores an active_template property")


if __name__ == "__main__":
    main()
