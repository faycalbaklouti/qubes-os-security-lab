import re
import sys

import pyte

path, cols, rows = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
screen = pyte.HistoryScreen(cols, rows, history=1000000, ratio=0.001)
stream = pyte.ByteStream(screen)
stream.feed(open(path, "rb").read())

def text(line):
    return "".join(line[x].data for x in range(cols)).rstrip()

lines = [text(line) for line in screen.history.top] + [screen.display[y].rstrip() for y in range(rows)]
counts = {}
for name in ("version_find_latest", "version_test_gt", "version_test_numeric"):
    counts[name] = sum(1 for l in lines if f"{name}() is deprecated" in l)
counts["Running %post scriptlet: anti-evil-maid"] = sum(1 for l in lines if re.search(r"Running %post(trans)? scriptlet: (anti-evil-maid|kernel)", l))
counts["total visible+scrollback lines"] = len(lines)
for k, v in counts.items():
    print(f"{k}: {v}")
