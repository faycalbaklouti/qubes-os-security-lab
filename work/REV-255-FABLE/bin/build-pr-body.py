#!/usr/bin/env python3
import sys

lane = sys.argv[1]
visible = open(lane + "/pr-body-visible.md").read().strip()
folds = open(lane + "/pr-body-folds.md").read().strip()
trailer = open(lane + "/pr-body-trailer.md").read().strip()
body = visible + "\n\n" + folds + "\n\n" + trailer + "\n"
open(lane + "/pr-body.md", "w").write(body)
print("pr-body.md: %d characters (GitHub limit 65536), %d folds" % (len(body), body.count("<details>")))
if body.count("<details>") != body.count("</details>"):
    sys.exit("unbalanced folds")
