#!/usr/bin/env python3
"""EXP-U27-ver: fill a planned PR body from its template and the published proof folder.
usage: build-pr.py TEMPLATE PROOF_DIR PROOF_URL OUT [KEY=FILE ...]
@TABLE@ is the first Markdown table of PROOF_DIR/README.md, @PROOF@ the permalink, @TRACES@ the
content of PROOF_DIR/traces.md; every other @KEY@ comes from the KEY=FILE arguments."""
import re
import sys

template, proof_dir, url, out = sys.argv[1:5]
extra = dict(a.split("=", 1) for a in sys.argv[5:])

lines = open(proof_dir + "/README.md").read().split("\n")
start = next(i for i, l in enumerate(lines) if l.startswith("|"))
end = start
while end < len(lines) and lines[end].startswith("|"):
    end += 1
subst = {"TABLE": "\n".join(lines[start:end]), "PROOF": url, "TRACES": open(proof_dir + "/traces.md").read().strip()}
for key, path in extra.items():
    subst[key] = open(path).read().strip()

body = open(template).read()
for key, value in subst.items():
    body = body.replace("@%s@" % key, value)
left = re.findall(r"@[A-Z_]+@", body)
if left:
    sys.exit("placeholders left: %s" % left)
if len(body) > 65000:
    sys.exit("body is %d characters, over GitHub's limit" % len(body))
open(out, "w").write(body)
print("%s: %d characters" % (out, len(body)))
