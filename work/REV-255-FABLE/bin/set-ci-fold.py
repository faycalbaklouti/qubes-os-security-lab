#!/usr/bin/env python3
import re
import sys

lane = sys.argv[1]
folds = open(lane + "/pr-body-folds.md").read()
log = open(lane + "/logs/30-ci-checks.txt").read().rstrip("\n")
if "```" in log:
    sys.exit("the log has a code fence")
new = ("<details><summary>CI commands on this commit</summary>\n\n```\n"
       "# the repository's CI commands (black, pylint, mypy, pytest) in a Fedora 41 container, each printed before its output\n"
       "# run before signing: signing changes the commit ID in the first line, not the tree\n"
       + log + "\n```\n\n</details>")
pattern = re.compile(r"<details><summary>CI commands on this (?:tree|commit)</summary>.*?</details>", re.S)
if len(pattern.findall(folds)) != 1:
    sys.exit("CI fold not found exactly once")
open(lane + "/pr-body-folds.md", "w").write(pattern.sub(lambda m: new, folds))
print("CI fold replaced: %d characters" % len(new))
