#!/usr/bin/env python3
import glob
import re
import sys

lane = sys.argv[1]
council = "/srv/lanes/council/REV-255-FABLE"
proof = lane + "/proof-for-publish/QubesOS__qubes-core-admin-linux__255-no-hostonly/README.md"
finals = {}
for name in ("commit-message.txt", "reply.md", "pr-body-visible.md", "push.md"):
    finals[name] = " ".join(open(lane + "/" + name).read().split())
finals["proof README"] = " ".join(open(proof).read().split())
missing = 0
for path in sorted(glob.glob(council + "/round-*/RESPONSES.md"), key=lambda p: int(re.search(r"round-(\d+)", p).group(1))):
    rnd = int(re.search(r"round-(\d+)", path).group(1))
    if rnd in (1, 2, 3):
        continue
    for number, line in enumerate(open(path).read().splitlines(), 1):
        if not re.search(r"\b(fixed|taken|Fixed|Taken|now|reads|is now|opener is|The sentence is)\b", line):
            continue
        for quote in re.findall(r'"([^"]{30,})"', line):
            text = " ".join(quote.replace("[...]", "\x00").split())
            parts = [p.strip(" .,") for p in text.split("\x00") if len(p.strip(" .,")) > 20]
            where = [name for name, body in finals.items() if all(p in body for p in parts)]
            if not where:
                missing += 1
                print("round-%d line %d: not in the final texts: %s" % (rnd, number, quote[:150]))
print("quotes that are not in the final texts: %d" % missing)
