#!/usr/bin/env python3
"""EXP-U27-ver finding 01: build the proof README from its template and the run folders.
usage: f1-fill.py TEMPLATE RUNS_DIR OUT [KEY=FILE ...]   (KEY=FILE: text blocks, filled before the numbers)
Every @KEY@ number and every quoted log line is taken here from the runs' summary.json and logs."""
import json
import os
import re
import sys

template, runs, out = sys.argv[1:4]
blocks = dict(a.split("=", 1) for a in sys.argv[4:])
ARMS = [("Baseline: stock 4.3.53-1, lab A", "baseline-stock-labA"),
        ("With the fix: 4.3.53-3.u27v, lab B", "final-patched-labB"),
        ("Stock 4.3.53-1 again, lab B", "final-reverted-stock-labB")]
EARLIER = [("first form of the fix (4.3.53-2.u27v)", "patched-labB"),
           ("first form of the fix, first run", "patched-first-run-labB"),
           ("first form of the fix, client with 82 rules", "patched-long-rule-list-labB"),
           ("stock again after it (workaround run at 100 s)", "reverted-stock-labB")]


def load(name):
    return json.load(open(os.path.join(runs, name, "summary.json")))


def row(label, name):
    s = load(name)
    resume, slept, last_tick = s["resumes"][0]
    return [label, "%.1f s" % slept, "%.1f s" % (s["endA"] - last_tick),
            "%.1f s after the wake-up" % (s["A_qubesdb_removed"] - resume),
            "%.1f s after the wake-up" % (s["A_nft_removed"] - resume),
            "%d UDP, %d TCP SYN" % (s["f77_after_end"], s["tcp77_after_end"]),
            "%.1f s after its end" % (s["B_qubesdb_removed"] - s["endB"])]


def table(arms):
    head = ["Arm", "Time asleep (S3)", "Rule A had left when the system went to sleep",
            "Rule A left the firewall qube's QubesDB (read in dom0)", "Rule A left the firewall qube's nftables",
            "Packets only rule A allowed, reaching the upstream qube after A's end", "Rule B (ends 60 s after the wake-up) left QubesDB"]
    lines = ["| " + " | ".join(head) + " |", "|" + "---|" * len(head)]
    for label, name in arms:
        if os.path.exists(os.path.join(runs, name, "summary.json")):
            lines.append("| " + " | ".join(row(label, name)) + " |")
    return "\n".join(lines)


def keylines(name):
    s = load(name)
    resume = s["resumes"][0][0]
    d = os.path.join(runs, name)
    res = []
    for line in open(os.path.join(d, "tick.log")):
        if "RESUMED" in line:
            res.append("tick.log         " + line.strip())
    for fn, pad in (("fwlistwatch.log", "fwlistwatch.log  "), ("qdbwatch.log", "qdbwatch.log     ")):
        rows = [l.rstrip("\n") for l in open(os.path.join(d, fn), errors="replace") if re.match(r"^\d+\.\d+ ", l)]
        before = [l for l in rows if float(l.split()[0]) < resume]
        after = [l for l in rows if float(l.split()[0]) >= resume]
        if fn == "qdbwatch.log" and before:
            res.append(pad + before[-1][:230])
        for l in after[:2 if fn == "qdbwatch.log" else 1]:
            res.append(pad + l[:230])
    return "\n".join(res)


def rate(name):
    s = load(name)
    resume = s["resumes"][0][0]
    n = 0
    for line in open(os.path.join(runs, name, "arrivals.log"), errors="replace"):
        q = line.split()
        if len(q) >= 10 and q[4] == "udp" and q[6] == "U27V" and q[8] == "ok" and resume + 20 <= float(q[0]) < resume + 220:
            n += 1
    return n / 200.0


p, r, b = load("final-patched-labB"), load("final-reverted-stock-labB"), load("baseline-stock-labA")
pr, rr, br = p["resumes"][0], r["resumes"][0], b["resumes"][0]
subst = {
    "TOP": table(ARMS),
    "EARLIER": table(EARLIER),
    "KEY_BASELINE": keylines("baseline-stock-labA"),
    "KEY_PATCHED": keylines("final-patched-labB"),
    "KEY_REVERTED": keylines("final-reverted-stock-labB"),
    "B_QDB": "%.1f" % (b["A_qubesdb_removed"] - br[0]), "B_LEFT": "%.1f" % (b["endA"] - br[2]),
    "P_QDB": "%.1f" % (p["A_qubesdb_removed"] - pr[0]), "P_NFT": "%.1f" % (p["A_nft_removed"] - pr[0]),
    "P_UDP": str(p["f77_after_end"]), "P_SYN": str(p["tcp77_after_end"]),
    "P_LAST": "%.1f" % (max(p.get("f77_last_after_end") or 0, p.get("tcp77_last_after_end") or 0) - (pr[0] - p["endA"]))
    if p["f77_after_end"] + p["tcp77_after_end"] else "n/a",
    "P_B_PASSED": str(p["f78_between_resume_and_endB"]), "P_B_QDB": "%.1f" % (p["B_qubesdb_removed"] - p["endB"]),
    "P_OK_AFTER": str(p["ok_after_resume"]), "P_TAIL": "%.0f" % p["tail_seconds"], "P_TAIL_FORBIDDEN": str(p["forbidden_after_rules_left_nft"]),
    "R_QDB": "%.1f" % (r["A_qubesdb_removed"] - rr[0]), "R_LEFT": "%.1f" % (r["endA"] - rr[2]),
    "R_UDP": str(r["f77_after_end"]), "R_SYN": str(r["tcp77_after_end"]),
    "RATE_A": "%.1f" % rate("baseline-stock-labA"), "RATE_P": "%.1f" % rate("final-patched-labB"),
    "RATE_R": "%.1f" % rate("final-reverted-stock-labB"), "RATE_OLD": "%.1f" % rate("patched-labB"),
}
text = open(template).read()
for key, path in blocks.items():
    text = text.replace("@%s@" % key, open(path).read().strip())
for key, value in subst.items():
    text = text.replace("@%s@" % key, value)
left = re.findall(r"@[A-Z_]+@", text)
if left:
    sys.exit("placeholders left: %s" % sorted(set(left)))
open(out, "w").write(text)
print("\n".join("%s = %s" % kv for kv in subst.items() if not kv[0].startswith(("TOP", "EARLIER", "KEY"))))
