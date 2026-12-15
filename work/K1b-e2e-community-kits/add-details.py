#!/usr/bin/python3
# Append verbatim test traces in <details> blocks to a kit's pr.md, before the final disclosure line.
import sys, re
pr, blocks = sys.argv[1], sys.argv[2:]
text = open(pr).read()
tail = "\nWritten with AI assistance.\n"
assert text.endswith(tail.lstrip("\n")) or text.rstrip().endswith("Written with AI assistance.")
body = text.rstrip()[: -len("Written with AI assistance.")].rstrip() + "\n"
body = re.sub(r"\n<details>.*", "\n", body, flags=re.S).rstrip() + "\n"
out = [body]
for b in blocks:
    summary, path = b.rsplit("=", 1)
    data = open(path, "rb").read().decode("utf-8", "replace")
    data = data.replace("\x00", "\\0")
    data = re.sub(r"\x1b\[[0-9;]*m", "", data)
    data = "".join(c if c in "\n\t" or ord(c) >= 32 else "^%c" % (ord(c) + 64) for c in data)
    fence = "````" if "```" in data else "```"
    out.append(f"\n<details><summary>{summary}</summary>\n\n{fence}\n{data.rstrip()}\n{fence}\n\n</details>\n")
out.append("\nWritten with AI assistance.\n")
open(pr, "w").write("".join(out))
print(pr, len("".join(out)), "bytes")
