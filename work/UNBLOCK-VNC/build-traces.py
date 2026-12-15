#!/usr/bin/python3
import os
import sys

pd = sys.argv[1]


def log(name):
    with open(os.path.join(pd, name), encoding="utf-8") as f:
        text = f.read().strip("\n")
    if "```" in text:
        sys.exit("%s contains a code fence; cannot fold it safely" % name)
    return text


blocks = [
    ("Before: stock qubes-gui-vnc 4.3.21, fresh boot with a NetVM attached",
     [("bash run-phase.sh stock; bash local-check.sh stock", "stock.log")]),
    ("After: the diff applied to qubes-run-x11vnc in the template, fresh boot with a NetVM attached",
     [("bash prep-patched.sh", "prep-patched.log"),
      ("bash run-phase.sh patched; bash local-check.sh patched", "patched.log")]),
]
out = []
for summary, runs in blocks:
    out.append("<details><summary>%s</summary>\n" % summary)
    out.append("```text")
    for cmd, name in runs:
        out.append("[dom0]# %s" % cmd)
        out.append(log(name))
    out.append("```\n")
    out.append("</details>\n")
with open(os.path.join(pd, "traces.md"), "w", encoding="utf-8") as f:
    f.write("\n".join(out))
print("traces.md: %d bytes" % os.path.getsize(os.path.join(pd, "traces.md")))
