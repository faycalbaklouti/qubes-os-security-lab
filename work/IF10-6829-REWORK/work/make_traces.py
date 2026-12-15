#!/usr/bin/env python3
"""Write folded trace blocks (verbatim log text) from a prepared proof folder.

Usage: make_traces.py <proof dir> <output file> <label>=<log>[+<log>...] ...
"""
import pathlib
import sys


def main():
    proof, out_name = pathlib.Path(sys.argv[1]), sys.argv[2]
    parts = []
    for arg in sys.argv[3:]:
        label, rels = arg.split("=", 1)
        texts = []
        for rel in rels.split("+"):
            text = (proof / rel).read_text().rstrip("\n").replace("```", "'''")
            texts.append("$ cat %s\n%s" % (rel, text))
        parts.append(
            "<details><summary>%s</summary>\n\n```\n%s\n```\n\n</details>\n" % (label, "\n\n".join(texts))
        )
    out = "\n".join(parts)
    (proof / out_name).write_text(out)
    print("%s: %d blocks, %d characters" % (out_name, len(parts), len(out)))


if __name__ == "__main__":
    main()
