#!/usr/bin/python3
import os
import re
import sys

P = sys.argv[1]


def info(path):
    d = {}
    for line in open(path):
        k, _, v = line.rstrip("\n").partition("=")
        d[k] = v
    return d


def fold(summary, text):
    return "<details><summary>%s</summary>\n\n```\n%s\n```\n\n</details>\n" % (summary, text.rstrip("\n"))


out = []
for arm, title in (
    ("iso-as-released", "Before: R4.3.2 ISO as released, unattended install, then the installed disk read from a second boot"),
    ("main-build", "Before, same install with the installer built from main (also the reverted tree)"),
    ("changed-build", "After: same install with the installer built from the change"),
):
    base = os.path.join(P, "installs", arm)
    install = info(os.path.join(base, "install-boot.run.info"))
    inspect = info(os.path.join(base, "inspect-boot.run.info"))
    text = [
        "# install boot: %s to %s, %s" % (install["start"], install["end"], install["ended_by"]),
        "$ " + install["command"],
        "",
        "# second boot of the same installer: %s to %s, %s" % (inspect["start"], inspect["end"], inspect["ended_by"]),
        "$ " + inspect["command"],
        "",
        "# collect.log, written by media/inspect.sh in the second boot (complete)",
        open(os.path.join(base, "collect.log"), errors="replace").read().rstrip("\n"),
    ]
    out.append(fold(title, "\n".join(text)))

kt = []
for name, title in (
    ("1-base-main", "main"),
    ("2-branch-pr42", "the change"),
    ("3-reverted-pr42", "the change reverted"),
):
    kt.append("######## %s: %s.log" % (title, name))
    kt.append(open(os.path.join(P, "keytest", name + ".log"), errors="replace").read().rstrip("\n"))
    kt.append("")
out.append(fold("Regression for devel: the installer's own key import in a container, on R4.3 and devel qubes-release (main, the change, the change reverted)",
                "$ keytest/run.sh <built RPMs> <label> <expected key IDs>   (once per arm)\n\n" + "\n".join(kt)))

log = open(os.path.join(P, "build", "builder-job.log"), errors="replace").read().split("\n")
build = [line for line in log[:3]]
build += [line[:230] for line in log if re.search(r"^\+ \./qb |\[qb\] Running stages|Wrote: .*\.rpm|CI-BUILD", line)]
build += ["", "$ scripts/compare-built.sh: the builder job's RPMs against the rpmbuild RPMs that the stage-2 image was made from"]
build += open(os.path.join(P, "build", "files-compared.txt"), errors="replace").read().rstrip("\n").split("\n")
out.append(fold("Build: CI's prepare and build scripts (host-fc41) on the tested tree", "\n".join(build)))

path = os.path.join(P, "traces.md")
open(path, "w").write("\n".join(out))
print("traces.md: %d bytes" % os.path.getsize(path))
