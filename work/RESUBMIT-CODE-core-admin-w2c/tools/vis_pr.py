#!/usr/bin/env python3
import json, os, re, sys
OUT = sys.argv[1]
mode = sys.argv[2]
for n in [int(x) for x in sys.argv[3:]]:
    d = os.path.join(OUT, "PR-%d" % n, "live")
    pr = json.load(open(os.path.join(d, "pr.json")))
    if mode == "body":
        t = pr["body"] or ""
        folds = re.findall(r'<details\b[^>]*>\s*<summary>(.*?)</summary>', t, flags=re.S | re.I)
        vis = re.sub(r'<details\b[^>]*>.*?</details>', '[FOLD]', t, flags=re.S | re.I)
        words = re.sub(r'```.*?```', '', vis, flags=re.S)
        words = re.sub(r'\]\([^)]+\)', ']', words)
        words = re.sub(r'https?://\S+', 'URL', words)
        print("#" * 100)
        print("PR #%d visible body (%d visible words; %d chars total)" % (n, len(re.findall(r"\b\w[\w'-]*\b", words)), len(t)))
        print(vis)
        print("fold summaries:", folds)
    else:
        print("#" * 100)
        print("PR #%d PATCH" % n)
        print(open(os.path.join(d, "pr.patch")).read())
