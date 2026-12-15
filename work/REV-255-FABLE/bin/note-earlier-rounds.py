#!/usr/bin/env python3
import sys

council = "/srv/lanes/council/REV-255-FABLE"
note = ("Note added when the lane closed (2026-12-14): the quotes in these answers show each text as it stood after "
        "this round. Later rounds changed some of that wording. The final texts are `commit-message.txt`, "
        "`reply.md`, `pr-title.txt` and `pr-body.md` in the lane folder, and the last round on each is named "
        "in the lane's `SUMMARY.md`.")
for rnd in sys.argv[1:]:
    path = "%s/round-%s/RESPONSES.md" % (council, rnd)
    text = open(path).read()
    if "Note added when the lane closed" in text:
        print("round %s: note already there" % rnd)
        continue
    lines = text.split("\n")
    if not lines[0].startswith("# "):
        sys.exit("round %s: no title line" % rnd)
    lines[1:1] = ["", note]
    open(path, "w").write("\n".join(lines))
    print("round %s: note added" % rnd)
