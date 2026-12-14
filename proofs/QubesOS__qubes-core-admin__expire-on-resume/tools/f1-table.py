#!/usr/bin/env python3
"""EXP-U27-ver: three-arm table for the temporary-rule test, from each run's summary.json.
usage: f1-table.py LABEL=RUNDIR ...   (prints a Markdown table)"""
import json
import os
import sys


def f(x, fmt="%.1f"):
    return "n/a" if x is None else fmt % x


rows = []
for arg in sys.argv[1:]:
    label, d = arg.split("=", 1)
    s = json.load(open(os.path.join(d, "summary.json")))
    resume, slept, last_tick = s["resumes"][0] if s["resumes"] else (None, None, None)
    a_qdb, a_nft = s.get("A_qubesdb_removed"), s.get("A_nft_removed")
    b_qdb = s.get("B_qubesdb_removed")
    left = s["endA"] - last_tick if last_tick else None
    rows.append([
        label,
        f(slept) + " s",
        f(left) + " s",
        "resume %s s (%s s after its end)" % (f(a_qdb - resume, "%+.1f"), f(a_qdb - s["endA"])) if a_qdb and resume else "n/a",
        "resume %s s" % f(a_nft - resume, "%+.1f") if a_nft and resume else "n/a",
        "%d UDP, %d TCP SYN" % (s.get("f77_after_end", 0), s.get("tcp77_after_end", 0)),
        "%d UDP, %d TCP SYN" % (s.get("f77_after_end_and_resume15", 0), s.get("tcp77_after_end_and_resume15", 0)),
        "%s s after its end" % f(b_qdb - s["endB"], "%+.1f") if b_qdb else "n/a",
        str(s.get("forbidden_after_rules_left_nft", "n/a")),
    ])
head = ["Arm", "Asleep", "Rule A had left at suspend", "A leaves the firewall qube's QubesDB", "A leaves its nftables",
        "Forbidden packets after A's end", "of those, later than 15 s after the resume", "Rule B (ends 60 s after the wake-up) leaves QubesDB",
        "Forbidden packets once both rules are gone"]
print("| " + " | ".join(head) + " |")
print("|" + "---|" * len(head))
for r in rows:
    print("| " + " | ".join(r) + " |")
