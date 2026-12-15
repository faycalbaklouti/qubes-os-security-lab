#!/usr/bin/env python3
import glob
import hashlib
import json
import os
import re
import sys

R = "/srv/qubes-lab/runs/completion-20261212"
ITEMS = ["r01", "r02", "r10", "r14", "r19", "r20", "r22", "r23", "r25", "r26", "r27"]


def sha(path):
    with open(path, "rb") as fh:
        return hashlib.sha256(fh.read()).hexdigest()


def rounds(council):
    found = {}
    for d in glob.glob(os.path.join(council, "round-*")):
        m = re.fullmatch(r"round-(\d+)", os.path.basename(d))
        if m:
            found[int(m.group(1))] = d
    return dict(sorted(found.items()))


def main():
    bad = 0
    for rid in ITEMS:
        problems = []
        paths = sorted(glob.glob(f"{R}/JUDGE-QUEUE/items/TIGHTEN-POSTS-20261214-{rid}-*.json"))
        if len(paths) != 1:
            print(rid, "PROBLEM: queue item count", len(paths))
            bad += 1
            continue
        item = json.load(open(paths[0]))
        rw = item.get("rewrite") or {}
        text = f"{R}/TIGHTEN-COMMENTS/{rid}/comment.md"
        if not os.path.exists(text):
            problems.append("no comment.md in lane dir")
            text_sha = None
        else:
            text_sha = sha(text)
        # A withdrawn item keeps its council-clean text on record but plans no edit.
        withdrawn = rw.get("status") == "withdrawn"
        if item.get("planned") != ([] if withdrawn else [text]):
            problems.append(f"planned={item.get('planned')}")
        if rw.get("withdrawn_text" if withdrawn else "text") != text:
            problems.append(f"rewrite.text={rw.get('text')}")
        if text_sha and rw.get("withdrawn_text_sha256" if withdrawn else "text_sha256") != text_sha:
            problems.append(f"sha mismatch item={str(rw.get('text_sha256'))[:12]} file={text_sha[:12]}")
        if item.get("not_before"):
            problems.append(f"not_before={item['not_before']}")
        if str(item.get("notes", "")).startswith("HOLD"):
            problems.append("notes start with HOLD")
        council = f"{R}/COUNCIL/TIGHTEN-COMMENTS-{rid}"
        rds = rounds(council)
        results = []
        for n, d in rds.items():
            summary = os.path.join(d, "SUMMARY.md")
            res = "no SUMMARY"
            if os.path.exists(summary):
                m = re.search(r"RESULT: (\w+) \((\d+) valid critiques, (\d+) blocking points\)", open(summary).read())
                res = f"{m.group(1)}({m.group(2)}v,{m.group(3)}b)" if m else "unparsed"
            if not os.path.exists(os.path.join(d, "RESPONSES.md")):
                problems.append(f"round-{n}: no RESPONSES.md")
            results.append(f"{n}:{res}")
        if rds:
            last_n = max(rds)
            last_in = os.path.join(rds[last_n], "inputs", "comment.md")
            if not os.path.exists(last_in):
                problems.append(f"round-{last_n}: no inputs/comment.md")
            elif text_sha and sha(last_in) != text_sha:
                problems.append(f"last round input differs from comment.md ({sha(last_in)[:12]} vs {text_sha[:12]})")
            if not results[-1].startswith(f"{last_n}:clean"):
                problems.append(f"last round not clean: {results[-1]}")
            if rw.get("final_round") != last_n:
                problems.append(f"final_round={rw.get('final_round')} but last round on disk is {last_n}")
        else:
            problems.append("no council rounds")
        held = os.path.exists(f"{R}/JUDGE-QUEUE/held/{os.path.basename(paths[0])[:-5]}.md")
        done = os.path.exists(f"{R}/JUDGE-QUEUE/done/{os.path.basename(paths[0])[:-5]}.md")
        files = sorted(os.listdir(f"{R}/TIGHTEN-COMMENTS/{rid}")) if os.path.isdir(f"{R}/TIGHTEN-COMMENTS/{rid}") else []
        need = [f for f in ("comment.md", "style-check.txt", "PLAN.md", "thread.md", "original.md") if f not in files]
        if need:
            problems.append(f"lane dir lacks {need}")
        alt = rw.get("alternate")
        if alt and (not os.path.exists(alt["text"]) or sha(alt["text"]) != alt.get("text_sha256")):
            problems.append("alternate text missing or its sha differs")
        print(f"{rid}{' (withdrawn)' if withdrawn else ''}{' (+alternate)' if alt else ''} text_sha {str(text_sha)[:12]} rounds [{' '.join(results)}] held={held} done={done} "
              f"updated_at {rw.get('updated_at')} -> {'OK' if not problems else 'PROBLEMS: ' + '; '.join(problems)}")
        bad += bool(problems)
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
