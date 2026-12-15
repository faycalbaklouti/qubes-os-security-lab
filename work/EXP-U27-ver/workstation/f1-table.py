#!/usr/bin/env python3
"""EXP-U27-ver: three-arm table for the temporary-rule test, from each run's summary.json.
usage: f1-table.py [--compact] LABEL=RUNDIR ...   (prints a Markdown table; --compact: the README's three-arm table)"""
import json
import os
import sys


def f(x, fmt="%.1f"):
    return "n/a" if x is None else fmt % x


COMPACT = "--compact" in sys.argv
rows = []
for arg in [a for a in sys.argv[1:] if a != "--compact"]:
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
keep = list(range(len(head)))
if COMPACT:
    head = ["Arm", "Time asleep (S3)", "Rule A had left when the system went to sleep",
            "Rule A left the firewall qube's QubesDB (read in dom0)", "Rule A left the firewall qube's nftables",
            "Packets only rule A allowed, reaching the upstream qube after A's end", "", "Rule B (ends 60 s after the wake-up) left QubesDB", ""]
    keep = [0, 1, 2, 3, 4, 5, 7]
    for r in rows:
        r[3] = r[3].replace("resume +", "").split(" s (")[0] + " s after the wake-up" if r[3] != "n/a" else r[3]
        r[4] = r[4].replace("resume +", "") + " after the wake-up" if r[4] != "n/a" else r[4]
        r[7] = r[7].replace("+", "")
print("| " + " | ".join(head[i] for i in keep) + " |")
print("|" + "---|" * len(keep))
for r in rows:
    print("| " + " | ".join(r[i] for i in keep) + " |")
