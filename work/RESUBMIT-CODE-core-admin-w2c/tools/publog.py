#!/usr/bin/env python3
"""Copy a lab log for publication: the lane's qube names become role names, the
lab's working directory becomes /root/test, and the list of the lab's other
qubes that qvm-backup prints is replaced by one line.

Usage: publog.py SRC DST
"""
import re
import sys

NAMES = [
    ("e2e-w2c-dest", "backup-target"),
    ("e2e-w2c-src", "filepool-qube"),
    ("e2e-w2c-ok", "small-qube"),
    ("e2e-w2c-big", "big-qube"),
    ("e2e-w2c-usb", "backend"),
    ("e2e-w2c-fe", "frontend"),
    ("e2e-w2c-pool", "test-file-pool"),
    ("/root/e2e/w2c", "/root/test"),
    ("e2e-w2c-", "test-"),
    ("supported-rpc.w2c-", "supported-rpc.test-"),
    ("qubes of other lanes", "other qubes of the lab"),
]
OURS = {new for _old, new in NAMES[:6]}


def convert(text):
    for old, new in NAMES:
        text = text.replace(old, new)
    out = []
    skipping = False
    skipped = 0
    for line in text.replace("\r", "\n").split("\n"):
        if line.startswith("Making a backup..."):
            continue
        if skipping:
            if re.match(r"^ - \S+$", line):
                if line[3:] not in OURS:
                    skipped += 1
                    continue
                out.append(line)
                continue
            out.append(" [%d other qubes of the lab, not shown]" % skipped)
            skipping = False
        if line.startswith("VMs not selected for backup:"):
            skipping = True
            skipped = 0
        out.append(line)
    text = "\n".join(out)
    return re.sub(r"\n{3,}", "\n\n", text)


def main():
    src, dst = sys.argv[1:3]
    with open(src, encoding="utf-8", errors="replace") as handle:
        text = convert(handle.read())
    leftover = sorted(set(re.findall(r"e2e-[a-z0-9]+-[a-z0-9-]+", text)))
    with open(dst, "w", encoding="utf-8") as handle:
        handle.write(text if text.endswith("\n") else text + "\n")
    if leftover:
        print("%s: names left: %s" % (dst, " ".join(leftover)))


if __name__ == "__main__":
    main()
