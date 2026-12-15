#!/usr/bin/env python3
"""Two questions about the edit to the existing test_006_auto_expire_rules.

1. Is the edit forced? Run main's unchanged qubes/tests/firewall.py against the revised code.
2. Is `fw.rules = list(rules)` needed, or would main's `fw.rules = rules` do? Run the revised test with the alias,
   once on the revised code and once with save() not dropping expired rules from self.rules (the "no-purge" variant
   of arms.py): a test that still passes there cannot notice that the purge is missing.

usage: probe_test006.py   (on the lane host; tests run in the Fedora 41 container, in a throwaway worktree)
"""
import os
import re
import shutil
import subprocess

W = "/srv/lanes/REV-999-DEDUP/tmp/work"
REV = f"{W}/rev"
ARM = f"{W}/arm006"
FW, TFW = "qubes/firewall.py", "qubes/tests/firewall.py"
FILES = [FW, "qubes/vm/mix/net.py", TFW, "qubes/tests/vm/mix/net.py"]
COPY, ALIAS = "        fw.rules = list(rules)\n", "        fw.rules = rules\n"


def sh(cmd):
    return subprocess.run(cmd, shell=True, capture_output=True, text=True)


def replace(path, old, new):
    p = os.path.join(ARM, path)
    s = open(p).read()
    assert s.count(old) == 1, (path, old, s.count(old))
    open(p, "w").write(s.replace(old, new))


def from_main(path):
    r = sh(f"git -C {W}/qca show origin/main:{path}")
    assert r.returncode == 0, r.stderr
    open(os.path.join(ARM, path), "w").write(r.stdout)


def no_purge():
    replace(FW, "            rules.append(rule)\n            xml_rule = lxml.etree.Element(\"rule\")", "            xml_rule = lxml.etree.Element(\"rule\")")
    replace(FW, "            xml_rules.append(xml_rule)\n        self.rules = rules\n", "            xml_rules.append(xml_rule)\n")
    replace(FW, "        xml_rules = lxml.etree.Element(\"rules\")\n        rules = []\n", "        xml_rules = lxml.etree.Element(\"rules\")\n")


CASES = [
    ("main's test file on the revised code", lambda: from_main(TFW)),
    ("revised test and code, as shipped", lambda: None),
    ("revised test with the alias `fw.rules = rules`, revised code", lambda: replace(TFW, COPY, ALIAS)),
    ("as shipped, but save() keeps expired rules in self.rules", no_purge),
    ("alias `fw.rules = rules`, and save() keeps expired rules in self.rules", lambda: (replace(TFW, COPY, ALIAS), no_purge())),
]

sh(f"git -C {W}/qca worktree remove --force {ARM}")
r = sh(f"git -C {W}/qca worktree add --detach {ARM} origin/main")
assert r.returncode == 0, r.stderr
print("revised commit:", sh(f"git -C {REV} rev-parse HEAD").stdout.strip(), "| main:", sh(f"git -C {ARM} rev-parse HEAD").stdout.strip())
for desc, change in CASES:
    for f in FILES:
        shutil.copy(os.path.join(REV, f), os.path.join(ARM, f))
    change()
    cmd = ("podman exec -w /w/arm006 -e QUBES_TEST_SKIP_DEP=1 -e PYTHONPATH=test-packages:/opt/qubes-core-qrexec rev999-fc41 "
           "timeout 300 ./run-tests -q -p no:cacheprovider -rfE qubes/tests/firewall.py -k test_006_auto_expire_rules")
    out = sh(cmd + " 2>&1").stdout
    summary = [l for l in out.splitlines() if re.search(r"\d+ (passed|failed|error)", l)]
    why = [l.strip() for l in out.splitlines() if l.startswith("E ")][:2]
    print(f"== {desc}\n   {summary[-1] if summary else '?'}" + ("".join("\n   " + w for w in why) if why else ""), flush=True)
sh(f"git -C {W}/qca worktree remove --force {ARM}")
print("PROBE-DONE")
