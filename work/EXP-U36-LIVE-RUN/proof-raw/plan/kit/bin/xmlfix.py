#!/usr/bin/python3
import shutil
import subprocess
import sys
import time

from lxml import etree

PATH = "/var/lib/qubes/qubes.xml"
BACKUP_DIR = "/root/e2e/EXP-U36-VER-GPT2"


def main():
    state = subprocess.run(
        ["systemctl", "is-active", "qubesd"], capture_output=True, text=True
    ).stdout.strip()
    if state not in ("failed", "inactive"):
        sys.exit(f"qubesd is {state}; run this only while qubesd is failed or stopped")
    backup = f"{BACKUP_DIR}/qubes.xml.before-fix-{int(time.time())}"
    shutil.copy2(PATH, backup)
    tree = etree.parse(PATH)
    root = tree.getroot()
    classes = {
        d.findtext("properties/property[@name='name']"): d.get("class")
        for d in root.iter("domain")
    }
    fixed = []
    for domain in root.iter("domain"):
        if domain.get("class") != "DispVM":
            continue
        stored = domain.find("properties/property[@name='active_template']")
        if stored is not None and classes.get(stored.text) == "TemplateVM":
            fixed.append(domain.findtext("properties/property[@name='name']"))
            stored.getparent().remove(stored)
    tree.write(PATH, encoding="utf-8", xml_declaration=True)
    print(f"backup={backup}; removed the stored active_template from: {fixed}")


if __name__ == "__main__":
    main()
