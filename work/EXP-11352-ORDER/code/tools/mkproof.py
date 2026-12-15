#!/usr/bin/python3
"""Build the publishable proof folder from the raw run logs.

usage: mkproof.py RAW_DIR OUT_DIR
Copies every text file under RAW_DIR into OUT_DIR, replacing the lab's qube and
host names with role names (the mapping is written to OUT_DIR/NAMES.md), and
refuses to finish if a lab name is still present afterwards.
"""
import os
import re
import shutil
import sys

ROLES = [
    ("e2e-11352o-dfw", "disp-firewall"),
    ("e2e-11352o-fw2", "firewall-2"),
    ("e2e-11352o-fw", "firewall"),
    ("e2e-11352o-up", "upstream"),
    ("e2e-11352o-c1", "client"),
    ("e2e-11352o-dvm", "disp-template"),
    ("e2e-11352o-tpl", "test-template"),
    ("perf3bm", "bare-metal-host"),
    ("/root/e2e/EXP-11352-ORDER", "/root/test"),
    ("EXP-11352-ORDER", "start-up-and-shutdown"),
    ("EXP-U27-ver", "earlier-proof"),
    ("u27v-fail", "fail-flag"),
    ("50-e2e-slow-start", "50-slow-start"),
    ("e2e-slow-start", "slow-start"),
    ("/usr/libexec/e2e-11352", "/usr/libexec/probe-test"),
    ("e2e-probe", "probe"),
]
LEFTOVER = re.compile(r"e2e-11352o|perf3bm|EXP-[0-9A-Z]|u27v|e2e-[a-z0-9]+|/root/e2e")

raw, out = sys.argv[1], sys.argv[2]
shutil.rmtree(out, ignore_errors=True)
bad = []
for root, _dirs, files in os.walk(raw):
    for name in files:
        src = os.path.join(root, name)
        rel = os.path.relpath(src, raw)
        for old, new in ROLES:
            rel = rel.replace(old, new)
        dst = os.path.join(out, rel)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        try:
            text = open(src, encoding="utf-8").read()
        except UnicodeDecodeError:
            continue
        for old, new in ROLES:
            text = text.replace(old, new)
        if LEFTOVER.search(text):
            bad.append(rel)
        with open(dst, "w", encoding="utf-8") as f:
            f.write(text)
with open(os.path.join(out, "NAMES.md"), "w") as f:
    f.write("# Names used in these logs\n\nThe test ran on a shared bare-metal Qubes OS 4.3.2 machine, so the qubes had\n"
            "unique names there. In this folder they carry role names:\n\n| Role name | What it is |\n|---|---|\n"
            "| `client` | the qube whose rules allow one UDP destination and drop the rest; it sends the probe traffic |\n"
            "| `firewall` | the firewall qube (the role of sys-firewall): an app qube that provides network |\n"
            "| `firewall-2` | a second firewall qube, for the netvm-change cases |\n"
            "| `disp-firewall` | a named disposable firewall qube (how sys-firewall is often set up) |\n"
            "| `disp-template` | its disposable template |\n"
            "| `upstream` | the firewall qubes' net qube (the role of sys-net); it records what got through |\n"
            "| `test-template` | a clone of fedora-44-xfce with the probe unit added; every test qube uses it |\n"
            "| `bare-metal-host` | the test machine's dom0 |\n\n"
            "Test files carry plain names here as well: the probe unit `probe.service`, the slow-start hook\n"
            "`50-slow-start`, and the start-failure injector's flag `/rw/config/fail-flag` (the injector comes\n"
            "from the earlier proof linked in the README and names it `earlier-proof` in its error message).\n")
if bad:
    print("lab names left in:", ", ".join(sorted(bad)))
    sys.exit(1)
print("ok:", sum(len(f) for _r, _d, f in os.walk(out)), "files in", out)
