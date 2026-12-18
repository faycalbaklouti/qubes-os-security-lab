#!/usr/bin/python3
"""Copy SRC_DIR to DST_DIR with lab identifiers replaced by role names."""
import os
import re
import shutil
import sys

MAP = [
    ("/root/e2e/FORUM-TB-FREEZE-20261218", "/root/lab"),
    ("/srv/lanes/FORUM-TB-FREEZE-20261218", "~/lab"),
    ("FORUM-TB-FREEZE-20261218", "lab"),
    ("FORUM-TB-FREEZE", "lab"),
    ("e2e-forum-tb-freeze", "lab"),
    ("e2e-tbf-dbg-dvm-nl", "ws-dvm-debug-nolayout"),
    ("e2e-tbf-dbg-dvm2", "ws-dvm-debug-tor-2"),
    ("e2e-tbf-dbg-dvm", "ws-dvm-debug-tor"),
    ("e2e-tbf-ws-dbg", "ws-template-debug"),
    ("e2e-tbf-ws-ff", "ws-template-firefox-esr"),
    ("e2e-tbf-ws1200", "ws-template-1200"),
    ("e2e-tbf-dvm-nolb", "ws-dvm-noletterbox"),
    ("e2e-tbf-dvm-net", "ws-dvm-tor"),
    ("e2e-tbf-dvm-log", "ws-dvm-log"),
    ("e2e-tbf-dvm1200", "ws-dvm-1200"),
    ("e2e-tbf-dvm-ff", "ws-dvm-firefox-esr"),
    ("e2e-tbf-dvm-hw", "ws-dvm-nosoftrender"),
    ("e2e-tbf-dvm-nl", "ws-dvm-nolayout"),
    ("e2e-tbf-deb-dvm", "debian-dvm"),
    ("e2e-tbf-deb", "debian-template"),
    ("e2e-tbf-dvm", "ws-dvm"),
    ("e2e-tbf-gw2", "gw-tor"),
    ("e2e-tbf-gw", "gw-offline"),
    ("e2e-tbf-ws", "ws-template"),
    ("e2e-tbf-probe1", "probe"),
    ("e2e-tbf", "tbf"),
    ("perf2bm", "test-machine"),
]
TEXT = (".py", ".sh", ".md", ".txt", ".jsonl", ".json", ".log", ".out")


def clean(text):
    for old, new in MAP:
        text = text.replace(old, new)
    return re.sub(r"\b(?:\d{1,3}\.){3}\d{1,3}\b",
                  lambda m: m.group(0) if m.group(0).startswith(("10.137.", "127.", "0.")) else "x.x.x.x", text)


def main(src, dst):
    for root, _, files in os.walk(src):
        for name in files:
            s = os.path.join(root, name)
            d = os.path.join(dst, clean(os.path.relpath(s, src)))
            os.makedirs(os.path.dirname(d), exist_ok=True)
            if name.endswith(TEXT):
                with open(s, errors="replace") as f:
                    data = clean(f.read())
                with open(d, "w") as f:
                    f.write(data)
            else:
                shutil.copy2(s, d)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
