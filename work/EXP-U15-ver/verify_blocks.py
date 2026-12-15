#!/usr/bin/env python3
"""For every line inside a ```text block of a Markdown file, check that it occurs verbatim (after stripping trailing
blanks) in some file below the evidence/proof directory. Prints the lines that do not. usage: verify_blocks.py DIR FILE..."""
import os, sys
root = sys.argv[1]
corpus = set()
for d, _, files in os.walk(root):
    for fn in files:
        if fn.endswith((".pcap", ".deb", ".md")):
            continue
        try:
            for l in open(os.path.join(d, fn), errors="replace"):
                corpus.add(l.rstrip())
        except OSError:
            pass
bad_total = 0
for md in sys.argv[2:]:
    inblock = False; n = 0; bad = []
    for l in open(md):
        l = l.rstrip("\n")
        if l.startswith("```"):
            inblock = (l.strip() == "```text") if not inblock else False
            continue
        if inblock and l.strip():
            n += 1
            if l.rstrip() not in corpus:
                bad.append(l)
    print("%s: %d lines in text blocks, %d not found verbatim" % (md, n, len(bad)))
    for l in bad:
        print("    | " + l[:170])
    bad_total += len(bad)
sys.exit(0)
