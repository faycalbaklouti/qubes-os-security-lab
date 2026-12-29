import sys

patch, note = sys.argv[1], sys.argv[2]
lines = open(patch).read().split("\n")
idx = lines.index("---")
text = open(note).read().rstrip("\n").split("\n")
lines[idx + 1:idx + 1] = [""] + text + [""]
open(patch, "w").write("\n".join(lines))
