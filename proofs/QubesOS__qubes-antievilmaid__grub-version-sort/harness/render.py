import sys

import pyte

path, cols, rows, out = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
screen = pyte.HistoryScreen(cols, rows, history=1000000, ratio=0.001)
pyte.ByteStream(screen).feed(open(path, "rb").read())
lines = ["".join(line[x].data for x in range(cols)).rstrip() for line in screen.history.top]
lines += [screen.display[y].rstrip() for y in range(rows)]
open(out, "w").write("\n".join(lines) + "\n")
