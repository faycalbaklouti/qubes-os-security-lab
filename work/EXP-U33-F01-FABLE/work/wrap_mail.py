#!/usr/bin/env python3
import re
import sys
import textwrap

WIDTH = 72
KEEP = re.compile(r"^(?:  \S|     \S|\[\d+\] |Models used:|Written with AI assistance\.$|PROOF_URL$|https?://)")
ITEM = re.compile(r"^(\d+\. )")


def wrap(block):
    lines = block.split("\n")
    out = []
    for line in lines:
        if KEEP.match(line) or not line.strip():
            out.append(line)
            continue
        m = ITEM.match(line)
        indent = " " * len(m.group(1)) if m else ""
        out.extend(textwrap.wrap(line, WIDTH, subsequent_indent=indent, break_long_words=False,
                                 break_on_hyphens=False))
    return "\n".join(out)


def main(src, dst):
    text = open(src).read().rstrip("\n")
    head, body = text.split("\n\n", 1)
    paragraphs = [wrap(p) for p in body.split("\n\n")]
    open(dst, "w").write(head + "\n\n" + "\n\n".join(paragraphs) + "\n")
    long = [(i, len(l)) for i, l in enumerate(open(dst).read().split("\n"), 1) if len(l) > WIDTH]
    print("lines over %d columns: %s" % (WIDTH, long))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
