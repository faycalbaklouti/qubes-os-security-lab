#!/usr/bin/env python3
import sys
import textwrap

KEEP_PREFIXES = ("Models used:", "Written with")


def wrap(text):
    out = []
    for block in text.strip("\n").split("\n\n"):
        lines = block.split("\n")
        if any(l.startswith(" ") for l in lines) or lines[0].startswith(KEEP_PREFIXES):
            out.append(block)
        else:
            out.append(textwrap.fill(" ".join(lines), width=72,
                                     break_long_words=False, break_on_hyphens=False))
    return "\n\n".join(out) + "\n"


if __name__ == "__main__":
    sys.stdout.write(wrap(open(sys.argv[1]).read()))
