#!/usr/bin/env python3
"""Run the qubes.GetDate dom0 RPC script from CertainLach/nixos-qubes the way
qrexec calls it and compare with upstream qubes-core-admin behaviour.

qrexec passes the service argument as $1: "qubes.GetDate" -> no argument
(Windows tools call this), "qubes.GetDate+nanoseconds" -> $1="nanoseconds"
(qvm-sync-clock in Linux qubes calls this). Upstream returns seconds for the
first and nanoseconds for the second.

Usage: test_getdate.py <repo-checkout>
"""
import os
import re
import subprocess
import sys
import tempfile

repo = sys.argv[1]
nix = open(os.path.join(
    repo, "pkgs/development/python-modules/qubes-core-admin/default.nix")).read()
m = re.search(r'writeShellScript "qubes.GetDate" \'\'\n(.*?)\n  \'\';', nix, re.S)
assert m, "getDateRpc not found"
body = "\n".join(l[4:] if l.startswith("    ") else l for l in m.group(1).split("\n"))
assert "${" not in body, "unexpected Nix interpolation"

SEC = re.compile(r"^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\+00:00\n$")
NS = re.compile(r"^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d,\d{9}\+00:00\n$")
cases = [
    ("qubes.GetDate", [], SEC),
    ("qubes.GetDate+nanoseconds", ["nanoseconds"], NS),
]
with tempfile.TemporaryDirectory() as d:
    script = os.path.join(d, "qubes.GetDate")
    with open(script, "w") as f:
        f.write("#!/bin/bash\n" + body + "\n")
    os.chmod(script, 0o755)
    fails = 0
    for name, args, want in cases:
        p = subprocess.run([script] + args, capture_output=True, text=True)
        ok = p.returncode == 0 and want.match(p.stdout) is not None
        fails += not ok
        print("%-28s rc=%d stdout=%r stderr=%r -> %s" % (
            name, p.returncode, p.stdout, p.stderr.strip(),
            "PASS" if ok else "FAIL"))
print("RESULT:", "PASS" if fails == 0 else "FAIL (%d)" % fails)
sys.exit(1 if fails else 0)
