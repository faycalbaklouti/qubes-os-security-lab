#!/usr/bin/env python3
# Readable copy of the upgrade tool's terminal output: control codes removed, progress lines dropped.
import re
import sys

raw = open(sys.argv[1], "rb").read().decode("utf-8", "replace")
raw = re.sub(r"\x1b\[[0-9;?]*[A-Za-z]", "", raw)
raw = re.sub(r"\x1b[()][A-Za-z0-9]", "", raw).replace("\r\n", "\n")
out, dropped = [], 0
for line in raw.split("\n"):
    line = line.split("\r")[-1].rstrip()
    if re.match(r"^\[\s*\d+/\d+\]", line) or re.search(r"\d+% \|", line) or re.search(r"\|\s+[\d.]+ +[kMG]?i?B", line):
        dropped += 1
        continue
    if not line and (not out or not out[-1]):
        continue
    out.append(line)
sys.stdout.write("\n".join(out) + "\n")
sys.stderr.write("clean-log: %d lines kept, %d progress lines dropped\n" % (len(out), dropped))
