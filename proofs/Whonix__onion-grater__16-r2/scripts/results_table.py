#!/usr/bin/python3
"""Print the per-arm result table of runs A and B from their summary.json files."""
import json
import sys


def load(path):
    with open(path) as fh:
        return json.load(fh)


def own(r):
    if "B_HSFETCH_result_events" in r:
        up = r["B_events_about_own_onion"].get("UPLOADED", 0)
        res = r["B_HSFETCH_result_events"]
        return f"own UPLOADED x{up}, lookups: {', '.join(v or 'none' for v in res.values())}"
    return f"await_publication {r['B_await_publication']}"


runs = {name: load(path) for name, path in zip(sys.argv[1::2], sys.argv[2::2])}
rows = [
    ("40_bisq: events A got about B's onion and lookups", "bisq"),
    ("40_onionshare: events A got about B's onion", "share"),
]
print("| Case | " + " | ".join(f"{arm} ({n})" for n in runs for arm in ("shipped", "stock", "fix", "reverted")) + " |")
for label, case in rows:
    cells = []
    for n, data in runs.items():
        for arm in ("shipped", "stock", "fix", "reverted"):
            r = data.get(f"{arm}-{case}")
            cells.append(str(r["A_total_HS_DESC_events"]) if r else "-")
    print(f"| {label} | " + " | ".join(cells) + " |")
for n, data in runs.items():
    for tag in sorted(data):
        r = data[tag]
        if "A_total_HS_DESC_events" in r:
            print(f"{n} {tag}: A total {r['A_total_HS_DESC_events']}; B {own(r)}")
        elif "A_steps" in r and "newnym" not in tag:
            print(f"{n} {tag}: " + "; ".join(f"{c} -> {rep}" for c, rep in r["A_steps"]))
        else:
            print(f"{n} {tag}: own result {r['A_own_HSFETCH_result']}, "
                  f"onion B visited that A never asked for: {r['A_events_about_TPO_onion_B_visited_A_never_asked'] or 'nothing'}, "
                  f"address A looked up, after NEWNYM: {r['A_events_about_ddg_after_NEWNYM_(B_visit)'] or 'nothing'}")
