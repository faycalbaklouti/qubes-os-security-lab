#!/usr/bin/env python3
import sys

patch, tracker = sys.argv[1], sys.argv[2]
files, path, lines, no_eol = {}, None, [], False


def flush():
    if path:
        files[path] = "\n".join(lines) + ("" if no_eol else "\n")


for line in open(patch).read().split("\n"):
    if line.startswith("diff --git "):
        flush()
        path, lines, no_eol = None, [], False
    elif line.startswith("+++ b/"):
        path = line[6:]
    elif line.startswith("\\ No newline at end of file"):
        no_eol = True
    elif path and line.startswith("+"):
        lines.append(line[1:])
flush()
for p, text in files.items():
    open(f"{tracker}/{p}", "w").write(text)
    print("restored", p, len(text))
