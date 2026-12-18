#!/usr/bin/env python3
import re
import subprocess
import sys

T = sys.argv[1]
folders = sys.argv[2:]
for f in folders:
    out = subprocess.run(
        ["git", "-C", T, "grep", "-n", "-F", f, "--", ":!work/", ":!ops/", ":!proofs/" + f + "/"],
        capture_output=True, text=True).stdout
    print("=== " + f)
    for line in out.splitlines():
        path, _, rest = line.partition(":")
        lineno, _, text = rest.partition(":")
        anchors = sorted(set(re.findall(re.escape(f) + r"/README\.md(#[A-Za-z0-9_-]+)", text)))
        i = text.find(f)
        snippet = text[max(0, i - 80): i + len(f) + 60].replace("\n", " ")
        print("  %s:%s %s %s" % (path, lineno, ("anchors=" + ",".join(anchors)) if anchors else "", snippet))
