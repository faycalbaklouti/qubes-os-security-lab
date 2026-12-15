"""Cut the one traceback of the patched run's qubesd journal, with the two lines before it, through the
DEDUP lane's own sanitizer. usage: mk_tb.py <dst>"""
import sys

sys.path.insert(0, "/srv/lanes/REV-999-PROOF/raw/scripts")
from sanitize import clean

SRC = "/srv/lanes/REV-999-PROOF/raw/live-raw/journal-patched.txt"
src = open(SRC, errors="replace").read().splitlines()
assert sum("Traceback" in l for l in src) == 1
i = next(n for n, l in enumerate(src) if "Traceback" in l)
proc = src[i].split("]: ")[0] + "]: "
j = i
while j < len(src) and src[j].startswith(proc):
    j += 1
keep = src[i - 2 : j]
out = clean("\n".join(keep))
open(sys.argv[1], "w").write(out)
print(out)
left = [w for w in ("perf3bm", "e2e-", "REV-999", "/srv/lanes", "aws") if w in out]
print("lines", len(keep), "leftover", left)
